import 'package:cutpro/editor_models.dart';
import 'package:cutpro/text_overlay_renderer.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('overlay visibility is half-open and clipped to the output duration', () {
    const item = TextLayerItem(id: 't', text: 'Hello', startMs: 100, endMs: 2000, animationType: 'None');
    expect(TextOverlayLayout.opacityAt(item, 99, 1000), 0);
    expect(TextOverlayLayout.opacityAt(item, 100, 1000), 1);
    expect(TextOverlayLayout.opacityAt(item, 999, 1000), 1);
    expect(TextOverlayLayout.opacityAt(item, 1000, 1000), 0);
  });
}
