import 'package:cutpro/motion_path.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('motion samples clamp to the first and last recorded poses', () {
    const path = MotionPath([
      MotionPoint(100, -.5, .5),
      MotionPoint(900, .5, -.5, scale: 2, rotationDeg: 90),
    ]);
    expect(path.valid, isTrue);
    expect(path.poseAt(0).x, -.5);
    expect(path.poseAt(1000).rotationDeg, 90);
    final middle = path.poseAt(500);
    expect(middle.x, 0);
    expect(middle.y, 0);
    expect(middle.scale, 1.5);
    expect(middle.rotationDeg, 45);
  });

  test('invalid position or repeated timestamp fails validation', () {
    expect(const MotionPath([MotionPoint(0, 3, 0)]).valid, isFalse);
    expect(const MotionPath([MotionPoint(0, 0, 0), MotionPoint(0, 1, 1)]).valid, isFalse);
  });
}
