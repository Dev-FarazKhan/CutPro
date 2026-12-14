import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'support/ffmpeg_fixture.dart';

void main() {
  final ffmpeg = Platform.environment['CUTPRO_TEST_FFMPEG'];
  final skip = ffmpeg == null ? 'Enable desktop FFmpeg fixture checks' : false;

  test(
    'unbounded PCM is capped by the fixture even without an output -t',
    () async {
      final work = await Directory.systemTemp.createTemp('cutpro-fixture-cap-');
      addTearDown(() => work.delete(recursive: true));
      final path = '${work.path}/marker.pcm';
      final result = await runFfmpegFixture(ffmpeg!, [
        '-v',
        'error',
        '-f',
        'lavfi',
        '-i',
        'anullsrc=r=48000:cl=mono',
        '-af',
        'apad',
        '-f',
        's16le',
        '-c:a',
        'pcm_s16le',
        path,
      ], mediaLimit: const Duration(milliseconds: 120));
      expect(result.exitCode, 0, reason: '${result.stderr}');
      expect(await File(path).length(), 11520);
    },
    skip: skip,
  );

  test('timeout kills a real-time FFmpeg fixture before reclaiming its partial output', () async {
    final work = await Directory.systemTemp.createTemp('cutpro-fixture-stop-');
    addTearDown(() => work.delete(recursive: true));
    final path = '${work.path}/partial.pcm';
    await expectLater(
      runFfmpegFixture(ffmpeg!, [
        '-v',
        'error',
        '-re',
        '-f',
        'lavfi',
        '-i',
        'anullsrc=r=48000:cl=mono',
        '-f',
        's16le',
        '-c:a',
        'pcm_s16le',
        path,
      ], timeout: const Duration(milliseconds: 500)),
      throwsA(isA<TimeoutException>()),
    );
    expect(await File(path).exists(), isFalse);
  }, skip: skip);
}
