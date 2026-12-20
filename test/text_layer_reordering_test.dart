import 'package:cutpro/editor_models.dart';
import 'package:cutpro/theme.dart';
import 'package:cutpro/timeline_editor_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('text layering can move to front and back and save', (tester) async {
    tester.view.physicalSize = const Size(720, 1150);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    const project = EditorProjectState(
      id: 'text-order', title: 'Text order',
      videoPath: '', rawVideoDurationMs: 4000,
      clips: [
        VideoClipSegment(
          id: 'clip', label: 'Clip', sourceStartMs: 0, sourceEndMs: 4000,
        ),
      ],
      textLayers: [
        TextLayerItem(id: 'bottom', text: 'Bottom title',
          startMs: 0, endMs: 3500),
        TextLayerItem(id: 'top', text: 'Top title',
          startMs: 0, endMs: 3500),
      ],
    );
    EditorProjectState? latest;
    await tester.pumpWidget(MaterialApp(
      theme: CP.theme,
      home: TimelineEditorScreen(
        initialState: project,
        initialTool: TimelineTool.text,
        onAutoSave: (state) => latest = state,
      ),
    ));
    await tester.pumpAndSettle();

    final firstText = find.text('Bottom title');
    await Scrollable.ensureVisible(tester.element(firstText), alignment: .5);
    await tester.pumpAndSettle();
    await tester.tap(find.ancestor(
      of: firstText, matching: find.byType(InkWell),
    ).first);
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Text layer order'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bring to front').last);
    await tester.pump(const Duration(milliseconds: 1500));
    expect(latest?.textLayers.map((layer) => layer.id),
      ['top', 'bottom']);

    await tester.tap(find.byTooltip('Text layer order'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Send to back').last);
    await tester.pump(const Duration(milliseconds: 1500));
    expect(latest?.textLayers.map((layer) => layer.id),
      ['bottom', 'top']);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
