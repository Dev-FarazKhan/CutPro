import 'package:cutpro/offline_caption_data.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('malformed payload fails with a format exception', () {
    expect(() => OfflineCaptionData.fromDecoded({}, timelineStart: 0, durationMs: 1000, words: false),
        throwsFormatException);
  });

  test('blank and invalid cues are omitted and valid times are bounded', () {
    final data = OfflineCaptionData.fromDecoded([
      {'text': ' ', 'startMs': 0, 'endMs': 100},
      {'text': 'Invalid', 'startMs': 200, 'endMs': 100},
      {'text': ' Valid ', 'startMs': -50, 'endMs': 1500},
    ], timelineStart: 500, durationMs: 1000, words: false);
    expect(data.cues, hasLength(1));
    expect(data.cues.single.text, 'Valid');
    expect(data.cues.single.startMs, 500);
    expect(data.cues.single.endMs, 1500);
  });
}
