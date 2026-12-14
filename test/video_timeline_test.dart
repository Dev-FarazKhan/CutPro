import 'package:cutpro/editor_models.dart';
import 'package:cutpro/video_timeline.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const first = VideoClipSegment(
    id: 'first',
    label: 'First',
    sourceStartMs: 2000,
    sourceEndMs: 4000,
    speed: 2,
  );
  const second = VideoClipSegment(
    id: 'second',
    label: 'Second',
    sourceStartMs: 500,
    sourceEndMs: 2500,
    sourcePath: 'other.mp4',
    speed: 0.5,
  );
  const project = EditorProjectState(
    id: 'p',
    title: 'Timeline',
    videoPath: 'original.mp4',
    rawVideoDurationMs: 5000,
    clips: [first, second],
  );

  test('maps trims and speed changes in both directions', () {
    final timeline = VideoTimeline(project);
    expect(timeline.durationMs, 5000);
    expect(timeline.spans.first.sourceAt(500), 3000);
    expect(timeline.spans.first.timelineAt(3000), 500);
    expect(timeline.spans.last.sourceAt(3000), 1500);
    expect(timeline.spans.last.timelineAt(1500), 3000);
  });

  test('cut boundaries and end use the right source, even when reordered', () {
    final timeline = VideoTimeline(project);
    expect(timeline.indexAt(999), 0);
    expect(timeline.indexAt(1000), 1);
    expect(timeline.spans.last.sourceAt(5000), 2499);
    final reordered = VideoTimeline(project.copyWith(clips: [second, first]));
    expect(reordered.spans[reordered.indexAt(0)].path, 'other.mp4');
    expect(reordered.spans[reordered.indexAt(4000)].path, 'original.mp4');
  });

  test(
    'round trips imported source paths and legacy clips use project source',
    () {
      final restored = EditorProjectState.fromJson(project.toJson());
      expect(VideoTimeline(restored).spans.map((span) => span.path), [
        'original.mp4',
        'other.mp4',
      ]);
      expect(VideoTimeline(project.copyWith(clips: [])).indexAt(0), -1);
    },
  );
}
