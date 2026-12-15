import 'package:cutpro/editor_models.dart';
import 'package:cutpro/visual_layer.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('an overlay must identify exactly one source type', () {
    const empty = OverlayLayerItem(id: 'o', label: 'Overlay', startMs: 0, endMs: 1000);
    expect(const VisualLayer(empty).valid, isFalse);
    expect(VisualLayer(empty.copyWith(imagePath: 'a.png')).valid, isTrue);
    expect(VisualLayer(empty.copyWith(imagePath: 'a.png', videoPath: 'b.mp4')).valid, isFalse);
  });
  test('chroma key is restricted to video layers', () {
    const image = OverlayLayerItem(id: 'o', label: 'Overlay', startMs: 0,
      endMs: 1000, imagePath: 'a.png', chromaSimilarity: .2);
    expect(const VisualLayer(image).valid, isFalse);
  });
}
