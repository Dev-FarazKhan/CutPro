import 'package:cutpro/editor_models.dart';
import 'package:cutpro/render_look.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('neutral color settings do not require an additional render look', () {
    const look = RenderLook(ColorAdjustments(), 'None');
    expect(look.valid, isTrue);
    expect(look.requiresRender, isFalse);
    expect(look.filters(), isEmpty);
  });
  test('effect intensity generates the expected filter and rejects unsafe values', () {
    const look = RenderLook(ColorAdjustments(effectIntensity: .5), 'Gaussian blur');
    expect(look.valid, isTrue);
    expect(look.requiresRender, isTrue);
    expect(look.filters(), ['gblur=sigma=8.0']);
    expect(const RenderLook(ColorAdjustments(hue: 181), 'None').valid, isFalse);
  });
}
