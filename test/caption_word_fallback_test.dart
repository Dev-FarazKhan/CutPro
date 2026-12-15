import 'package:cutpro/offline_caption_data.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('mismatched recognized words fall back to the intact phrase', () {
    final data = OfflineCaptionData.fromDecoded([
      {'text': 'Hello world', 'startMs': 0, 'endMs': 1000,
       'words': [{'text': 'Hello', 'startMs': 0, 'endMs': 400}]},
    ], timelineStart: 100, durationMs: 1000, words: true);
    expect(data.phraseFallbacks, 1);
    expect(data.cues.single.text, 'Hello world');
    expect(data.cues.single.animated, isFalse);
    expect(data.cues.single.startMs, 100);
  });

  test('word budget retains the whole phrase when exceeded', () {
    final data = OfflineCaptionData.fromDecoded([
      {'text': 'one two', 'startMs': 0, 'endMs': 1000,
       'words': [
         {'text': 'one', 'startMs': 0, 'endMs': 450},
         {'text': 'two', 'startMs': 450, 'endMs': 1000},
       ]},
    ], timelineStart: 0, durationMs: 1000, words: true, wordLimit: 1);
    expect(data.phraseFallbacks, 1);
    expect(data.cues.single.text, 'one two');
  });
}
