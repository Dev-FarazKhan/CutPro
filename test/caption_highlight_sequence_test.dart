import 'package:cutpro/offline_caption_data.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('verified words highlight in order and carry timeline offset', () {
    final data = OfflineCaptionData.fromDecoded([
      {'text': 'one two', 'startMs': 0, 'endMs': 1000,
       'words': [
         {'text': 'one', 'startMs': 100, 'endMs': 400},
         {'text': 'two', 'startMs': 500, 'endMs': 900},
       ]},
    ], timelineStart: 2000, durationMs: 1000, words: false, highlight: true);
    expect(data.phraseFallbacks, 0);
    expect(data.cues.map((c) => c.highlightedWord), [0, 1]);
    expect(data.cues.map((c) => c.text), ['one two', 'one two']);
    expect(data.cues.first.startMs, 2100);
    expect(data.cues.first.endMs, 2500);
    expect(data.cues.last.endMs, 2900);
  });
}
