import 'package:cutpro/editor_models.dart';
import 'package:cutpro/keyframe_curve.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('invalid automation property and range are rejected', () {
    expect(const KeyframeCurve([
      KeyframePoint(id: 'x', timeMs: 100, value: 1.5, property: 'volume'),
    ]).validFor(1000, KeyframeCurve.audioProperties), isFalse);
    expect(const KeyframeCurve([
      KeyframePoint(id: 'x', timeMs: 100, value: 1, property: 'unknown'),
    ]).validFor(1000, KeyframeCurve.audioProperties), isFalse);
    expect(const KeyframeCurve([
      KeyframePoint(id: 'x', timeMs: 1001, value: 1, property: 'volume'),
    ]).validFor(1000, KeyframeCurve.audioProperties), isFalse);
  });
}
