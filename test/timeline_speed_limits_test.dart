import 'package:cutpro/editor_models.dart';
import 'package:cutpro/video_timeline.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('clock uses the same bounded rate as effective clip duration', () {
    for (final rate in [.1, 8.0]) {
      final clip = VideoClipSegment(
        id: 'clip', label: 'Clip', sourceStartMs: 0,
        sourceEndMs: 4000, speed: rate,
      );
      final span = VideoTimelineSpan(clip, 'fixture.mp4', 0);
      expect(span.sourceAt(span.endMs ~/ 2), 2000);
      expect(span.timelineAt(2000), span.endMs ~/ 2);
    }
  });
}
