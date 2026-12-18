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
  VideoTimeline(EditorProjectState project)
      : _sourceClips = project.clips, _sourcePath = project.videoPath, _fps = project.fps {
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
    _cuts = <int>{0, durationMs, for (final span in spans) ...[span.startMs, span.endMs]}
        .toList()..sort();
  }

  final List<VideoClipSegment> _sourceClips;
  final String _sourcePath;
  final int _fps;
  late final List<int> _cuts;

  /// Project snapshots share the clip list for non-video edits.
  VideoTimeline forProject(EditorProjectState project) =>
      identical(_sourceClips, project.clips) &&
          _sourcePath == project.videoPath && _fps == project.fps
      ? this : VideoTimeline(project);

  late final List<VideoTimelineSpan> spans;
  late final int durationMs;

  int stepFrame(int timelineMs, int direction, int fps) {
    final time = timelineMs.clamp(0, durationMs);
    if (direction == 0) return time;
    final rate = fps.clamp(1, 120);
    final nearest = (time * rate / 1000).round();
    final nearestMs = (nearest * 1000 / rate).round();
    // An off-grid playhead must visit the next frame, not skip over it.
    final correction = direction > 0 && nearestMs > time
        ? -1 : direction < 0 && nearestMs < time ? 1 : 0;
    final frame = nearest + direction + correction;
    return (frame * 1000 / rate).round().clamp(0, durationMs);
  }

  int snapToCut(int timelineMs, int toleranceMs) {
    final time = timelineMs.clamp(0, durationMs);
    var left = 0;
    var right = _cuts.length - 1;
    while (left < right) {
      final mid = (left + right) ~/ 2;
      if (_cuts[mid] < time) {
        left = mid + 1;
      } else {
        right = mid;
      }
    }
    final upper = _cuts[left];
    final lower = left > 0 ? _cuts[left - 1] : upper;
    final nearest = time - lower <= upper - time ? lower : upper;
    return (time - nearest).abs() <= toleranceMs ? nearest : time;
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
