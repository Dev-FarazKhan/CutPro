import 'dart:io';
import 'dart:typed_data';

import 'package:cutpro/audio_mix.dart';
import 'package:cutpro/editor_models.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/ffmpeg_fixture.dart';

void main() {
  const track = AudioTrackItem(
    id: 'overlay',
    title: 'Overlay',
    filePath: 'tone.wav',
    startMs: 0,
    durationMs: 1000,
    volume: 1,
    fadeInMs: 0,
    fadeOutMs: 0,
  );

  test('the shared mix limits peaks without automatic amplification', () {
    final graph = AudioMixTrack.filterGraph([const AudioMixTrack(track)], 1000);
    expect(graph.last, contains('normalize=0,alimiter=limit=0.95:level=0:latency=1[mix]'));
  });

  final ffmpeg = Platform.environment['CUTPRO_TEST_FFMPEG'];
  test('overlapping loud tracks avoid PCM clipping without shifting duration', () async {
    final scratch = await Directory.systemTemp.createTemp('cutpro_peak_limit_');
    addTearDown(() => scratch.delete(recursive: true));
    final output = '${scratch.path}/mix.pcm';
    final result = await runFfmpegFixture(ffmpeg!, [
      '-v', 'error',
      for (var index = 0; index < 2; index++) ...[
        '-f', 'lavfi', '-i', 'aevalsrc=0.8*sin(2*PI*1000*t):s=48000:d=1',
      ],
      '-filter_complex', AudioMixTrack.filterGraph([const AudioMixTrack(track)], 1000).join(';'),
      '-map', '[mix]', '-ac', '1', '-ar', '48000', '-f', 's16le', output,
    ]);
    expect(result.exitCode, 0, reason: '${result.stderr}');
    final samples = ByteData.sublistView(await File(output).readAsBytes());
    expect(samples.lengthInBytes, 48000 * 2);
    var peak = 0;
    for (var offset = 0; offset < samples.lengthInBytes; offset += 2) {
      final magnitude = samples.getInt16(offset, Endian.little).abs();
      if (magnitude > peak) peak = magnitude;
    }
    expect(peak, greaterThan(25000));
    expect(peak, lessThan(32000));
  }, skip: ffmpeg == null ? 'Enable the desktop FFmpeg fixtures' : false);
}
