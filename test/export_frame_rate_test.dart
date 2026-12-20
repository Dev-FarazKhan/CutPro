import 'dart:convert';
import 'dart:io';

import 'package:cutpro/export_frame_rate.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/ffmpeg_fixture.dart';

void main() {
  final ffmpeg = Platform.environment['CUTPRO_TEST_FFMPEG'];
  final ffprobe = Platform.environment['CUTPRO_TEST_FFPROBE'] ?? 'ffprobe';
  test('high frame rates and interpolation respect the resolution policy', () {
    expect(ExportFrameRate.options('1080p'), [24, 25, 30, 50, 60, 90, 120]);
    expect(ExportFrameRate.options('2160p'), [24, 25, 30, 50, 60]);
    expect(ExportFrameRate.options('1440p'), [24, 25, 30, 50, 60]);
    for (final unsupported in ['4K', '4K UHD', '4320p', 'bogus', '']) {
      expect(ExportFrameRate.options(unsupported), [24, 25, 30, 50, 60],
          reason: 'Unsupported profiles must never offer 120 fps');
      expect(ExportFrameRate.supportsInterpolation(unsupported, 120), isFalse);
    }
    for (final resolution in ['360p', '480p', '720p', '1080p']) {
      expect(ExportFrameRate.supportsInterpolation(resolution, 120), isTrue);
    }
    expect(ExportFrameRate.parseRate('1/2/3'), 0);
    expect(ExportFrameRate.parseRate('1/0'), 0);
    expect(ExportFrameRate.parseRate('NaN'), 0);
    expect(ExportFrameRate.parseRate('Infinity'), 0);
    expect(ExportFrameRate.interpolationBase([
      double.nan, double.infinity, 29.97,
    ]), 30);
    expect(ExportFrameRate.parseRate('60000/1001'), closeTo(59.94, .01));
    expect(ExportFrameRate.interpolationBase([29.97, 59.94]), 60);
  });

  for (final (sourceFps, targetFps, motion) in [
    (30, 30, false), (30, 120, false), (60, 120, false), (30, 120, true),
  ]) {
    test('$sourceFps to $targetFps fps with motion=$motion maintains timing', () async {
      final folder = await Directory.systemTemp.createTemp('cutpro-cadence-');
      try {
        final output = '${folder.path}/cadence.mp4';
        final result = await runFfmpegFixture(ffmpeg!, [
          '-v', 'error', '-f', 'lavfi', '-i', 'testsrc2=s=160x96:r=$sourceFps:d=1',
          '-f', 'lavfi', '-i', 'sine=frequency=540:sample_rate=48000:duration=1',
          '-vf', motion ? ExportFrameRate.motionFilter(targetFps, 1000) : 'fps=$targetFps',
          '-threads', '1', '-c:v', 'libx264', '-c:a', 'aac', output,
        ], mediaLimit: const Duration(seconds: 1));
        expect(result.exitCode, 0, reason: result.stderr.toString());
        final probe = await runFfprobeFixture(ffprobe, [
          '-v', 'error', '-show_streams', '-show_format', '-of', 'json', output,
        ]);
        expect(probe.exitCode, 0, reason: probe.stderr.toString());
        final data = jsonDecode(probe.stdout as String) as Map<String, dynamic>;
        final streams = data['streams'] as List;
        expect(streams, hasLength(2));
        final video = streams.singleWhere((stream) => stream['codec_type'] == 'video') as Map;
        final audio = streams.singleWhere((stream) => stream['codec_type'] == 'audio') as Map;
        expect(video['avg_frame_rate'], '$targetFps/1');
        expect(int.parse(video['nb_frames'] as String), targetFps);
        expect(double.parse(video['duration'] as String), closeTo(1, .01));
        expect(double.parse(audio['duration'] as String), closeTo(1, .025));
        expect(double.parse(audio['start_time'] as String), closeTo(0, .01));
      } finally {
        await folder.delete(recursive: true);
      }
    }, skip: ffmpeg == null);
  }
}
