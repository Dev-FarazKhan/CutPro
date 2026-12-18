import 'package:cutpro/srt_captions.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('export normalizes Windows line endings and blank lines', () {
    final encoded = SrtCaptions.encode([
      (startMs: 0, endMs: 1200, text: 'First\r\n\r\nSecond\rThird'),
    ]);
    expect(SrtCaptions.decode(encoded).single.text, 'First\nSecond\nThird');
  });

  test('invalid export cues fail instead of writing corrupt subtitles', () {
    for (final cue in <SrtCue>[
      (startMs: -1, endMs: 500, text: 'Negative'),
      (startMs: 500, endMs: 500, text: 'Zero length'),
      (startMs: 700, endMs: 500, text: 'Reversed'),
      (startMs: 0, endMs: 500, text: ' \r\n '),
      (startMs: 0, endMs: 9007199254740992, text: 'Too long'),
    ]) {
      expect(() => SrtCaptions.encode([cue]), throwsFormatException);
    }
  });

  test('overflowing timestamps and invalid clock components are rejected', () {
    for (final time in ['999999999999999999:00:00,000', '00:60:00,000']) {
      expect(
        () => SrtCaptions.decode('$time --> 00:00:01,000\nBad'),
        throwsFormatException,
      );
    }
  });

  test('equal-start captions retain input order after export', () {
    final cues = List<SrtCue>.generate(
      40,
      (index) => (startMs: 1000, endMs: 2000, text: 'Cue $index'),
    );
    expect(SrtCaptions.decode(SrtCaptions.encode(cues)), cues);
  });
}
