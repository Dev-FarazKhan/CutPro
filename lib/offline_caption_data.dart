import 'dart:convert';
import 'dart:typed_data';

enum CaptionPresentation { phrases, highlight, words }

typedef OfflineCue = ({String text, int startMs, int endMs, bool animated,
    int highlightedWord});

class OfflineCaptionData {
  const OfflineCaptionData(this.cues, this.phraseFallbacks, {this.estimatedWordTimings = 0});

  final List<OfflineCue> cues;
  final int phraseFallbacks;
  final int estimatedWordTimings;

  static OfflineCaptionData decode(
    Uint8List json, {
    required int timelineStart,
    required int durationMs,
    required bool words,
    int? wordLimit,
    bool highlight = false,
  }) {
    return fromDecoded(
      jsonDecode(utf8.decode(json)),
      timelineStart: timelineStart,
      durationMs: durationMs,
      words: words,
      wordLimit: wordLimit,
      highlight: highlight,
    );
  }

  static OfflineCaptionData fromDecoded(
    Object? raw, {
    required int timelineStart,
    required int durationMs,
    required bool words,
    int? wordLimit,
    bool highlight = false,
  }) {
    if (raw is! List) {
      throw const FormatException(
        'The speech engine returned invalid captions.',
      );
    }
    final result = <OfflineCue>[];
    var fallbacks = 0;
    var emittedWords = 0;
    var estimates = 0;
    for (final segment in raw) {
      final cue = _cue(segment, 0, durationMs, timelineStart, animated: false);
      if (cue == null) continue;
      if (segment is Map && segment['words'] is List) {
        final nativeWords = segment['words'] as List;
        final limitAllowsWords = wordLimit == null ||
            emittedWords + nativeWords.length <= wordLimit;
        final longPhrase = cue.text.runes.length > 52 ||
            cue.endMs - cue.startMs > 3500;
        if (words || highlight ? limitAllowsWords : longPhrase) {
          final parsed = _verifiedWords(nativeWords, cue, timelineStart);
          if (parsed != null) {
            estimates += nativeWords.where((word) => word is Map && word['estimated'] == true).length;
            final completeWords = nativeWords.every((word) =>
                word is Map &&
                word['text'] is String &&
                RegExp(r'^\S+$').hasMatch((word['text'] as String).trim()));
            if (highlight && completeWords &&
                nativeWords.every((word) => word['estimated'] != true)) {
              emittedWords += parsed.length;
              for (final group in _phraseGroups(parsed)) {
                final phrase = group.map((word) => word.text).join(' ');
                for (final (index, word) in group.indexed) {
                  result.add((text: phrase, startMs: word.startMs,
                    endMs: index + 1 < group.length
                        ? group[index + 1].startMs : word.endMs,
                    animated: false, highlightedWord: index));
                }
              }
            } else if (words && (!cue.text.contains(RegExp(r'[\u0600-\u08ff]')) ||
                completeWords)) {
              emittedWords += parsed.length;
              result.addAll(parsed);
            } else {
              if (highlight || words) fallbacks++;
              for (final group in _phraseGroups(parsed)) {
                result.add((text: group.map((word) => word.text).join(' '),
                  startMs: group.first.startMs, endMs: group.last.endMs,
                  animated: false, highlightedWord: -1));
              }
            }
            continue;
          }
        }
      }
      if (words || highlight) fallbacks++;
      result.add(cue);
    }
    // Native segments may arrive out of order; retain the original order for
    // equally timed cues so the review and window merge remain deterministic.
    final ordered = result.indexed.toList()..sort((a, b) {
      final byStart = a.$2.startMs.compareTo(b.$2.startMs);
      return byStart == 0 ? a.$1.compareTo(b.$1) : byStart;
    });
    return OfflineCaptionData(
      List.unmodifiable(ordered.map((entry) => entry.$2)),
      fallbacks, estimatedWordTimings: estimates,
    );
  }

  static List<OfflineCue>? _verifiedWords(
    List<dynamic> nativeWords,
    OfflineCue cue,
    int offset,
  ) {
    if (nativeWords.isEmpty) return null;
    final parsed = <OfflineCue>[];
    var previousEnd = cue.startMs;
    for (final item in nativeWords) {
      // Do not silently shift an overlapping or out-of-range word to make
      // its timing look reliable. Keep the complete phrase instead.
      if (item is! Map) return null;
      final start = item['startMs'];
      final end = item['endMs'];
      if (start is! int || end is! int ||
          start < previousEnd - offset || end > cue.endMs - offset ||
          end <= start) {
        return null;
      }
      final word = _cue(item, previousEnd - offset, cue.endMs - offset,
          offset, animated: true);
      if (word == null) return null;
      parsed.add(word);
      previousEnd = word.endMs;
    }
    String normalized(String text) => text.trim().replaceAll(RegExp(r'\s+'), ' ');
    return normalized(parsed.map((word) => word.text).join(' ')) ==
            normalized(cue.text)
        ? parsed
        : null;
  }

  static Iterable<List<OfflineCue>> _phraseGroups(List<OfflineCue> words) sync* {
    var start = 0;
    var characters = words.first.text.runes.length;
    for (var end = 1; end <= words.length; end++) {
      final next = end == words.length ? null : words[end];
      if (next != null &&
          end - start < 8 &&
          characters + 1 + next.text.runes.length <= 52 &&
          next.endMs - words[start].startMs <= 3500 &&
          next.startMs - words[end - 1].endMs < 550) {
        characters += 1 + next.text.runes.length;
        continue;
      }
      yield words.sublist(start, end);
      if (next == null) return;
      start = end;
      characters = next.text.runes.length;
    }
  }

  static OfflineCue? _cue(
    Object? data,
    int minimum,
    int maximum,
    int offset, {
    required bool animated,
  }) {
    if (data is! Map || maximum <= minimum) return null;
    final original = data['text'];
    final start = data['startMs'];
    final end = data['endMs'];
    if (original is! String || start is! int || end is! int) return null;
    final text = original.trim();
    final from = start.clamp(minimum, maximum);
    final to = end.clamp(minimum, maximum);
    if (text.isEmpty || to <= from || text.length > 4000) return null;
    return (
      text: text,
      startMs: from + offset,
      endMs: to + offset,
      animated: animated,
      highlightedWord: -1,
    );
  }
}
