import 'package:cutpro/editor_models.dart';
import 'package:cutpro/keyframe_curve.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('unordered keyframes interpolate in chronological order', () {
    const curve = KeyframeCurve([
      KeyframePoint(id: 'b', timeMs: 1000, value: 1, property: 'x', curveName: 'Linear'),
      KeyframePoint(id: 'a', timeMs: 500, value: .5, property: 'x', curveName: 'Linear'),
    ]);
    expect(curve.at('x', 250, 0), .25);
    expect(curve.at('x', 750, 0), .75);
    expect(curve.at('x', 1500, 0), 1);
  });

  test('hold easing changes exactly at the destination keyframe', () {
    const curve = KeyframeCurve([
      KeyframePoint(id: 'a', timeMs: 500, value: 1, property: 'opacity', curveName: 'Hold'),
    ]);
    expect(curve.at('opacity', 499, 0), 0);
    expect(curve.at('opacity', 500, 0), 1);
  });
}
