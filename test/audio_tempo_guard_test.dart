import 'package:cutpro/audio_mix.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('invalid tempo fails before entering the factorization loop', () {
    for (final speed in [0.0, -1.0, double.nan, double.infinity]) {
      expect(() => AudioMixTrack.tempo(speed), throwsArgumentError);
    }
  });
  test('extreme supported speeds are factored into valid atempo stages', () {
    expect(AudioMixTrack.tempo(4), 'atempo=2,atempo=2.0');
    expect(AudioMixTrack.tempo(.25), 'atempo=0.5,atempo=0.5');
  });
}
