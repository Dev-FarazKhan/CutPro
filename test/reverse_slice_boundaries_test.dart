import 'package:cutpro/long_reverse.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('reverse slices cover the source exactly without gaps', () {
    for (final fps in [24, 25, 30, 50, 60]) {
      final slices = LongReverse.slices(100, 2170, fps);
      expect(slices.first.end, 2170);
      expect(slices.last.start, 100);
      for (var i = 1; i < slices.length; i++) {
        expect(slices[i - 1].start, slices[i].end);
      }
      expect(slices.fold<int>(0, (sum, s) => sum + s.end - s.start), 2070);
    }
  });
  test('invalid ranges or frame rates are rejected', () {
    expect(() => LongReverse.slices(0, 1000, 0), throwsArgumentError);
    expect(() => LongReverse.slices(100, 100, 30), throwsArgumentError);
    expect(() => LongReverse.slices(-1, 100, 30), throwsArgumentError);
  });
}
