import 'package:cutpro/audio_mix.dart';
import 'package:cutpro/editor_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('overlapping fade requests are constrained to the track duration', () {
    const item = AudioTrackItem(id: 'a', title: 'Audio', filePath: 'a.wav',
      startMs: 500, durationMs: 1000, volume: 1, fadeInMs: 700, fadeOutMs: 800);
    const track = AudioMixTrack(item);
    expect(track.valid, isTrue);
    expect(track.fadeInMs, 700);
    expect(track.fadeOutMs, 300);
    expect(track.gainAt(499), 0);
    expect(track.gainAt(850), closeTo(.5, .001));
    expect(track.gainAt(1200), 1);
    expect(track.gainAt(1350), closeTo(.5, .001));
    expect(track.gainAt(1500), 0);
  });
}
