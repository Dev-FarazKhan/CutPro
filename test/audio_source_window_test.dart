import 'package:cutpro/audio_mix.dart';
import 'package:cutpro/editor_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('extracted audio requires a source offset and respects playback rate', () {
    const item = AudioTrackItem(id: 'a', title: 'Extract', filePath: 'a.mp4',
      startMs: 2000, durationMs: 1000, isExtracted: true, speed: 2);
    expect(const AudioMixTrack(item).valid, isFalse);
    final track = AudioMixTrack(item.copyWith(sourceStartMs: 1000));
    expect(track.valid, isTrue);
    expect(track.sourceAt(1900), 1000);
    expect(track.sourceAt(2500), 2000);
    expect(track.sourceAt(3500), 3000);
  });
}
