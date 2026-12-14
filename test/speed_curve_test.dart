import 'dart:io';

import 'support/ffmpeg_fixture.dart';
import 'dart:typed_data';

import 'package:cutpro/clip_render_filters.dart';
import 'package:cutpro/editor_models.dart';
import 'package:cutpro/speed_curve.dart';
import 'package:cutpro/video_timeline.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const clip = VideoClipSegment(
    id: 'r',
    label: 'Ramp',
    sourceStartMs: 0,
    sourceEndMs: 3000,
    speedPoints: [SpeedPoint(0, .65), SpeedPoint(.5, 1.0), SpeedPoint(1, 1.6)],
  );
  test(
    'continuous ramp timing, seek inversion and sliced clips share one mapping',
    () {
      final stored = VideoClipSegment.fromJson(clip.toJson());
      final span = VideoTimelineSpan(stored, '', 1400);
      expect(stored.speedCurve.valid, isTrue);
      for (final source in [20, 600, 1200, 1850, 2700, 2950]) {
        expect(span.sourceAt(span.timelineAt(source)), closeTo(source, 2));
      }
      final left = clip.copyWith(sourceEndMs: 1850);
      final right = clip.copyWith(sourceStartMs: 1850);
      expect(
        left.effectiveDurationMs + right.effectiveDurationMs,
        closeTo(clip.effectiveDurationMs, 1),
      );
      expect(
        left.speedPoints.last.rate,
        closeTo(right.speedPoints.first.rate, .00001),
      );
    },
  );

  final ffmpeg = Platform.environment['CUTPRO_TEST_FFMPEG'];
  test('a real FFmpeg ramp changes video timing while keeping pitch and A/V duration', () async {
    final dir = await Directory.systemTemp.createTemp('cutpro_speed_curve_');
    addTearDown(() => dir.delete(recursive: true));
    final plan = ClipRenderFilters(const VideoTimelineSpan(clip, '', 0));
    Future<void> run(List<String> args) async {
      final result = await runFfmpegFixture(ffmpeg!, ['-v', 'error', ...args]);
      expect(result.exitCode, 0, reason: '${result.stderr}');
    }

    final sound = '${dir.path}/sound.pcm';
    await run([
      '-f',
      'lavfi',
      '-i',
      'sine=frequency=600:sample_rate=48000:duration=3',
      '-af',
      plan.audioFilter(hasAudio: true),
      '-t',
      '${clip.effectiveDurationMs / 1000}',
      '-c:a',
      'pcm_s16le',
      '-f',
      's16le',
      sound,
    ]);
    final pcm = ByteData.sublistView(await File(sound).readAsBytes());
    expect(pcm.lengthInBytes / 96, closeTo(clip.effectiveDurationMs, 1));
    for (final middle in [500, 1400, 2300]) {
      var crossings = 0;
      var previous = 0;
      for (var i = middle * 48; i < (middle + 150) * 48; i++) {
        final sample = pcm.getInt16(i * 2, Endian.little);
        if (previous < 0 && sample >= 0) crossings++;
        previous = sample;
      }
      expect(crossings, closeTo(90, 12));
    }
    final marker = '${dir.path}/marker.pcm';
    await run([
      '-f',
      'lavfi',
      '-i',
      "aevalsrc='if(between(t,1.50,1.74),0.25*sin(2*PI*600*t),0)':s=48000:d=3",
      '-af',
      plan.audioFilter(hasAudio: true),
      '-t',
      '${clip.effectiveDurationMs / 1000}',
      '-c:a',
      'pcm_s16le',
      '-f',
      's16le',
      marker,
    ]);
    final markerAudio = ByteData.sublistView(await File(marker).readAsBytes());
    var firstAudioMs = 0;
    for (var i = 0; i + 2 <= markerAudio.lengthInBytes; i += 2) {
      if (markerAudio.getInt16(i, Endian.little).abs() > 1000) {
        firstAudioMs = i ~/ 96;
        break;
      }
    }
    expect(
      firstAudioMs,
      closeTo(clip.speedCurve.mappedFraction(.5) * 3000, 155),
    );
    final video = '${dir.path}/frames.rgb';
    await run([
      '-f',
      'lavfi',
      '-i',
      "color=red:s=48x48:r=30:d=3,drawbox=c=blue:t=fill:enable='gte(t,1.5)'",
      '-vf',
      '${clip.speedCurve.videoFilter(clip.rawDurationMs)},fps=30',
      '-pix_fmt',
      'rgb24',
      '-threads',
      '1',
      '-f',
      'rawvideo',
      video,
    ]);
    final frames = await File(video).readAsBytes();
    const stride = 48 * 48 * 3;
    var firstBlue = 0;
    while (firstBlue * stride < frames.length &&
        frames[firstBlue * stride + 2] < 100) {
      firstBlue++;
    }
    final expected = clip.speedCurve.mappedFraction(.5) * 3000;
    expect(firstBlue * 1000 / 30, closeTo(expected, 55));
    expect(
      frames.length / stride * 1000 / 30,
      closeTo(clip.effectiveDurationMs, 70),
    );
  }, skip: ffmpeg == null ? 'Enable the desktop FFmpeg fixtures' : false);
}
