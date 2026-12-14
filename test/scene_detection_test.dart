import 'dart:io';

import 'support/ffmpeg_fixture.dart';

import 'package:cutpro/editor_models.dart';
import 'package:cutpro/scene_detection.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const clip = VideoClipSegment(
    id: 'a',
    label: 'Clip',
    sourceStartMs: 2000,
    sourceEndMs: 4000,
  );
  test(
    'scene cuts map to source time and avoid very short adjacent segments',
    () {
      expect(
        SceneDetection.cutPoints(
          '[Parsed_showinfo] pts_time:0.58\n[Parsed_showinfo] pts_time:6e-1\n'
          '[Parsed_showinfo] pts_time:1.25\n[Parsed_showinfo] pts_time:1.95\n'
          'unrelated pts_time:0.2',
          clip,
        ),
        [2580, 3250],
      );
    },
  );

  final ffmpeg = Platform.environment['CUTPRO_TEST_FFMPEG'];
  test(
    'FFmpeg identifies a hard cut in synthetic media',
    () async {
      final result = await runFfmpegFixture(ffmpeg!, [
        '-hide_banner',
        '-loglevel',
        'info',
        '-f',
        'lavfi',
        '-i',
        'color=black:s=64x64:r=10:d=1',
        '-f',
        'lavfi',
        '-i',
        'color=white:s=64x64:r=10:d=1',
        '-filter_complex',
        '[0:v][1:v]concat=n=2:v=1:a=0,${SceneDetection.filter}[v]',
        '-map',
        '[v]',
        '-f',
        'null',
        '-',
      ]);
      expect(result.exitCode, 0, reason: result.stderr.toString());
      expect(SceneDetection.cutPoints(result.stderr.toString(), clip), [3000]);
    },
    skip: ffmpeg == null
        ? 'Set CUTPRO_TEST_FFMPEG for desktop rendering tests'
        : false,
  );
}
