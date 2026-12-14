import 'dart:typed_data';

import 'package:flutter/material.dart';

import 'editor_models.dart';
import 'theme.dart';

class CropWorkspace extends StatefulWidget {
  const CropWorkspace({
    super.key, required this.clip, required this.frame,
  });

  final VideoClipSegment clip;
  final Future<Uint8List?> frame;

  @override
  State<CropWorkspace> createState() => _CropWorkspaceState();
}

class _CropWorkspaceState extends State<CropWorkspace> {
  static const _minimumExtent = .201;
  late Rect _region = Rect.fromLTRB(
    widget.clip.cropLeft.clamp(0, .799), widget.clip.cropTop.clamp(0, .799),
    1 - widget.clip.cropRight.clamp(0, .799), 1 - widget.clip.cropBottom.clamp(0, .799),
  );
  late final _source = _readFrame();

  Future<({Uint8List bytes, double ratio})?> _readFrame() async {
    final bytes = await widget.frame;
    if (bytes == null) return null;
    try {
      final image = await decodeImageFromList(bytes);
      final ratio = image.width / image.height;
      image.dispose();
      return (bytes: bytes, ratio: ratio);
    } catch (_) {
      return null;
    }
  }

  void _moveCorner(int index, Offset delta, Size size) {
    final left = index.isEven;
    final top = index < 2;
    final dx = delta.dx / size.width;
    final dy = delta.dy / size.height;
    setState(() => _region = Rect.fromLTRB(
      left ? (_region.left + dx).clamp(0, _region.right - _minimumExtent) : _region.left,
      top ? (_region.top + dy).clamp(0, _region.bottom - _minimumExtent) : _region.top,
      left ? _region.right : (_region.right + dx).clamp(_region.left + _minimumExtent, 1),
      top ? _region.bottom : (_region.bottom + dy).clamp(_region.top + _minimumExtent, 1),
    ));
  }

  void _save() {
    Navigator.pop(context, widget.clip.copyWith(
      cropLeft: _region.left, cropTop: _region.top,
      cropRight: 1 - _region.right, cropBottom: 1 - _region.bottom,
    ));
  }

  Widget _frame(Uint8List bytes, double ratio) => ConstrainedBox(
    constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .34),
    child: Center(
      child: AspectRatio(
        aspectRatio: ratio,
        child: LayoutBuilder(builder: (context, bounds) {
          final size = bounds.biggest;
          return Stack(
            clipBehavior: Clip.none,
            fit: StackFit.expand,
            children: [
              Image.memory(bytes, fit: BoxFit.fill),
              IgnorePointer(child: CustomPaint(painter: _CropGuide(_region))),
              for (var i = 0; i < 4; i++)
                Positioned(
                  left: (i.isEven ? _region.left : _region.right) * size.width - 18,
                  top: (i < 2 ? _region.top : _region.bottom) * size.height - 18,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onPanUpdate: (event) => _moveCorner(i, event.delta, size),
                    child: const SizedBox.square(
                      dimension: 36,
                      child: Center(child: DecoratedBox(
                        decoration: BoxDecoration(color: CP.primary, shape: BoxShape.circle),
                        child: SizedBox.square(dimension: 12),
                      )),
                    ),
                  ),
                ),
            ],
          );
        }),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('Crop', style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 14),
        FutureBuilder(
          future: _source,
          builder: (context, result) {
            final frame = result.data;
            if (frame != null) return _frame(frame.bytes, frame.ratio);
            if (result.connectionState != ConnectionState.done) {
              return const SizedBox(height: 100, child: Center(child: CircularProgressIndicator()));
            }
            return const Text('The source frame is unavailable. Use the range controls to crop.');
          },
        ),
        const SizedBox(height: 12),
        const Text('Horizontal range'),
        RangeSlider(
          values: RangeValues(_region.left, _region.right),
          onChanged: (range) {
            if (range.end - range.start >= _minimumExtent) {
              setState(() => _region = Rect.fromLTRB(range.start, _region.top, range.end, _region.bottom));
            }
          },
        ),
        const Text('Vertical range'),
        RangeSlider(
          values: RangeValues(_region.top, _region.bottom),
          onChanged: (range) {
            if (range.end - range.start >= _minimumExtent) {
              setState(() => _region = Rect.fromLTRB(_region.left, range.start, _region.right, range.end));
            }
          },
        ),
        Row(children: [
          TextButton(
            onPressed: () => setState(() => _region = const Rect.fromLTRB(0, 0, 1, 1)),
            child: const Text('Reset'),
          ),
          const Spacer(),
          BrandButton(onPressed: _save, child: const Text('Apply crop')),
        ]),
      ]),
    ),
  );
}

class _CropGuide extends CustomPainter {
  const _CropGuide(this.region);
  final Rect region;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTRB(region.left * size.width, region.top * size.height,
        region.right * size.width, region.bottom * size.height);
    canvas.drawPath(Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size)
      ..addRect(rect),
      Paint()..color = const Color(0x99000000));
    canvas.drawRect(rect, Paint()..color = CP.primary..style = PaintingStyle.stroke..strokeWidth = 2);
    final line = Paint()..color = const Color(0xAAFFFFFF);
    for (var i = 1; i < 3; i++) {
      final x = rect.left + i * rect.width / 3;
      final y = rect.top + i * rect.height / 3;
      canvas.drawLine(Offset(x, rect.top), Offset(x, rect.bottom), line);
      canvas.drawLine(Offset(rect.left, y), Offset(rect.right, y), line);
    }
  }

  @override
  bool shouldRepaint(covariant _CropGuide oldDelegate) => region != oldDelegate.region;
}
