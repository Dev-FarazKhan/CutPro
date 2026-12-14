import 'package:flutter/material.dart';

import 'editor_models.dart';
import 'keyframe_curve.dart';
import 'theme.dart';

class KeyframeEasingEditor extends StatelessWidget {
  const KeyframeEasingEditor({
    super.key,
    required this.a,
    required this.b,
    required this.onChange,
  });
  final double a, b;
  final void Function(double a, double b) onChange;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      SizedBox(
        width: double.infinity,
        height: 72,
        child: CustomPaint(painter: _EasingPreview(a, b)),
      ),
      Row(
        children: [
          const Text('Entry'),
          Expanded(
            child: Slider(
              value: a,
              max: b,
              onChanged: b == 0 ? null : (value) => onChange(value, b),
            ),
          ),
        ],
      ),
      Row(
        children: [
          const Text('Exit'),
          Expanded(
            child: Slider(
              value: b,
              min: a,
              onChanged: a == 1 ? null : (value) => onChange(a, value),
            ),
          ),
        ],
      ),
    ],
  );
}

class _EasingPreview extends CustomPainter {
  const _EasingPreview(this.a, this.b);
  final double a, b;

  @override
  void paint(Canvas canvas, Size size) {
    const gap = 4.0;
    final box = Rect.fromLTWH(
      gap,
      gap,
      size.width - 2 * gap,
      size.height - 2 * gap,
    );
    final point = KeyframePoint(
      id: '',
      timeMs: 0,
      value: 1,
      curveName: 'Custom',
      easeA: a,
      easeB: b,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(box, const Radius.circular(7)),
      Paint()..color = CP.bg,
    );
    canvas.drawLine(
      box.bottomLeft,
      box.topRight,
      Paint()..color = CP.borderStrong,
    );
    final graph = Path()..moveTo(box.left, box.bottom);
    for (var i = 1; i <= 60; i++) {
      final t = i / 60;
      graph.lineTo(
        box.left + box.width * t,
        box.bottom - box.height * KeyframeCurve.eased(point, t),
      );
    }
    canvas.drawPath(
      graph,
      Paint()
        ..color = CP.primary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(_EasingPreview oldDelegate) =>
      oldDelegate.a != a || oldDelegate.b != b;
}
