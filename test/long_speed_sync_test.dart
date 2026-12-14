import 'dart:io';
import 'dart:typed_data';

import 'package:cutpro/speed_curve.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/ffmpeg_fixture.dart';

void main() {
  final ffmpeg = Platform.environment['CUTPRO_TEST_FFMPEG'];
  test(
    'markers remain close to the analytic clock over a mixed 24-second ramp',
    () async {
      const curve = SpeedCurve([
        SpeedPoint(0, .8),
        SpeedPoint(.25, 1.35),
        SpeedPoint(.65, .74),
        SpeedPoint(1, 1.45),
      ]);
      const sourceMs = 24000;
      final result = await runFfmpegFixture(
        ffmpeg!,
        [
          '-v',
          'error',
          '-f',
          'lavfi',
          '-i',
          "aevalsrc='(between(t,3,3.20)+between(t,11.5,11.7)+between(t,20,20.2))*0.25*sin(2*PI*560*t)':s=48000:d=24",
          '-af',
          curve.audioFilter(sourceMs),
          '-c:a',
          'pcm_s16le',
          '-f',
          's16le',
          '-',
        ],
        stdoutEncoding: null,
        mediaLimit: const Duration(seconds: 40),
      );
      expect(result.exitCode, 0, reason: result.stderr.toString());
      final samples = ByteData.sublistView(result.stdout as Uint8List);
      final lengthMs = samples.lengthInBytes ~/ 96;
      expect(lengthMs, closeTo(curve.mappedFraction(1) * sourceMs, 350));
      for (final marker in [3000, 11500, 20000]) {
        final expectedMs = (curve.mappedFraction(marker / sourceMs) * sourceMs)
            .round();
        var foundMs = -1;
        for (var ms = expectedMs - 350; ms <= expectedMs + 350; ms++) {
          if (samples.getInt16(ms * 96, Endian.little).abs() > 1000) {
            foundMs = ms;
            break;
          }
        }
        expect(
          foundMs,
          closeTo(expectedMs, 280),
          reason: 'source marker $marker ms',
        );
      }
    },
    skip: ffmpeg == null ? 'Enable desktop FFmpeg render tests' : false,
  );
}
