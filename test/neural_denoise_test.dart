import 'dart:io';

import 'support/ffmpeg_fixture.dart';
import 'dart:typed_data';

import 'package:cutpro/audio_mix.dart';
import 'package:cutpro/editor_models.dart';
import 'package:cutpro/neural_denoise.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('voice cleanup is available only with staged weights and persists', () {
    const track = AudioTrackItem(
      id: 'v',
      title: 'Voice',
      filePath: 'voice.wav',
      startMs: 0,
      durationMs: 800,
      neuralDenoise: .65,
    );
    final loaded = AudioTrackItem.fromJson(track.toJson());
    final mix = AudioMixTrack(loaded);
    expect(mix.valid, isTrue);
    expect(mix.processed, isTrue);
    expect(() => mix.ffmpegFilter(1, 1000), throwsFormatException);
    expect(
      mix.ffmpegFilter(1, 1000, neuralModel: 'weights.rnnn'),
      contains('mix=0.65'),
    );
  });

  final ffmpeg = Platform.environment['CUTPRO_TEST_FFMPEG'];
  test(
    'FFmpeg runs the bundled network and attenuates offline noise',
    () async {
      final scratch = await Directory.systemTemp.createTemp(
        'cutpro_voice_cleanup_',
      );
      addTearDown(() => scratch.delete(recursive: true));
      await File(NeuralDenoise.asset).copy('${scratch.path}/model.rnnn');
      Future<int> energy(String file, List<String> args) async {
        final result = await runFfmpegFixture(ffmpeg!, [
          '-v',
          'error',
          '-f',
          'lavfi',
          '-i',
          'anoisesrc=color=white:a=0.25:d=1:r=48000:seed=32',
          ...args,
          '-ar',
          '48000',
          '-c:a',
          'pcm_s16le',
          '-f',
          's16le',
          file,
        ], workingDirectory: scratch.path);
        expect(result.exitCode, 0, reason: '${result.stderr}');
        final samples = ByteData.sublistView(
          await File('${scratch.path}/$file').readAsBytes(),
        );
        expect(samples.lengthInBytes, greaterThanOrEqualTo(95040));
        var magnitude = 0;
        for (var offset = 24000; offset < 88000; offset += 2) {
          magnitude += samples.getInt16(offset, Endian.little).abs();
        }
        return magnitude;
      }

      final dry = await energy('dry.pcm', []);
      final wet = await energy('wet.pcm', [
        '-af',
        NeuralDenoise.filter('${scratch.path}/model.rnnn', 1),
      ]);
      final partial = await energy('partial.pcm', [
        '-af',
        NeuralDenoise.filter('${scratch.path}/model.rnnn', .5),
      ]);
      expect(wet, lessThan(dry * .95));
      expect(partial, greaterThan(wet));
      expect(partial, lessThan(dry));
    },
    skip: ffmpeg == null ? 'Enable the desktop FFmpeg fixtures' : false,
  );
}
