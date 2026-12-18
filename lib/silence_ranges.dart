typedef ClipRange = ({int start, int end});

class SilenceRanges {
  static final _event = RegExp(
    r'\bsilence_(start|end):\s*([+-]?(?:\d+(?:\.\d*)?|\.\d+)(?:[eE][+-]?\d+)?)(?=\s|$)',
  );

  static List<ClipRange> parse(String logs, int sourceStart, int sourceEnd) {
    final length = sourceEnd - sourceStart;
    if (length <= 0) return [];
    final output = <ClipRange>[];
    int? start;
    void close(int end) {
      final from = start;
      if (from != null && end > from) {
        output.add((start: sourceStart + from, end: sourceStart + end));
      }
      start = null;
    }

    for (final match in _event.allMatches(logs)) {
      final seconds = double.tryParse(match[2]!);
      if (seconds == null || !seconds.isFinite) continue;
      // Clamp in seconds before conversion to avoid overflow in round().
      final time = seconds <= 0
          ? 0
          : seconds >= length / 1000
          ? length
          : (seconds * 1000).round().clamp(0, length);
      if (match[1] == 'start') {
        start ??= time;
      } else {
        close(time);
      }
    }
    close(length);
    return output;
  }

  static List<ClipRange> retain(ClipRange source, Iterable<ClipRange> remove) {
    if (source.end <= source.start) return [];
    final cuts = remove.toList()..sort((a, b) => a.start.compareTo(b.start));
    final output = <ClipRange>[];
    var cursor = source.start;
    for (final cut in cuts) {
      final from = cut.start.clamp(cursor, source.end);
      final to = cut.end.clamp(cursor, source.end);
      if (to <= from) continue;
      if (from > cursor) output.add((start: cursor, end: from));
      cursor = to;
    }
    if (cursor < source.end) output.add((start: cursor, end: source.end));
    return output;
  }
}
