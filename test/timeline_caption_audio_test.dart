import 'dart:io';

import 'support/ffmpeg_fixture.dart';
import 'dart:typed_data';

import 'package:cutpro/editor_models.dart';
import 'package:cutpro/timeline_caption_audio.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'long caption windows cover each timeline point once with seam context',
    () {
      expect(captionAudioWindows(250000), [
        (from: 0, to: 121500, ownsFrom: 0, ownsTo: 120000),
        (from: 118500, to: 241500, ownsFrom: 120000, ownsTo: 240000),
        (from: 238500, to: 250000, ownsFrom: 240000, ownsTo: 250000),
      ]);
    },
  );

  final ffmpeg = Platform.environment['CUTPRO_TEST_FFMPEG'];
  test(
    'renders the audible project mix with source trims, overlap and voiceover',
    () async {
      final scratch = await Directory.systemTemp.createTemp('caption_audio_');
      addTearDown(() => scratch.delete(recursive: true));
      Future<void> run(List<String> args) async {
        final result = await runFfmpegFixture(ffmpeg!, ['-v', 'error', ...args]);
        expect(result.exitCode, 0, reason: '${result.stderr}');
      }

      Future<String> tone(String name, int frequency) async {
        final file = '${scratch.path}/$name.wav';
        await run(['-f', 'lavfi', '-i', 'sine=f=$frequency:d=2:r=48000', file]);
        return file;
      }

      final first = await tone('first', 400);
      final second = await tone('second', 650);
      final voice = await tone('voice', 900);
      final project = EditorProjectState(
        id: 'timeline',
        title: 'Timeline',
        videoPath: first,
        rawVideoDurationMs: 2000,
        fps: 20,
        clips: [
          const VideoClipSegment(
            id: 'a',
            label: 'A',
            sourceStartMs: 200,
            sourceEndMs: 1200,
          ),
          VideoClipSegment(
            id: 'b',
            label: 'B',
            sourcePath: second,
            sourceStartMs: 0,
            sourceEndMs: 1000,
            transitionIn: 'Cross dissolve',
            transitionDurationMs: 400,
            isMuted: true,
          ),
        ],
        audioTracks: [
          AudioTrackItem(
            id: 'voice',
            title: 'Voiceover',
            filePath: voice,
            startMs: 1100,
            durationMs: 300,
            fadeInMs: 50,
            fadeOutMs: 50,
            volume: 1,
          ),
        ],
      );
      final path = await TimelineCaptionAudio.render(
        project: project,
        scratch: scratch,
        probe: (_, {required video}) async => true,
        encode: (args, _, _, _, _) => run(args),
      );
      final pcm = await path.readAsBytes();
      expect(project.totalTimelineMs, 1600);
      expect(pcm.length, 1600 * TimelineCaptionAudio.bytesPerMillisecond);
      final samples = ByteData.sublistView(pcm);
      double amplitude(int fromMs, int toMs) {
        var total = 0;
        for (var i = fromMs * 16; i < toMs * 16; i++) {
          total += samples.getInt16(i * 2, Endian.little).abs();
        }
        return total / ((toMs - fromMs) * 16);
      }

      expect(amplitude(100, 200), greaterThan(1500));
      expect(amplitude(850, 900), lessThan(amplitude(630, 680)));
      expect(amplitude(1020, 1080), lessThan(20));
      expect(amplitude(1200, 1300), greaterThan(1500));
      expect(amplitude(1450, 1550), lessThan(20));
    },
    skip: ffmpeg == null ? 'Enable the desktop FFmpeg fixtures' : false,
  );

  test('caption windows reject invalid sizes and support empty timelines', () {
    expect(captionAudioWindows(0), isEmpty);
    expect(() => captionAudioWindows(-1).toList(), throwsArgumentError);
    expect(() => captionAudioWindows(1000, targetMs: 0).toList(), throwsArgumentError);
    expect(() => captionAudioWindows(1000, contextMs: -1).toList(), throwsArgumentError);
    expect(captionAudioWindows(100, targetMs: 70, contextMs: 1000), [
      (from: 0, to: 100, ownsFrom: 0, ownsTo: 70),
      (from: 0, to: 100, ownsFrom: 70, ownsTo: 100),
    ]);
  });
}
