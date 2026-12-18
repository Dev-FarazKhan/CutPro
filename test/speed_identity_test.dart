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
    expect(curve.videoFilter(1000), 'settb=AVTB,setpts=PTS-STARTPTS');
    expect(curve.audioFilter(1000), 'aresample=48000,asetpts=PTS-STARTPTS');
  });

  test('invalid render curves and durations are rejected before FFmpeg', () {
    const empty = SpeedCurve([]);
    const invalid = SpeedCurve([SpeedPoint(0, 1), SpeedPoint(0, 2)]);
    expect(() => empty.videoFilter(0), throwsFormatException);
    expect(() => empty.audioFilter(-1000), throwsFormatException);
    expect(() => invalid.videoFilter(1000), throwsFormatException);
    expect(() => invalid.audioFilter(1000), throwsFormatException);
  });
}
