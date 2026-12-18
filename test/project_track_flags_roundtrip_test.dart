import 'package:cutpro/editor_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('track lock and visibility flags survive project serialization independently', () {
    const project = EditorProjectState(id: 'p', title: 'Draft', videoPath: 'a.mp4',
      rawVideoDurationMs: 1000, lockedTracks: 1, hiddenTracks: 8);
    final restored = EditorProjectState.fromJson(project.toJson());
    expect(restored.trackLocked(EditorTrack.video), isTrue);
    expect(restored.trackHidden(EditorTrack.video), isFalse);
    expect(restored.trackHidden(EditorTrack.audio), isTrue);
    expect(restored.trackLocked(EditorTrack.audio), isFalse);
  });
}
