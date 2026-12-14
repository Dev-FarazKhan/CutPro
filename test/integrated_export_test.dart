import 'dart:convert';
import 'dart:io';

import 'support/ffmpeg_fixture.dart';

import 'package:cutpro/editor_models.dart';
import 'package:cutpro/render_job.dart';
import 'package:cutpro/rendered_video_verifier.dart';
import 'package:cutpro/silence_ranges.dart';
import 'package:cutpro/transition_overlap.dart';
import 'package:cutpro/video_timeline.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const clip = VideoClipSegment(
    id: 'a',
    label: 'A',
    sourceStartMs: 0,
    sourceEndMs: 1000,
  );
  final ffmpeg = Platform.environment['CUTPRO_TEST_FFMPEG'];
  final skip = ffmpeg == null ? 'Enable the desktop FFmpeg fixtures' : false;

  test(
    'overlap shortens one shared timeline and switches at incoming start',
    () {
      final next = clip.copyWith(
        id: 'b',
        transitionIn: 'Cross dissolve',
        transitionDurationMs: 400,
      );
      final last = clip.copyWith(
        id: 'c',
        transitionIn: 'Wipe Left',
        transitionDurationMs: 850,
      );
      final project = EditorProjectState(
        id: 'p',
        title: 'Project',
        videoPath: '',
        rawVideoDurationMs: 1000,
        fps: 10,
        clips: [clip, next, last],
      );
      final restored = EditorProjectState.fromJson(project.toJson());
      final timeline = VideoTimeline(restored);
      expect(restored.overlapAt(1), 400);
      expect(restored.overlapAt(2), 500);
      expect(restored.totalTimelineMs, 2100);
      expect(timeline.durationMs, restored.totalTimelineMs);
      expect(timeline.spans.map((span) => span.startMs), [0, 600, 1100]);
      expect(timeline.indexAt(599), 0);
      expect(timeline.indexAt(600), 1);
      expect(timeline.snapToCut(1090, 20), 1100);
      final held = clip.copyWith(isFrozen: true, freezeDurationMs: 3200);
      expect(
        VideoClipSegment.fromJson(held.toJson()).effectiveDurationMs,
        3200,
      );
    },
  );

  test('editable silence retains only approved audible ranges and joins overlapping cuts', () {
    final ranges = SilenceRanges.parse(
      '[silencedetect] silence_start: 0.25\n[silencedetect] silence_end: 0.7\n'
      '[silencedetect] silence_start: 1.80',
      1700,
      3700,
    );
    expect(ranges, [(start: 1950, end: 2400), (start: 3500, end: 3700)]);
    expect(
      SilenceRanges.retain(
        (start: 1700, end: 3700),
        [(start: 2050, end: 2350), (start: 2300, end: 2430), ranges.last],
      ),
      [(start: 1700, end: 2050), (start: 2430, end: 3500)],
    );
  });

  test(
    'render progress is monotonic and cancellation prevents later stages',
    () async {
      final job = RenderJob();
      addTearDown(job.dispose);
      job.report('Compositing', .8);
      job.report('Old event', .2);
      expect(job.value.fraction, .8);
      await job.cancel();
      expect(job.value.cancellable, isFalse);
      expect(job.check, throwsA(isA<RenderCancelled>()));
      job.report('Publishing', 1);
      expect(job.value.fraction, .8);
    },
  );

  test(
    'all overlap presets encode audio and video using real FFmpeg',
    () async {
      Future<ProcessResult> render(
        List<String> arguments, {
        bool raw = false,
      }) async {
        final result = await runFfmpegFixture(ffmpeg!, [
          '-y',
          '-hide_banner',
          '-loglevel',
          'error',
          '-filter_complex_threads',
          '1',
          ...arguments,
        ], stdoutEncoding: raw ? null : systemEncoding);
        expect(result.exitCode, 0, reason: result.stderr.toString());
        return result;
      }

      final dir = await Directory.systemTemp.createTemp('cutpro-overlaps-');
      addTearDown(() => dir.delete(recursive: true));
      final a = '${dir.path}/a.mp4';
      final b = '${dir.path}/b.mp4';
      for (final fixture in [
        (path: a, color: 'red', hz: 440),
        (path: b, color: 'blue', hz: 880),
      ]) {
        await render([
          '-f',
          'lavfi',
          '-i',
          'color=${fixture.color}:s=48x48:r=10:d=1',
          '-f',
          'lavfi',
          '-i',
          'sine=f=${fixture.hz}:r=48000:d=1',
          '-c:v',
          'libx264',
          '-pix_fmt',
          'yuv420p',
          '-c:a',
          'aac',
          '-ac',
          '2',
          fixture.path,
        ]);
      }
      final combined = '${dir.path}/joined.mp4';
      Future<void> part(
        List<String> inputs,
        String filter,
        int length,
        String output,
      ) async {
        await render([
          for (final file in inputs) ...['-i', file],
          '-filter_complex',
          filter,
          '-map',
          '[v]',
          '-map',
          '[a]',
          '-t',
          TransitionOverlap.seconds(length),
          '-c:v',
          'libx264',
          '-c:a',
          'aac',
          '-ac',
          '2',
          '-ar',
          '48000',
          output,
        ]);
      }

      for (final name in TransitionOverlap.presets.keys) {
        final output = '${dir.path}/transition.mp4';
        await part(
          [a, b],
          TransitionOverlap.joinFilter(name, 600, 400, 10),
          400,
          output,
        );
        final frames = await render([
          '-i',
          output,
          '-map',
          '0:v:0',
          '-pix_fmt',
          'rgb24',
          '-f',
          'rawvideo',
          '-',
        ], raw: true);
        final data = frames.stdout as List<int>;
        expect(data.length, 48 * 48 * 3 * 4, reason: name);
        if (name == 'Cross dissolve') {
          final middle = ((2 * 48 + 24) * 48 + 24) * 3;
          expect(data[middle], greaterThan(50));
          expect(data[middle + 2], greaterThan(50));
        }
      }
      await part(
        [a],
        TransitionOverlap.bodyFilter(0, 600, 10),
        600,
        '${dir.path}/first.mp4',
      );
      await part(
        [a, b],
        TransitionOverlap.joinFilter('Cross dissolve', 600, 400, 10),
        400,
        '${dir.path}/middle.mp4',
      );
      await part(
        [b],
        TransitionOverlap.bodyFilter(400, 600, 10),
        600,
        '${dir.path}/last.mp4',
      );
      final manifest = await File(
        '${dir.path}/timeline.txt',
      ).writeAsString("file 'first.mp4'\nfile 'middle.mp4'\nfile 'last.mp4'\n");
      await render([
        '-f',
        'concat',
        '-safe',
        '1',
        '-i',
        manifest.path,
        '-c',
        'copy',
        combined,
      ]);
      final probe = await runFfprobeFixture('ffprobe', [
        '-v',
        'error',
        '-show_streams',
        '-show_format',
        '-of',
        'json',
        combined,
      ]);
      expect(probe.exitCode, 0);
      expect(
        RenderedVideoVerifier.matches(
          jsonDecode(probe.stdout.toString()) as Map,
          width: 48,
          height: 48,
          fps: 10,
          timelineMs: 1600,
          clipCount: 2,
        ),
        isTrue,
      );
    },
    skip: skip,
  );
}
