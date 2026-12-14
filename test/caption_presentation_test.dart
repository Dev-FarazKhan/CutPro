import 'package:cutpro/editor_models.dart';
import 'package:cutpro/offline_caption_data.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('highlight retains the complete shaped Urdu and English phrase', () {
    const text = 'ہمیں CutPro پسند ہے۔';
    final words = text.split(' ');
    final result = OfflineCaptionData.fromDecoded([
      {'text': text, 'startMs': 100, 'endMs': 1300, 'words': [
        for (final (index, word) in words.indexed)
          {'text': word, 'startMs': 100 + 300 * index,
            'endMs': 400 + 300 * index},
      ]},
    ], timelineStart: 900, durationMs: 1600, words: false, highlight: true);
    expect(result.cues.map((cue) => cue.text), List.filled(4, text));
    expect(result.cues.map((cue) => cue.highlightedWord), [0, 1, 2, 3]);
    expect(result.cues.map((cue) => cue.startMs), [1000, 1300, 1600, 1900]);
    final restored = TextLayerItem.fromJson(const TextLayerItem(id: '1',
      text: text, startMs: 1000, endMs: 1300, highlightedWord: 1).toJson());
    expect(restored.highlightedWord, 1);
    expect(restored.copyWith(text: 'Corrected').highlightedWord, -1);
  });

  test('uncertain Urdu subwords fall back to the exact phrase', () {
    const text = 'ہمیں کامیاب ہونا ہے';
    final data = [
      {'text': text, 'startMs': 100, 'endMs': 1300, 'words': [
        {'text': 'ہم', 'startMs': 100, 'endMs': 180},
        {'text': 'یں', 'startMs': 180, 'endMs': 500},
      ]},
    ];
    for (final highlight in [false, true]) {
      final result = OfflineCaptionData.fromDecoded(data, timelineStart: 0,
        durationMs: 1600, words: !highlight, highlight: highlight);
      expect(result.cues.single.text, text);
      expect(result.cues.single.highlightedWord, -1);
      expect(result.cues.single.animated, isFalse);
    }
  });
}
