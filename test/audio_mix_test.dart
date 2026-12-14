import 'package:cutpro/audio_mix.dart';
import 'package:cutpro/editor_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const item = AudioTrackItem(
    id: 'a',
    title: 'Music',
    filePath: 'music.m4a',
    startMs: 1000,
    durationMs: 2000,
    volume: .8,
    fadeInMs: 500,
    fadeOutMs: 500,
    sourceStartMs: 200,
    speed: 2,
  );

  test('preview timing and fade gains use the same clip window as export', () {
    const track = AudioMixTrack(item);
    expect(track.activeAt(999), isFalse);
    expect(track.gainAt(1250), closeTo(.4, .001));
    expect(track.gainAt(2000), .8);
    expect(track.gainAt(2750), closeTo(.4, .001));
    expect(track.activeAt(3000), isFalse);
    expect(track.sourceAt(1500), 1200);
    final filter = track.ffmpegFilter(1, 2400);
    expect(filter, contains('atrim=duration=1.400000'));
    expect(filter, contains('afade=t=out:st=1.500000'));
    expect(filter, contains('adelay=1000:all=1'));
  });

  test(
    'detached audio preserves trim and rejects legacy ambiguous offsets',
    () {
      final saved = AudioTrackItem.fromJson(
        item.copyWith(isExtracted: true).toJson(),
      );
      expect(saved.sourceStartMs, 200);
      expect(saved.speed, 2);
      final legacy = saved.toJson()..remove('sourceStartMs');
      expect(AudioMixTrack(AudioTrackItem.fromJson(legacy)).valid, isFalse);
      expect(AudioMixTrack(saved.copyWith(isMuted: true)).gainAt(1800), 0);
    },
  );
}
