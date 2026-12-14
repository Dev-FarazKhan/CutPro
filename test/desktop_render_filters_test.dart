import 'dart:io';

import 'support/ffmpeg_fixture.dart';
import 'dart:typed_data';

import 'package:cutpro/audio_mix.dart';
import 'package:cutpro/editor_models.dart';
import 'package:cutpro/visual_layer.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final ffmpeg = Platform.environment['CUTPRO_TEST_FFMPEG'];

  Future<Uint8List> render(List<String> args) async {
    final result = await runFfmpegFixture(ffmpeg!, [
      '-hide_banner',
      '-loglevel',
      'error',
      '-filter_complex_threads',
      '1',
      ...args,
    ], stdoutEncoding: null);
    expect(result.exitCode, 0, reason: result.stderr.toString());
    return Uint8List.fromList(result.stdout as List<int>);
  }

  test(
    'composites moving video inside a circular mask only during its window',
    () async {
      const item = OverlayLayerItem(
        id: 'pip',
        label: 'Video',
        startMs: 500,
        endMs: 1500,
        videoPath: 'fixture',
        circleMask: true,
        y: 0,
      );
      final graph = const VisualLayer(item).filter(
        input: 1,
        previous: '0:v:0',
        width: 64,
        height: 64,
        timelineMs: 2000,
      );
      final output = await render([
        '-f',
        'lavfi',
        '-i',
        'color=c=black:s=64x64:r=10:d=2',
        '-f',
        'lavfi',
        '-i',
        'color=c=red:s=32x32:r=10:d=1',
        '-filter_complex',
        graph,
        '-map',
        '[video1]',
        '-threads',
        '1',
        '-pix_fmt',
        'rgb24',
        '-f',
        'rawvideo',
        '-',
      ]);
      int red(int frame, int x, int y) =>
          output[((frame * 64 + y) * 64 + x) * 3];
      expect(output.length, 20 * 64 * 64 * 3);
      expect(red(1, 32, 32), lessThan(20));
      expect(red(10, 32, 32), greaterThan(150));
      expect(red(10, 23, 23), lessThan(30));
      expect(red(19, 32, 32), lessThan(20));
    },
    skip: ffmpeg == null
        ? 'Set CUTPRO_TEST_FFMPEG for desktop rendering tests'
        : false,
  );

  test(
    'mixes two timed sources and retains silent parts of the base timeline',
    () async {
      AudioMixTrack tone(int start) => AudioMixTrack(
        AudioTrackItem(
          id: '$start',
          title: 'Tone',
          filePath: 'fixture',
          startMs: start,
          durationMs: 800,
          fadeInMs: 100,
          fadeOutMs: 100,
          volume: .7,
        ),
      );
      final graph = [
        '[0:a:0]asetpts=PTS-STARTPTS[baseaudio]',
        tone(500).ffmpegFilter(1, 2000),
        tone(1000).ffmpegFilter(2, 2000),
        '[baseaudio][music1][music2]amix=inputs=3:duration=first:normalize=0[mix]',
      ].join(';');
      final output = await render([
        '-f',
        'lavfi',
        '-i',
        'anullsrc=r=48000:cl=stereo:d=2',
        '-f',
        'lavfi',
        '-i',
        'sine=frequency=440:sample_rate=48000:duration=0.8',
        '-f',
        'lavfi',
        '-i',
        'sine=frequency=830:sample_rate=48000:duration=0.8',
        '-filter_complex',
        graph,
        '-map',
        '[mix]',
        '-ar',
        '48000',
        '-ac',
        '2',
        '-f',
        's16le',
        '-',
      ]);
      final data = ByteData.sublistView(output);
      int energy(int timeMs) {
        var sum = 0;
        for (var frame = timeMs * 48; frame < (timeMs + 20) * 48; frame++) {
          final sample = data.getInt16(frame * 4, Endian.little);
          sum += sample * sample;
        }
        return sum;
      }

      expect(output.length, 48000 * 2 * 2 * 2);
      expect(energy(100), 0);
      expect(energy(800), greaterThan(0));
      expect(energy(1160), greaterThan(energy(800)));
      expect(energy(1900), 0);
    },
    skip: ffmpeg == null
        ? 'Set CUTPRO_TEST_FFMPEG for desktop rendering tests'
        : false,
  );
}
