import 'package:cutpro/editor_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('replacement preserves clip duration and relative frozen frame', () {
    const clip = VideoClipSegment(id: 'v', label: 'Original', sourceStartMs: 1000,
      sourceEndMs: 3000, isFrozen: true, freezeSourceMs: 1500);
    final replaced = clip.withSourceWindow(path: 'new.mp4', name: 'New',
      startMs: 500, sourceDurationMs: 4000);
    expect(replaced.sourcePath, 'new.mp4');
    expect(replaced.rawDurationMs, 2000);
    expect(replaced.freezeSourceMs, 1000);
    expect(replaced.effectiveDurationMs, clip.effectiveDurationMs);
    expect(() => clip.withSourceWindow(path: 'short.mp4', name: 'Short',
      startMs: 500, sourceDurationMs: 1000), throwsFormatException);
  });
}
