import 'package:cutpro/silence_ranges.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('silence timestamps accept decimal and exponent notation', () {
    expect(
      SilenceRanges.parse(
        'silence_start: .25\nsilence_end: 8E-1 | silence_duration: .55\n'
        'silence_start: 1.5\nsilence_end: 1e308',
        2000,
        4000,
      ),
      [(start: 2250, end: 2800), (start: 3500, end: 4000)],
    );
  });

  test('malformed timestamp tokens are not partially accepted', () {
    expect(
      SilenceRanges.parse('silence_start: 0.5garbage\nsilence_end: 1', 0, 2000),
      isEmpty,
    );
  });

  test('overlapping removals retain only playable source intervals', () {
    expect(
      SilenceRanges.retain((start: 1000, end: 5000), [
        (start: 3500, end: 6000),
        (start: 2000, end: 3000),
        (start: 2500, end: 4000),
        (start: 1800, end: 1200),
      ]),
      [(start: 1000, end: 2000)],
    );
  });

  test('invalid source interval cannot throw during clamping', () {
    expect(
      SilenceRanges.retain((start: 500, end: 100), [(start: 0, end: 200)]),
      isEmpty,
    );
  });
}
