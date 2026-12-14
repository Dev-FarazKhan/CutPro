import 'package:cutpro/editor_models.dart';
import 'package:cutpro/visual_layer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const original = OverlayLayerItem(
    id: 'pip',
    label: 'Overlay',
    startMs: 500,
    endMs: 1500,
    videoPath: 'overlay.mp4',
    circleMask: true,
    x: .5,
    opacity: .4,
  );
  test('preview and render share proportional placement and mask settings', () {
    final restored = OverlayLayerItem.fromJson(original.toJson());
    final layer = VisualLayer(restored);
    expect(layer.valid, isTrue);
    expect(layer.bounds(const Size(720, 1280)).center, const Offset(540, 416));
    final graph = layer.filter(
      input: 1,
      previous: '0:v:0',
      width: 720,
      height: 1280,
      timelineMs: 1200,
    );
    expect(graph, contains('hypot('));
    expect(graph, contains('eof_action=pass:repeatlast=0'));
    expect(graph, contains('gte(t,0.500000)*lt(t,1.200000)'));
    expect(graph, contains('colorchannelmixer=aa=0.4'));
  });

  test(
    'legacy sticker layers still load and repeat during their active window',
    () {
      const legacy = OverlayLayerItem(
        id: 's',
        label: 'Sticker',
        startMs: 0,
        endMs: 500,
        emojiOrIcon: '✨',
      );
      final layer = VisualLayer(OverlayLayerItem.fromJson(legacy.toJson()));
      expect(layer.valid, isTrue);
      expect(
        layer.filter(
          input: 1,
          previous: '0:v:0',
          width: 720,
          height: 1280,
          timelineMs: 900,
        ),
        contains('eof_action=repeat:repeatlast=1'),
      );
    },
  );
}
