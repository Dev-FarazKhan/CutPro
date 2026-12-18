import 'package:cutpro/canvas_item_gesture.dart';
import 'package:cutpro/editor_models.dart';
import 'package:cutpro/theme.dart';
import 'package:cutpro/timeline_editor_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('text range follows the drag and persists one edit on release', (tester) async {
    tester.view.physicalSize = const Size(600, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final saves = <EditorProjectState>[];
    const project = EditorProjectState(
      id: 'finger-test',
      title: 'Gesture project',
      videoPath: '',
      rawVideoDurationMs: 6000,
      snapToEdges: false,
      clips: [VideoClipSegment(id: 'v', label: 'Video', sourceStartMs: 0, sourceEndMs: 6000)],
      textLayers: [TextLayerItem(id: 'title', text: 'Road title', startMs: 500, endMs: 1700)],
    );
    await tester.pumpWidget(MaterialApp(theme: CP.theme,
      home: TimelineEditorScreen(initialState: project, onAutoSave: saves.add)));
    await tester.pump();
    await tester.tap(find.text('Road title').hitTestable().first);
    await tester.pumpAndSettle();
    final finger = await tester.startGesture(tester.getCenter(find.text('Road title').first));
    await finger.moveBy(const Offset(35, 0));
    await tester.pump();
    await finger.moveBy(const Offset(55, 0));
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.text('Road title'), findsNWidgets(2));
    expect(saves.every((value) => value.textLayers.single.startMs == 500), isTrue);
    await finger.up();
    await tester.pump(const Duration(milliseconds: 1400));
    expect(saves.last.textLayers.single.startMs, greaterThan(500));
    expect(saves.last.textLayers.single.endMs - saves.last.textLayers.single.startMs, 1200);
    final moved = saves.last.textLayers.single.startMs;
    await tester.tap(find.byTooltip('Undo'));
    await tester.pump(const Duration(milliseconds: 1400));
    expect(saves.last.textLayers.single.startMs, 500);
    await tester.tap(find.byTooltip('Redo'));
    await tester.pump(const Duration(milliseconds: 1400));
    expect(saves.last.textLayers.single.startMs, moved);
    expect(saves.last.textLayers.single.endMs, moved + 1200);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('canvas drags repaint the selected item before committing', (tester) async {
    final commits = <CanvasPose>[];
    const pose = (x: -.4, y: 0.0, scale: 1.0, rotation: 0.0);
    const canvas = Size(400, 300);
    const target = ValueKey('canvas item');
    await tester.pumpWidget(MaterialApp(home: Center(child: SizedBox(
      width: canvas.width, height: canvas.height,
      child: Stack(children: [
        CanvasItemGesture(
          pose: pose, canvas: canvas, editable: true, selected: true,
          onSelect: () {}, onCommit: commits.add,
          builder: (live, selected, wrap) => Positioned(
            left: canvas.width * (live.x + 1) / 2,
            top: canvas.height * (live.y + 1) / 2,
            child: wrap(const ColoredBox(color: Colors.white,
              child: SizedBox(key: target, width: 70, height: 60))),
          ),
        ),
      ]),
    ))));
    final original = tester.getCenter(find.byKey(target));
    final finger = await tester.startGesture(original);
    await finger.moveBy(const Offset(50, 0));
    await tester.pump();
    await finger.moveBy(const Offset(30, 0));
    await tester.pump();
    expect(tester.getCenter(find.byKey(target)).dx, greaterThan(original.dx));
    expect(commits, isEmpty);
    await finger.up();
    await tester.pump();
    expect(commits.single.x, greaterThan(pose.x));
  });
}
