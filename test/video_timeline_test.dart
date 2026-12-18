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

  test('frame stepping is directional from both on-grid and off-grid positions', () {
    final timeline = VideoTimeline(project);
    expect(timeline.stepFrame(20, 1, 30), 33);
    expect(timeline.stepFrame(20, -1, 30), 0);
    expect(timeline.stepFrame(33, 1, 30), 67);
    expect(timeline.stepFrame(60, -1, 30), 33);
    expect(timeline.stepFrame(20, 2, 30), 67);
    expect(timeline.stepFrame(0, -1, 30), 0);
    expect(timeline.stepFrame(5000, 1, 30), 5000);
    expect(timeline.stepFrame(20, 0, 30), 20);
  });

  test('cut snapping stays bounded and resolves ties to the earlier edge', () {
    final timeline = VideoTimeline(project);
    expect(timeline.snapToCut(960, 50), 1000);
    expect(timeline.snapToCut(960, 20), 960);
    expect(timeline.snapToCut(500, 500), 0);
    expect(timeline.snapToCut(-50, 0), 0);
    expect(timeline.snapToCut(5200, 0), 5000);
  });

  test('non-video edits reuse the timeline; video changes rebuild it', () {
    final timeline = VideoTimeline(project);
    expect(timeline.forProject(project.copyWith(title: 'Renamed')), same(timeline));
    expect(timeline.forProject(project.copyWith(fps: 30)), isNot(same(timeline)));
    expect(timeline.forProject(project.copyWith(videoPath: 'new.mp4')), isNot(same(timeline)));
    expect(timeline.forProject(project.copyWith(clips: [second, first])), isNot(same(timeline)));
  });
}
