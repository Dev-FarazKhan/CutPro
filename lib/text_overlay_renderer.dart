import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'editor_models.dart';

/// Shared static text layout for the preview and exported PNG overlay.
class TextOverlayLayout {
  TextOverlayLayout(this.item, this.canvasSize) {
    final unit = canvasSize.shortestSide / 360.0;
    final scale = unit * item.scale;
    padding = 10 * scale;
    verticalPadding = 4 * scale;
    final strokeWidth = item.strokeWidth * scale;
    final style = TextStyle(fontFamily: item.fontFamily,
      fontSize: item.fontSize * scale, fontWeight: item.fontWeight,
      fontStyle: item.isItalic ? FontStyle.italic : FontStyle.normal,
      letterSpacing: item.letterSpacing * scale, color: item.textColor);
    fill = TextPainter(text: TextSpan(text: item.text, style: style),
      textDirection: TextDirection.ltr, textAlign: TextAlign.center)
      ..layout(maxWidth: math.max(1.0, canvasSize.width - 2 * padding));
    if (strokeWidth > 0) {
      outline = TextPainter(text: TextSpan(text: item.text,
        style: TextStyle(fontFamily: item.fontFamily, fontSize: item.fontSize * scale,
          fontWeight: item.fontWeight, fontStyle: item.isItalic ? FontStyle.italic : FontStyle.normal,
          letterSpacing: item.letterSpacing * scale, foreground: Paint()
            ..style = PaintingStyle.stroke..strokeWidth = strokeWidth..color = item.strokeColor)),
        textDirection: TextDirection.ltr, textAlign: TextAlign.center)
        ..layout(maxWidth: math.max(1.0, canvasSize.width - 2 * padding));
    }
    final size = Size(fill.width + 2 * padding, fill.height + 2 * verticalPadding);
    bounds = Rect.fromCenter(center: Offset(
      canvasSize.width * (item.x + 1) / 2,
      canvasSize.height * (item.y + 1) / 2), width: size.width, height: size.height);
  }
  final TextLayerItem item;
  final Size canvasSize;
  late final double padding, verticalPadding;
  late final TextPainter fill;
  TextPainter? outline;
  late final Rect bounds;

  void paintLocal(Canvas canvas, {bool selected = false}) {
    final r = RRect.fromRectAndRadius(Offset.zero & bounds.size, Radius.circular(padding * .8));
    canvas.drawRRect(r, Paint()..color = item.backgroundColor);
    final offset = Offset(padding, verticalPadding);
    outline?.paint(canvas, offset);
    fill.paint(canvas, offset);
    if (selected) {
      canvas.drawRRect(r, Paint()..color = Colors.cyanAccent
        ..style = PaintingStyle.stroke..strokeWidth = 1.5);
    }
  }

  void dispose() { fill.dispose(); outline?.dispose(); }

  static bool supported(TextLayerItem t) =>
      t.text.isNotEmpty && t.text.length <= 4000 &&
      [t.x,t.y,t.scale,t.fontSize,t.letterSpacing,t.strokeWidth,t.rotationDeg]
        .every((n) => n.isFinite) && t.x.abs() <= 1 && t.y.abs() <= 1 &&
      t.scale >= .1 && t.scale <= 5 && t.fontSize > 0 && t.fontSize <= 200 &&
      t.strokeWidth >= 0 && t.strokeWidth <= 20 && t.letterSpacing.abs() <= 20 &&
      // Pop Up was the old unused default; render it as static legacy text.
      const ['None','Pop Up'].contains(t.animationType);

  static Future<Uint8List> png(TextLayerItem item, int width, int height) async {
    final layout = TextOverlayLayout(item, Size(width.toDouble(), height.toDouble()));
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.translate(layout.bounds.center.dx, layout.bounds.center.dy);
    canvas.rotate(item.rotationDeg * math.pi / 180);
    canvas.translate(-layout.bounds.width / 2, -layout.bounds.height / 2);
    layout.paintLocal(canvas);
    final picture = recorder.endRecording();
    layout.dispose();
    final image = await picture.toImage(width,height);
    picture.dispose();
    try {
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      if (bytes == null) throw StateError('Text rasterization failed');
      return bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes);
    } finally { image.dispose(); }
  }
}

class TextOverlayPainter extends CustomPainter {
  const TextOverlayPainter(this.item, this.canvasSize, this.selected);
  final TextLayerItem item;
  final Size canvasSize;
  final bool selected;
  @override
  void paint(Canvas canvas, Size size) {
    final layout = TextOverlayLayout(item, canvasSize);
    try { layout.paintLocal(canvas, selected: selected); }
    finally { layout.dispose(); }
  }
  @override
  bool shouldRepaint(TextOverlayPainter oldDelegate) =>
      oldDelegate.item != item || oldDelegate.canvasSize != canvasSize ||
      oldDelegate.selected != selected;
}
