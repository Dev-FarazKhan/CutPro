import 'package:cutpro/editor_models.dart';
import 'package:cutpro/video_timeline.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('reverse playback maps the trimmed source in descending order', () {
    const clip = VideoClipSegment(id: 'r', label: 'Reverse',
      sourceStartMs: 1000, sourceEndMs: 3000, isReversed: true);
    const span = VideoTimelineSpan(clip, 'fixture.mp4', 500);
    expect(span.sourceAt(500), 2999);
    expect(span.sourceAt(1500), 1999);
    expect(span.sourceAt(2500), 1000);
    expect(span.timelineAt(1999), 1500);
  });
}
