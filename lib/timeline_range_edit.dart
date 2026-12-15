import 'dart:math' as math;

typedef TimelineRange = ({int start, int end});

enum TimelineRangeHandle { body, start, end }

class TimelineRangeEdit {
  const TimelineRangeEdit({
    required this.original,
    required this.duration,
    this.minimumStart = 0,
    this.maximumEnd,
    this.minimumLength = 100,
    this.blocked = const [],
    this.snapTargets = const [],
    this.snapDistance = 0,
  });

  final TimelineRange original;
  final int duration;
  final int minimumStart;
  final int? maximumEnd;
  final int minimumLength;
  final List<TimelineRange> blocked;
  final List<int> snapTargets;
  final int snapDistance;

  TimelineRange resolve(TimelineRangeHandle handle, int shift) {
    if (shift == 0) return original;
    final length = original.end - original.start;
    final minLength = math.min(minimumLength, length);
    var left = minimumStart;
    var right = maximumEnd ?? duration;
    if (handle != TimelineRangeHandle.body) {
      for (final range in blocked) {
        if (range.end <= original.start) left = math.max(left, range.end);
        if (range.start >= original.end) right = math.min(right, range.start);
      }
      return switch (handle) {
        TimelineRangeHandle.start => (
          start: _snap(original.start + shift, left, original.end - minLength),
          end: original.end,
        ),
        TimelineRangeHandle.end => (
          start: original.start,
          end: _snap(original.end + shift, original.start + minLength, right),
        ),
        TimelineRangeHandle.body => original,
      };
    }

    final obstacles = [...blocked]..sort((a, b) => a.start.compareTo(b.start));
    final target = original.start + shift;
    int? best;
    var gapStart = 0;
    for (var i = 0; i <= obstacles.length; i++) {
      final gapEnd = i < obstacles.length ? obstacles[i].start : duration;
      if (gapEnd - gapStart >= length) {
        final start = target.clamp(gapStart, gapEnd - length);
        if (best == null || (start - target).abs() < (best - target).abs()) {
          best = start;
          left = gapStart;
          right = gapEnd - length;
        }
      }
      if (i < obstacles.length) gapStart = math.max(gapStart, obstacles[i].end);
    }
    if (best == null) return original;
    final leading = _snap(best, left, right);
    final trailing = _snap(best + length, left + length, right + length) - length;
    final start = leading == best || trailing != best && (trailing - best).abs() < (leading - best).abs()
        ? trailing
        : leading;
    return (start: start, end: start + length);
  }

  int _snap(int value, int min, int max) {
    if (min > max) return value;
    final bounded = value.clamp(min, max);
    var best = bounded;
    var distance = snapDistance + 1;
    for (final target in snapTargets) {
      if (target < min || target > max) continue;
      final gap = (bounded - target).abs();
      if (gap >= distance) continue;
      distance = gap;
      best = target;
    }
    return best;
  }
}
