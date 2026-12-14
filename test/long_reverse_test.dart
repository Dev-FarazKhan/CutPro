import 'dart:io';

import 'support/ffmpeg_fixture.dart';

import 'dart:typed_data';

import 'package:cutpro/long_reverse.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'uses bounded reverse-ordered ranges and merges a sub-frame remainder',
    () {
      final ranges = LongReverse.slices(44, 7050, 30);
      expect(ranges.first.end, 7050);
      expect(LongReverse.needsStaging(3000, 3840, 2160, 60), isTrue);
      expect(LongReverse.needsStaging(1500, 640, 480, 24), isFalse);
      expect(ranges.last.start, 44);
      expect(ranges.every((part) => part.end - part.start < 540), isTrue);
      for (var i = 1; i < ranges.length; i++) {
        expect(ranges[i].end, ranges[i - 1].start);
      }
    },
  );

  final ffmpeg = Platform.environment['CUTPRO_TEST_FFMPEG'];
  test(
    'a long staged reverse preserves frame and sample ordering across sections',
    () async {
      final scratch = await Directory.systemTemp.createTemp(
        'cutpro_reverse_test_',
      );
      addTearDown(() => scratch.delete(recursive: true));
      Future<void> ff(List<String> args) async {
        final result = await runFfmpegFixture(ffmpeg!, [
          '-v',
          'error',
          ...args,
        ]);
        expect(result.exitCode, 0, reason: '${result.stderr}');
      }

      final source = '${scratch.path}/source.mkv';
      await ff([
        '-f',
        'lavfi',
        '-i',
        "color=red:s=64x64:r=10:d=6,drawbox=c=blue:t=fill:enable='gte(t,3)'",
        '-f',
        'lavfi',
        '-i',
        "aevalsrc='if(lt(t,3),0.08,0.25)*sin(2*PI*440*t)':s=48000:d=6",
        '-c:v',
        'libx264',
        '-preset',
        'ultrafast',
        '-c:a',
        'pcm_s16le',
        source,
      ]);
      final reversed = await LongReverse.prepare(
        work: scratch,
        source: source,
        from: 100,
        to: 5900,
        fps: 10,
        video: true,
        audio: true,
        encode: (args, _, _, _, _) => ff(args),
      );
      Future<List<int>> firstPixel(String at) async {
        final path = '${scratch.path}/pixel_$at.rgb';
        await ff([
          '-ss',
          at,
          ...reversed.arguments,
          '-frames:v',
          '1',
          '-pix_fmt',
          'rgb24',
          '-threads',
          '1',
          '-f',
          'rawvideo',
          path,
        ]);
        return (await File(path).readAsBytes()).take(3).toList();
      }

      final start = await firstPixel('0.2');
      final end = await firstPixel('5.4');
      expect(start[2], greaterThan(200));
      expect(start[0], lessThan(40));
      expect(end[0], greaterThan(200));
      expect(end[2], lessThan(40));
      final pcm = '${scratch.path}/reversed.pcm';
      await ff([
        ...reversed.arguments,
        '-map',
        '0:a:0',
        '-ac',
        '1',
        '-ar',
        '48000',
        '-c:a',
        'pcm_s16le',
        '-f',
        's16le',
        pcm,
      ]);
      final data = ByteData.sublistView(await File(pcm).readAsBytes());
      expect(data.lengthInBytes / 96000, closeTo(5.8, .06));
      int energy(int startMs) {
        var count = 0;
        for (
          var sample = startMs * 48;
          sample < (startMs + 100) * 48;
          sample++
        ) {
          count += data.getInt16(sample * 2, Endian.little).abs();
        }
        return count;
      }

      expect(energy(200), greaterThan(2 * energy(5400)));
    },
    skip: ffmpeg == null ? 'Enable the desktop FFmpeg fixtures' : false,
  );
}
