import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'editor_models.dart';
import 'cutpro_fonts.dart';
import 'motion_path.dart';
import 'keyframe_curve.dart';
import 'theme.dart';

/// Shared static text layout for the preview and exported PNG overlay.
class TextOverlayLayout {
  TextOverlayLayout(this.item, this.canvasSize, {int? timelineMs}) {
    final unit = canvasSize.shortestSide / 360.0;
    final scale = unit * item.scale;
    padding = 10 * scale;
    verticalPadding = 4 * scale;
    final strokeWidth = item.strokeWidth * scale;
    final direction = directionFor(item);
    final alignment = switch (item.paragraphAlign) {
      'Start' => TextAlign.start,
      'End' => TextAlign.end,
      _ => TextAlign.center,
    };
    final style = TextStyle(
      fontFamily: item.fontFamily,
      fontSize: item.fontSize * scale,
      fontWeight: item.fontWeight,
      fontStyle: item.isItalic ? FontStyle.italic : FontStyle.normal,
      letterSpacing: item.letterSpacing * scale,
      height: item.lineHeight,
      color: item.textColor,
    );
    fill = TextPainter(
      text: TextSpan(text: item.text, style: style),
      textDirection: direction,
      textAlign: alignment,
    )..layout(maxWidth: math.max(1.0, canvasSize.width - 2 * padding));
    if (strokeWidth > 0) {
      outline = TextPainter(
        text: TextSpan(
          text: item.text,
          style: TextStyle(
            fontFamily: item.fontFamily,
            fontSize: item.fontSize * scale,
            fontWeight: item.fontWeight,
            fontStyle: item.isItalic ? FontStyle.italic : FontStyle.normal,
            letterSpacing: item.letterSpacing * scale,
            height: item.lineHeight,
            foreground: Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = strokeWidth
              ..color = item.strokeColor,
          ),
        ),
        textDirection: direction,
        textAlign: alignment,
      )..layout(maxWidth: math.max(1.0, canvasSize.width - 2 * padding));
    }
    final size = Size(
      fill.width + 2 * padding,
      fill.height + 2 * verticalPadding,
    );
    final motion = timelineMs == null
        ? Offset.zero
        : MotionPath(item.objectMotion).at(timelineMs - item.startMs);
    final animation = KeyframeCurve(item.keyframes);
    final local = (timelineMs ?? item.startMs) - item.startMs;
    final x = timelineMs == null ? item.x : animation.at('x', local, item.x);
    final y = timelineMs == null ? item.y : animation.at('y', local, item.y);
    bounds = Rect.fromCenter(
      center: Offset(
        canvasSize.width * ((x + motion.dx).clamp(-1.0, 1.0) + 1) / 2,
        canvasSize.height * ((y + motion.dy).clamp(-1.0, 1.0) + 1) / 2,
      ),
      width: size.width,
      height: size.height,
    );
  }
  final TextLayerItem item;
  final Size canvasSize;
  late final double padding, verticalPadding;
  late final TextPainter fill;
  TextPainter? outline;
  late final Rect bounds;

  void paintLocal(Canvas canvas, {bool selected = false}) {
    final r = RRect.fromRectAndRadius(
      Offset.zero & bounds.size,
      Radius.circular(padding * .8),
    );
    canvas.drawRRect(r, Paint()..color = item.backgroundColor);
    final offset = Offset(padding, verticalPadding);
    if (item.highlightedWord >= 0) {
      final words = RegExp(r'\S+').allMatches(item.text).toList();
      if (item.highlightedWord < words.length) {
        final word = words[item.highlightedWord];
        for (final box in fill.getBoxesForSelection(
          TextSelection(baseOffset: word.start, extentOffset: word.end),
        )) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(box.toRect().shift(offset).inflate(2),
                const Radius.circular(3)),
            Paint()..color = item.highlightColor,
          );
        }
      }
    }
    outline?.paint(canvas, offset);
    fill.paint(canvas, offset);
    if (selected) {
      canvas.drawRRect(
        r,
        Paint()
          ..color = CP.primary
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    }
  }

  void dispose() {
    fill.dispose();
    outline?.dispose();
  }

  static const alignments = ['Start', 'Center', 'End'];
  static const directions = ['Auto', 'Left to right', 'Right to left'];

  static TextDirection directionFor(TextLayerItem item) {
    if (item.writingDirection == 'Right to left') return TextDirection.rtl;
    if (item.writingDirection == 'Left to right') return TextDirection.ltr;
    for (final code in item.text.runes) {
      if ((code >= 0x05d0 && code <= 0x05ea) ||
          (code >= 0x0620 && code <= 0x064a) ||
          (code >= 0x066e && code <= 0x06d3)) {
        return TextDirection.rtl;
      }
      if ((code >= 65 && code <= 90) || (code >= 97 && code <= 122)) {
        return TextDirection.ltr;
      }
    }
    return TextDirection.ltr;
  }

  static bool supported(TextLayerItem t) =>
      t.text.trim().isNotEmpty &&
      t.text.length <= 4000 &&
      t.startMs >= 0 &&
      t.endMs > t.startMs &&
      MotionPath(t.objectMotion).valid &&
      KeyframeCurve(t.keyframes)
          .validFor(t.endMs - t.startMs, KeyframeCurve.textProperties) &&
      [
        t.x,
        t.y,
        t.scale,
        t.fontSize,
        t.letterSpacing,
        t.strokeWidth,
        t.rotationDeg,
      ].every((n) => n.isFinite) &&
      t.x.abs() <= 1 &&
      t.y.abs() <= 1 &&
      t.scale >= .1 &&
      t.scale <= 5 &&
      t.fontSize > 0 &&
      t.fontSize <= 200 &&
      t.strokeWidth >= 0 &&
      t.strokeWidth <= 20 &&
      t.letterSpacing.abs() <= 20 &&
      t.lineHeight >= .8 &&
      t.lineHeight <= 2 &&
      alignments.contains(t.paragraphAlign) &&
      directions.contains(t.writingDirection) &&
      // Pop Up was the old unused default; render it as static legacy text.
      (t.animationType == 'Pop Up' || animations.contains(t.animationType));

  static const animations = [
    'None',
    'Fade',
    'Fade in',
    'Fade out',
    'Soft pulse',
    'Slide Up',
    'Slide Down',
    'Slide Left',
    'Slide Right',
  ];

  static Offset slideDirection(String animation) => switch (animation) {
    'Slide Up' => const Offset(0, 1),
    'Slide Down' => const Offset(0, -1),
    'Slide Left' => const Offset(1, 0),
    'Slide Right' => const Offset(-1, 0),
    _ => Offset.zero,
  };

  static int fadeMs(TextLayerItem item, int timelineMs) => math
      .min(350, (math.min(item.endMs, timelineMs) - item.startMs) ~/ 2)
      .clamp(0, 350);

  static double opacityAt(TextLayerItem item, int timeMs, int timelineMs) {
    final end = math.min(item.endMs, timelineMs);
    if (timeMs < item.startMs || timeMs >= end) return 0;
    final fade = fadeMs(item, timelineMs);
    final opacity = KeyframeCurve(item.keyframes)
        .at('opacity', timeMs - item.startMs, 1);
    final elapsed = timeMs - item.startMs;
    final enter = fade == 0 ? 1.0 : (elapsed / fade).clamp(0.0, 1.0);
    final exit = fade == 0 ? 1.0 : ((end - timeMs) / fade).clamp(0.0, 1.0);
    return opacity *
        switch (item.animationType) {
          'Fade' => math.min(enter, exit),
          'Fade in' => enter,
          'Fade out' => exit,
          'Soft pulse' => .84 + .16 * math.cos(2 * math.pi * elapsed / 1000),
          _ => 1.0,
        };
  }

  static double slideFraction(TextLayerItem item, int timeMs, int timelineMs) {
    final duration = fadeMs(item, timelineMs);
    if (slideDirection(item.animationType) == Offset.zero || duration <= 0) {
      return 0;
    }
    final progress = ((timeMs - item.startMs) / duration).clamp(0.0, 1.0);
    return .16 * (1 - progress) * (1 - progress);
  }

  static Future<({Uint8List bytes, int left, int top, int width, int height})>
  pngTile(TextLayerItem item, int width, int height) async {
    await CutProFonts.load(item.fontFamily, item.customFontPath);
    final layout = TextOverlayLayout(
      item,
      Size(width.toDouble(), height.toDouble()),
    );
    final center = layout.bounds.center;
    final angle = item.rotationDeg * math.pi / 180;
    final x =
        (layout.bounds.width * math.cos(angle).abs() +
                layout.bounds.height * math.sin(angle).abs()) /
            2 +
        2;
    final y =
        (layout.bounds.width * math.sin(angle).abs() +
                layout.bounds.height * math.cos(angle).abs()) /
            2 +
        2;
    final left = (center.dx - x).floor();
    final top = (center.dy - y).floor();
    // Keep nontransparent pixels that can enter the canvas during the slide.
    final moving =
        item.objectMotion.isNotEmpty ||
        item.keyframes.isNotEmpty ||
        (item.animationType != 'Slide Up' &&
            slideDirection(item.animationType) != Offset.zero);
    final right = moving
        ? (center.dx + x).ceil()
        : math.min(width, (center.dx + x).ceil());
    final bottom = moving
        ? (center.dy + y).ceil()
        : math.min(height, (center.dy + y).ceil());
    final retainedLeft = moving ? left : math.max(0, math.min(left, right - 1));
    final retainedTop = moving
        ? top
        : math.max(
            item.animationType == 'Slide Up'
                ? -(math.min(width, height) * .16).ceil()
                : 0,
            math.min(top, bottom - 1),
          );
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.translate(center.dx - retainedLeft, center.dy - retainedTop);
    canvas.rotate(angle);
    canvas.translate(-layout.bounds.width / 2, -layout.bounds.height / 2);
    layout.paintLocal(canvas);
    layout.dispose();
    final picture = recorder.endRecording();
    try {
      final image = await picture.toImage(
        math.max(1, right - retainedLeft),
        math.max(1, bottom - retainedTop),
      );
      try {
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        if (bytes == null) throw StateError('Text rasterization failed');
        return (
          bytes: bytes.buffer.asUint8List(
            bytes.offsetInBytes,
            bytes.lengthInBytes,
          ),
          width: image.width,
          height: image.height,
          left: retainedLeft,
          top: retainedTop,
        );
      } finally {
        image.dispose();
      }
    } finally {
      picture.dispose();
    }
  }

  static Future<Uint8List> png(
    TextLayerItem item,
    int width,
    int height,
  ) async {
    await CutProFonts.load(item.fontFamily, item.customFontPath);
    final layout = TextOverlayLayout(
      item,
      Size(width.toDouble(), height.toDouble()),
    );
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.translate(layout.bounds.center.dx, layout.bounds.center.dy);
    canvas.rotate(item.rotationDeg * math.pi / 180);
    canvas.translate(-layout.bounds.width / 2, -layout.bounds.height / 2);
    layout.paintLocal(canvas);
    final picture = recorder.endRecording();
    layout.dispose();
    final image = await picture.toImage(width, height);
    picture.dispose();
    try {
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      if (bytes == null) throw StateError('Text rasterization failed');
      return bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes);
    } finally {
      image.dispose();
    }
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
    try {
      layout.paintLocal(canvas, selected: selected);
    } finally {
      layout.dispose();
    }
  }

  @override
  bool shouldRepaint(TextOverlayPainter oldDelegate) =>
      oldDelegate.item != item ||
      oldDelegate.canvasSize != canvasSize ||
      oldDelegate.selected != selected;
}
