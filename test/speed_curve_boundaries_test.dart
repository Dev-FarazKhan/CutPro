import 'package:cutpro/speed_curve.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('constant curves map time at both supported speed limits', () {
    for (final rate in [.25, 4.0]) {
      final curve = SpeedCurve([SpeedPoint(0, rate), SpeedPoint(1, rate)]);
      expect(curve.valid, isTrue);
      expect(curve.mappedFraction(1), closeTo(1 / rate, 1e-9));
      expect(curve.sourceFraction(.4 / rate), closeTo(.4, 1e-6));
    }
  });

  test('non-finite and duplicate points are rejected', () {
    expect(const SpeedCurve([SpeedPoint(0, 1), SpeedPoint(1, double.nan)]).valid, isFalse);
    expect(const SpeedCurve([SpeedPoint(0, 1), SpeedPoint(0, 2), SpeedPoint(1, 1)]).valid, isFalse);
  });
}
