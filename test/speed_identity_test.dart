import 'package:cutpro/speed_curve.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('empty curve behaves as normal playback', () {
    const curve = SpeedCurve([]);
    expect(curve.valid, isTrue);
    expect(curve.rateAt(.5), 1);
    expect(curve.mappedFraction(.75), .75);
    expect(curve.sourceFraction(.25), .25);
    expect(curve.sourceFraction(-1), 0);
    expect(curve.sourceFraction(2), 1);
  });
}
