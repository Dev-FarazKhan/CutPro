import 'package:cutpro/editor_models.dart';
import 'package:cutpro/starter_templates.dart';
import 'package:cutpro/transition_overlap.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final template in StarterTemplate.library) {
    test('creates an editable ${template.name} timeline', () {
      const footage = [
        (path: 'a.mp4', name: 'First shot', durationMs: 8000),
        (path: 'b.mp4', name: 'Second shot', durationMs: 8000),
      ];
      final project = template.create(
        footage,
        DateTime.fromMillisecondsSinceEpoch(4000),
      );
      final reopened = EditorProjectState.fromJson(project.toJson());
      expect(reopened.clips.map((clip) => clip.sourcePath), ['a.mp4', 'b.mp4']);
      expect(reopened.totalTimelineMs, template.durationMs);
      expect(reopened.textLayers[1].text, template.title);
      expect(reopened.aspectRatioLabel, template.ratio);
      expect(
        TransitionOverlap.presets.containsKey(reopened.clips.last.transitionIn),
        isTrue,
      );
      expect(
        () => template.create(footage.take(1).toList(), DateTime.now()),
        throwsFormatException,
      );
    });
  }
  test('source slot changes preserve template duration, keyframes and transitions', () {
    final template = StarterTemplate.library.first;
    const clips = [
      (path: 'opening.mp4', name: 'Opening', durationMs: 9000),
      (path: 'ending.mp4', name: 'Ending', durationMs: 7000),
    ];
    final draft = template.create(clips, DateTime(2026), sourceStarts: [700, 1900]);
    expect(draft.clips.map((clip) => clip.sourceStartMs), [700, 1900]);
    expect(draft.totalTimelineMs, template.durationMs);
    final oldSecond = draft.clips.last;
    final replacement = oldSecond.withSourceWindow(
      path: 'replacement.mp4', name: 'Replacement', startMs: 1100,
      sourceDurationMs: 6000, resetTracking: true,
    );
    final state = draft.copyWith(clips: [draft.clips.first, replacement]);
    final restored = EditorProjectState.fromJson(state.toJson());
    expect(restored.totalTimelineMs, draft.totalTimelineMs);
    expect(restored.clips.last.sourceStartMs, 1100);
    expect(restored.clips.last.sourceEndMs, 1100 + oldSecond.rawDurationMs);
    expect(restored.clips.last.sourcePath, 'replacement.mp4');
    expect(restored.clips.last.transitionIn, oldSecond.transitionIn);
    expect(restored.clips.last.keyframes.map((point) => point.value),
      oldSecond.keyframes.map((point) => point.value));
    expect(() => template.create(clips, DateTime(2026), sourceStarts: [8000, 0]),
      throwsFormatException);
  });
}
