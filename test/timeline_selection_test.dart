import 'package:cutpro/editor_models.dart';
import 'package:cutpro/text_overlay_renderer.dart';
import 'package:cutpro/theme.dart';
import 'package:cutpro/timeline_editor_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('overlapping text has independent rows and empty canvas clears each selection', (tester) async {
    tester.view.physicalSize = const Size(600, 1050);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    const project = EditorProjectState(
      id: 'selection', title: 'Selection', videoPath: '', rawVideoDurationMs: 4000,
      clips: [VideoClipSegment(id: 'v', label: 'Video', sourceStartMs: 0, sourceEndMs: 4000)],
      textLayers: [
        TextLayerItem(id: 't1', text: 'Layer one', startMs: 0, endMs: 3500, y: 0),
        TextLayerItem(id: 't2', text: 'Layer two', startMs: 0, endMs: 3500, y: 0),
        TextLayerItem(id: 't3', text: 'Layer three', startMs: 0, endMs: 3500, y: 0),
        TextLayerItem(id: 'cc', text: 'Caption phrase', startMs: 0, endMs: 3500, isCaption: true),
      ],
    );
    await tester.pumpWidget(MaterialApp(theme: CP.theme,
      home: TimelineEditorScreen(initialState: project)));
    await tester.pumpAndSettle();
    final scroll = find.ancestor(of: find.text('Layer three'), matching: find.byType(Scrollable)).first;
    expect(scroll, findsOneWidget);
    for (final (id, label) in [('t1', 'Layer one'), ('t2', 'Layer two'), ('t3', 'Layer three'), ('cc', 'Caption phrase')]) {
      final item = find.text(label);
      await Scrollable.ensureVisible(tester.element(item), alignment: .5);
      await tester.pumpAndSettle();
      final clip = find.ancestor(of: item, matching: find.byType(InkWell)).first;
      final bounds = tester.getRect(clip);
      await tester.tapAt(Offset(bounds.center.dx.clamp(90, 580), bounds.center.dy));
      await tester.pumpAndSettle();
      final painters = tester.widgetList<CustomPaint>(find.byType(CustomPaint))
          .map((widget) => widget.painter).whereType<TextOverlayPainter>();
      expect(painters.singleWhere((item) => item.selected).item.id, id);
      final canvas = tester.getRect(find.byKey(const ValueKey('editor-video-canvas')));
      await tester.tapAt(canvas.topLeft + const Offset(8, 8));
      await tester.pumpAndSettle();
      expect(tester.widgetList<CustomPaint>(find.byType(CustomPaint))
          .map((widget) => widget.painter).whereType<TextOverlayPainter>().any((painter) => painter.selected), isFalse);
    }
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
