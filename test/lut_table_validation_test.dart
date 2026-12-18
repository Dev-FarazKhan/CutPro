import 'package:cutpro/render_look.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('cube parser requires exactly the declared number of RGB samples', () {
    final rows = List.filled(8, '0 0.5 1');
    expect(RenderLook.validCube(['# Sample', 'TITLE "Test"', 'LUT_3D_SIZE 2', ...rows]), isTrue);
    expect(RenderLook.validCube(['LUT_3D_SIZE 2', ...rows.take(7)]), isFalse);
    expect(RenderLook.validCube(['LUT_3D_SIZE 2', ...rows, '0 0 0']), isFalse);
  });
  test('cube parser rejects non-finite values and unsupported dimensions', () {
    expect(RenderLook.validCube(['LUT_3D_SIZE 65']), isFalse);
    expect(RenderLook.validCube(['LUT_3D_SIZE 2', ...List.filled(8, 'NaN 0 1')]), isFalse);
  });
}
