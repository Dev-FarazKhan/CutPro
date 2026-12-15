import 'editor_models.dart';

/// A half-open interval on the primary video track.
class VideoTimelineSpan {
  const VideoTimelineSpan(this.clip, this.path, this.startMs);

  final VideoClipSegment clip;
  final String path;
  final int startMs;
  int get endMs => startMs + clip.effectiveDurationMs;

  int get frozenFrame => (clip.freezeSourceMs ?? clip.sourceStartMs).clamp(
    clip.sourceStartMs,
    clip.sourceEndMs - 1,
  );

  int sourceAt(int timelineMs) {
    if (clip.isFrozen) return frozenFrame;
    final elapsed = (timelineMs - startMs).clamp(0, clip.effectiveDurationMs);
    final curve = clip.speedCurve;
    final source = clip.speedPoints.isEmpty || !curve.valid
        ? elapsed * clip.speed.clamp(.25, 4.0)
        : curve.sourceFraction(elapsed / clip.rawDurationMs) *
              clip.rawDurationMs;
    final offset = source.round().clamp(0, clip.rawDurationMs - 1);
    return clip.isReversed
        ? clip.sourceEndMs - 1 - offset
        : clip.sourceStartMs + offset;
  }

  int timelineAt(int sourceMs) {
    final offset = clip.isReversed
        ? clip.sourceEndMs - 1 - sourceMs
        : sourceMs - clip.sourceStartMs;
    final curve = clip.speedCurve;
    final mapped = clip.speedPoints.isEmpty || !curve.valid
        ? offset / clip.speed.clamp(.25, 4.0)
        : curve.mappedFraction(offset / clip.rawDurationMs) *
              clip.rawDurationMs;
    return (startMs + mapped.round()).clamp(startMs, endMs);
  }
}

class VideoTimeline {
  VideoTimeline(EditorProjectState project) {
    var cursor = 0;
    spans = List.unmodifiable(
      project.clips.indexed.map((entry) {
        final (index, clip) = entry;
        cursor -= project.overlapAt(index);
        final span = VideoTimelineSpan(
          clip,
          clip.sourcePath ?? project.videoPath,
          cursor,
        );
        cursor = span.endMs;
        return span;
      }),
    );
    durationMs = cursor;
  }

  late final List<VideoTimelineSpan> spans;
  late final int durationMs;

  int stepFrame(int timelineMs, int direction, int fps) {
    final rate = fps.clamp(1, 120);
    final frame = (timelineMs * rate / 1000).round() + direction;
    return (frame * 1000 / rate).round().clamp(0, durationMs);
  }

  int snapToCut(int timelineMs, int toleranceMs) {
    final index = indexAt(timelineMs);
    if (index < 0) return 0;
    final span = spans[index];
    final cuts = [
      span.startMs,
      span.endMs,
      if (index + 1 < spans.length) spans[index + 1].startMs,
      if (index > 0) spans[index - 1].endMs,
    ];
    final nearest = cuts.reduce(
      (a, b) => (timelineMs - a).abs() <= (timelineMs - b).abs() ? a : b,
    );
    return (timelineMs - nearest).abs() <= toleranceMs ? nearest : timelineMs;
  }

  int indexAt(int timelineMs) {
    if (spans.isEmpty) return -1;
    final time = timelineMs.clamp(0, durationMs - 1);
    var left = 0;
    var right = spans.length - 1;
    while (left < right) {
      final middle = (left + right + 1) ~/ 2;
      if (time >= spans[middle].startMs) {
        left = middle;
      } else {
        right = middle - 1;
      }
    }
    return left;
  }
}
