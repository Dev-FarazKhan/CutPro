typedef SrtCue = ({int startMs, int endMs, String text});

class SrtCaptions {
  // Keep integer millisecond timestamps exact on all supported Dart targets.
  static const _maxTimestampMs = 9007199254740991;
  static final _timing = RegExp(
    r'^(\d{2,}:\d{2}:\d{2},\d{3})\s+-->\s+(\d{2,}:\d{2}:\d{2},\d{3})$',
  );

  static List<SrtCue> decode(String source) {
    final normalized = source
        .replaceFirst(RegExp(r'^\uFEFF'), '')
        .replaceAll('\r\n', '\n')
        .replaceAll('\r', '\n')
        .trim();
    if (normalized.isEmpty) {
      throw const FormatException('The subtitle file is empty.');
    }
    return normalized.split(RegExp(r'\n[ \t]*\n+')).map((block) {
      final lines = block.trim().split('\n');
      if (lines.isNotEmpty && int.tryParse(lines.first.trim()) != null) {
        lines.removeAt(0);
      }
      final timing = lines.isEmpty
          ? null
          : _timing.firstMatch(lines.first.trim());
      final text = lines.skip(1).join('\n').trim();
      if (timing == null || text.isEmpty) {
        throw const FormatException('Invalid SRT cue.');
      }
      final start = _parseTime(timing[1]!);
      final end = _parseTime(timing[2]!);
      if (end <= start) {
        throw const FormatException('An SRT cue ends before it starts.');
      }
      return (startMs: start, endMs: end, text: text);
    }).toList();
  }

  static int _parseTime(String value) {
    final parts = value.split(RegExp('[:,]'));
    final hours = int.tryParse(parts[0]);
    final minutes = int.parse(parts[1]);
    final seconds = int.parse(parts[2]);
    final milliseconds = int.parse(parts[3]);
    final remainder = (minutes * 60 + seconds) * 1000 + milliseconds;
    if (hours == null ||
        hours < 0 ||
        minutes >= 60 ||
        seconds >= 60 ||
        hours > (_maxTimestampMs - remainder) ~/ 3600000) {
      throw const FormatException('Invalid SRT timestamp.');
    }
    return hours * 3600000 + remainder;
  }

  static String _time(int ms) {
    String pad(int value, int width) => value.toString().padLeft(width, '0');
    return '${pad(ms ~/ 3600000, 2)}:${pad(ms ~/ 60000 % 60, 2)}:'
        '${pad(ms ~/ 1000 % 60, 2)},${pad(ms % 1000, 3)}';
  }

  static String encode(Iterable<SrtCue> cues) {
    final sorted = cues.indexed.toList()..sort((a, b) {
      final byStart = a.$2.startMs.compareTo(b.$2.startMs);
      return byStart == 0 ? a.$1.compareTo(b.$1) : byStart;
    });
    final output = StringBuffer();
    for (var i = 0; i < sorted.length; i++) {
      final cue = sorted[i].$2;
      final text = cue.text
          .replaceAll('\r\n', '\n')
          .replaceAll('\r', '\n')
          .trim()
          .replaceAll(RegExp(r'\n[ \t]*\n+'), '\n');
      if (cue.startMs < 0 ||
          cue.endMs <= cue.startMs ||
          cue.endMs > _maxTimestampMs ||
          text.isEmpty) {
        throw const FormatException('Invalid SRT cue.');
      }
      output.writeln(i + 1);
      output.writeln('${_time(cue.startMs)} --> ${_time(cue.endMs)}');
      output.writeln(text);
      output.writeln();
    }
    return output.toString();
  }
}
