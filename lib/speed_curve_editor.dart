import 'package:flutter/material.dart';

import 'speed_curve.dart';
import 'theme.dart';

class SpeedCurveEditor extends StatefulWidget {
  const SpeedCurveEditor({
    super.key,
    required this.initial,
    required this.base,
    required this.sourceMs,
  });
  final List<SpeedPoint> initial;
  final double base;
  final int sourceMs;

  @override
  State<SpeedCurveEditor> createState() => _SpeedCurveEditorState();
}

class _SpeedCurveEditorState extends State<SpeedCurveEditor> {
  late List<SpeedPoint> _points = widget.initial.isEmpty
      ? [
          SpeedPoint(0, widget.base),
          SpeedPoint(.5, widget.base),
          SpeedPoint(1, widget.base),
        ]
      : [...widget.initial];
  int _selected = 0;

  void _preset(List<SpeedPoint> points) => setState(() {
    _points = points;
    _selected = 0;
  });

  void _insert() {
    if (_points.length >= SpeedCurve.maxEditablePoints) return;
    var index = 1;
    for (var i = 2; i < _points.length; i++) {
      if (_points[i].progress - _points[i - 1].progress >
          _points[index].progress - _points[index - 1].progress) {
        index = i;
      }
    }
    final middle = (_points[index].progress + _points[index - 1].progress) / 2;
    final rate = SpeedCurve(_points).rateAt(middle);
    setState(() {
      _points.insert(index, SpeedPoint(middle, rate));
      _selected = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final active = _points[_selected];
    final inside = _selected > 0 && _selected + 1 < _points.length;
    final seconds =
        SpeedCurve(_points).mappedFraction(1) * widget.sourceMs / 1000;
    return AlertDialog(
      title: const Text('Speed curve'),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 6,
                children: [
                  ActionChip(
                    label: const Text('Accelerate'),
                    onPressed: () => _preset(const [
                      SpeedPoint(0, .5),
                      SpeedPoint(.5, 1),
                      SpeedPoint(1, 2),
                    ]),
                  ),
                  ActionChip(
                    label: const Text('Decelerate'),
                    onPressed: () => _preset(const [
                      SpeedPoint(0, 2),
                      SpeedPoint(.5, 1),
                      SpeedPoint(1, .5),
                    ]),
                  ),
                  ActionChip(
                    label: const Text('Slow middle'),
                    onPressed: () => _preset(const [
                      SpeedPoint(0, 1),
                      SpeedPoint(.5, .5),
                      SpeedPoint(1, 1),
                    ]),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              GestureDetector(
                onTapUp: (tap) => setState(() {
                  final box = context.findRenderObject();
                  if (box is! RenderBox || box.size.width <= 0) return;
                  final width = box.size.width;
                  final target = (tap.localPosition.dx / width).clamp(0, 1);
                  _selected = _points.indexOf(
                    _points.reduce(
                      (a, b) =>
                          (a.progress - target).abs() <=
                              (b.progress - target).abs()
                          ? a
                          : b,
                    ),
                  );
                }),
                child: SizedBox(
                  height: 112,
                  width: double.infinity,
                  child: CustomPaint(
                    painter: _SpeedPainter(List.of(_points), _selected),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Duration ${seconds.toStringAsFixed(2)} s',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              Wrap(
                spacing: 6,
                children: [
                  for (final (index, point) in _points.indexed)
                    ChoiceChip(
                      label: Text('${(point.progress * 100).round()}%'),
                      selected: index == _selected,
                      onSelected: (_) => setState(() => _selected = index),
                    ),
                ],
              ),
              Text('Speed ${active.rate.toStringAsFixed(2)}×'),
              Slider(
                min: .25,
                max: 4,
                divisions: 75,
                value: active.rate,
                onChanged: (rate) => setState(
                  () => _points[_selected] = SpeedPoint(active.progress, rate),
                ),
              ),
              if (inside) ...[
                Text('Source position ${(active.progress * 100).round()}%'),
                Slider(
                  min: _points[_selected - 1].progress,
                  max: _points[_selected + 1].progress,
                  value: active.progress,
                  onChanged: (value) {
                    final left = _points[_selected - 1].progress;
                    final right = _points[_selected + 1].progress;
                    final inset = (right - left) * .01;
                    setState(
                      () => _points[_selected] = SpeedPoint(
                        value.clamp(left + inset, right - inset),
                        active.rate,
                      ),
                    );
                  },
                ),
              ],
              Wrap(
                spacing: 8,
                children: [
                  TextButton.icon(
                    icon: const Icon(Icons.add),
                    label: const Text('Add point'),
                    onPressed: _points.length < SpeedCurve.maxEditablePoints
                        ? _insert
                        : null,
                  ),
                  if (inside)
                    TextButton.icon(
                      icon: const Icon(Icons.remove),
                      label: const Text('Remove point'),
                      onPressed: () {
                        setState(() {
                          _points.removeAt(_selected);
                          _selected--;
                        });
                      },
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        if (widget.initial.isNotEmpty)
          TextButton(
            onPressed: () => Navigator.pop(context, const <SpeedPoint>[]),
            child: const Text('Clear curve'),
          ),
        FilledButton(
          onPressed: () =>
              Navigator.pop(context, List<SpeedPoint>.unmodifiable(_points)),
          child: const Text('Apply'),
        ),
      ],
    );
  }
}

class _SpeedPainter extends CustomPainter {
  const _SpeedPainter(this.points, this.selected);
  final List<SpeedPoint> points;
  final int selected;

  @override
  void paint(Canvas canvas, Size size) {
    const inset = 8.0;
    final area = Rect.fromLTRB(
      inset,
      inset,
      size.width - inset,
      size.height - inset,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(area.inflate(inset), const Radius.circular(12)),
      Paint()..color = CP.bg,
    );
    Offset position(double x, double rate) => Offset(
      area.left + area.width * x,
      area.bottom - area.height * (rate - .25) / 3.75,
    );
    final grid = Paint()
      ..color = CP.border
      ..strokeWidth = 1;
    for (final rate in [1.0, 2.0, 3.0]) {
      canvas.drawLine(position(0, rate), position(1, rate), grid);
    }
    final graph = Path()
      ..moveTo(
        position(0, points.first.rate).dx,
        position(0, points.first.rate).dy,
      );
    for (final point in points.skip(1)) {
      final p = position(point.progress, point.rate);
      graph.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(
      graph,
      Paint()
        ..color = CP.secondary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    for (final (index, point) in points.indexed) {
      canvas.drawCircle(
        position(point.progress, point.rate),
        index == selected ? 6 : 4,
        Paint()..color = index == selected ? CP.primary : CP.secondary,
      );
    }
  }

  @override
  bool shouldRepaint(_SpeedPainter oldDelegate) =>
      oldDelegate.points != points || oldDelegate.selected != selected;
}
