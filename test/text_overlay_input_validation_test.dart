import 'package:cutpro/editor_models.dart';
import 'package:cutpro/text_overlay_renderer.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('non-renderable text and invalid time windows are rejected', () {
    const item = TextLayerItem(id: 't', text: 'Hello', startMs: 100, endMs: 1000);
    expect(TextOverlayLayout.supported(item), isTrue);
    expect(TextOverlayLayout.supported(item.copyWith(text: '  ')), isFalse);
    expect(TextOverlayLayout.supported(item.copyWith(startMs: -1)), isFalse);
    expect(TextOverlayLayout.supported(item.copyWith(endMs: 100)), isFalse);
    expect(TextOverlayLayout.supported(item.copyWith(fontSize: 0)), isFalse);
  });
}
