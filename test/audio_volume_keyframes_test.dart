import 'dart:io';

import 'support/ffmpeg_fixture.dart';
import 'dart:typed_data';

import 'package:cutpro/audio_mix.dart';
import 'package:cutpro/editor_models.dart';
import 'package:cutpro/motion_path.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const track = AudioTrackItem(
    id: 'v',
    title: 'Voiceover',
    filePath: 'voice.wav',
    startMs: 500,
    durationMs: 1000,
    volume: 0,
    fadeInMs: 0,
    fadeOutMs: 0,
    volumeKeyframes: [MotionPoint(0, 0, 0), MotionPoint(900, .9, 0)],
  );

  test('audio volume automation persists and interpolates over track time', () {
    final item = AudioTrackItem.fromJson(track.toJson());
    final mix = AudioMixTrack(item);
    expect(mix.valid, isTrue);
    expect(mix.hasSignal, isTrue);
    expect(mix.gainAt(950), closeTo(.45, .01));
    expect(mix.gainAt(1500), 0);
  });

  final ffmpeg = Platform.environment['CUTPRO_TEST_FFMPEG'];
  test('automated volume changes match the rendered track window', () async {
    final scratch = await Directory.systemTemp.createTemp(
      'cutpro_volume_keyframes_',
    );
    addTearDown(() => scratch.delete(recursive: true));
    final out = '${scratch.path}/track.pcm';
    final result = await runFfmpegFixture(ffmpeg!, [
      '-v',
      'error',
      '-f',
      'lavfi',
      '-i',
      'anullsrc=r=48000:cl=stereo:d=2',
      '-f',
      'lavfi',
      '-i',
      'sine=f=700:r=48000:d=1',
      '-filter_complex',
      AudioMixTrack.filterGraph([AudioMixTrack(track)], 2000).join(';'),
      '-map',
      '[mix]',
      '-ac',
      '1',
      '-ar',
      '48000',
      '-f',
      's16le',
      out,
    ]);
    expect(result.exitCode, 0, reason: '${result.stderr}');
    final pcm = ByteData.sublistView(await File(out).readAsBytes());
    int energy(int start) {
      var total = 0;
      for (var i = start * 48; i < (start + 75) * 48; i++) {
        total += pcm.getInt16(i * 2, Endian.little).abs();
      }
      return total;
    }

    expect(energy(370), 0);
    expect(energy(1300), greaterThan(energy(630) * 2));
    expect(energy(1600), 0);
  }, skip: ffmpeg == null ? 'Enable the desktop FFmpeg fixtures' : false);
}
