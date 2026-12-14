import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'theme.dart';

typedef CanvasPose = ({double x, double y, double scale, double rotation});

class CanvasItemGesture extends StatefulWidget {
  const CanvasItemGesture({
    super.key,
    required this.pose,
    required this.canvas,
    required this.editable,
    required this.selected,
    required this.onSelect,
    required this.onCommit,
    required this.builder,
    this.onDoubleTap,
    this.maximumScale = 4,
    this.fixedProperties = const {},
  });

  final CanvasPose pose;
  final Size canvas;
  final bool editable;
  final bool selected;
  final VoidCallback onSelect;
  final VoidCallback? onDoubleTap;
  final ValueChanged<CanvasPose> onCommit;
  final Widget Function(CanvasPose pose, bool selected, Widget Function(Widget) wrap) builder;
  final double maximumScale;
  final Set<String> fixedProperties;

  @override
  State<CanvasItemGesture> createState() => _CanvasItemGestureState();
}

class _CanvasItemGestureState extends State<CanvasItemGesture> {
  CanvasPose? _live;
  late CanvasPose _initial;
  Offset _travel = Offset.zero;

  Offset _cornerOrigin = Offset.zero;
  CanvasPose? _cornerInitial;

  void _begin(ScaleStartDetails details) {
    _initial = _live ?? widget.pose;
    _travel = Offset.zero;
  }

  void _move(ScaleUpdateDetails details) {
    _travel += details.focalPointDelta;
    double position(double initial, double pixels, double dimension) {
      final moved = (initial + 2 * pixels / math.max(1, dimension)).clamp(-1.0, 1.0);
      return moved.abs() * dimension / 2 < 5 ? 0 : moved;
    }

    final fixed = widget.fixedProperties;
    setState(() => _live = (
      x: fixed.contains('x') ? _initial.x : position(_initial.x, _travel.dx, widget.canvas.width),
      y: fixed.contains('y') ? _initial.y : position(_initial.y, _travel.dy, widget.canvas.height),
      scale: fixed.contains('scale') || details.pointerCount < 2
          ? _live?.scale ?? _initial.scale
          : (_initial.scale * details.scale).clamp(.1, widget.maximumScale),
      rotation: fixed.contains('rotation') || details.pointerCount < 2
          ? _live?.rotation ?? _initial.rotation
          : (_initial.rotation + details.rotation * 180 / math.pi + 540) % 360 - 180,
    ));
  }

  void _end(ScaleEndDetails details) {
    final result = _live;
    if (result == null || details.pointerCount != 0) return;
    setState(() => _live = null);
    if (result != widget.pose && widget.editable) widget.onCommit(result);
  }

  Widget _resizeHandle() => GestureDetector(

    behavior: HitTestBehavior.opaque,
    onPanStart: (details) {
      _cornerOrigin = details.globalPosition;
      _cornerInitial = _live ?? widget.pose;
    },
    onPanUpdate: (details) {
      final initial = _cornerInitial;
      if (initial == null) return;
      final delta = details.globalPosition - _cornerOrigin;
      final radius = (widget.canvas.shortestSide * .23 * initial.scale).clamp(24.0, 160.0);
      setState(() => _live = (
        x: initial.x, y: initial.y, rotation: initial.rotation,
        scale: (initial.scale * math.exp((delta.dx + delta.dy) / (2 * radius)))
            .clamp(.1, widget.maximumScale),
      ));
    },
    onPanEnd: (_) {
      _cornerInitial = null;
      _end(ScaleEndDetails());
    },
    onPanCancel: () {
      _cornerInitial = null;
      if (_live != null) setState(() => _live = null);
    },
    child: Semantics(
      label: 'Resize layer',
      child: const SizedBox(width: 28, height: 28, child: Align(
        alignment: Alignment.bottomRight,
        child: Icon(Icons.open_in_full, color: CP.primary, size: 15),
      )),
    ),
  );

  @override
  Widget build(BuildContext context) => widget.builder(
    _live ?? widget.pose,
    widget.selected || _live != null,
    (child) => GestureDetector(
      onTap: widget.onSelect,
      onDoubleTap: widget.onDoubleTap,
      onScaleStart: widget.editable ? _begin : null,
      onScaleUpdate: widget.editable ? _move : null,
      onScaleEnd: widget.editable ? _end : null,
      child: Stack(fit: StackFit.passthrough, children: [
        child,
        if (widget.selected && widget.editable && !widget.fixedProperties.contains('scale'))
          Positioned(bottom: 0, right: 0, child: _resizeHandle()),
      ]),
    ),
  );
}
