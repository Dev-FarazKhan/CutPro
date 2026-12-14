import 'package:cutpro/editor_library.dart';
import 'package:cutpro/editor_models.dart';
import 'package:cutpro/export_workspace.dart';
import 'package:cutpro/media_import_screen.dart';
import 'package:cutpro/timeline_editor_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('library search returns the selected real preset', (
    tester,
  ) async {
    String? selected;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async => selected = await openEditorLibrary(
                context,
                title: 'Transitions',
                options: ['Soft slide', 'Circle reveal', 'Pixel dissolve'],
                selected: '',
              ),
              child: const Text('Browse'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Browse'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'pixel');
    await tester.pumpAndSettle();
    expect(find.text('Soft slide'), findsNothing);
    await tester.tap(find.text('Pixel dissolve'));
    await tester.pumpAndSettle();
    expect(selected, 'Pixel dissolve');
  });

  testWidgets('clip edit, undo and redo all reach the autosave callback', (
    tester,
  ) async {
    final states = <EditorProjectState>[];
    const project = EditorProjectState(
      id: 'editing',
      title: 'Fixture',
      videoPath: '',
      rawVideoDurationMs: 1000,
      clips: [
        VideoClipSegment(
          id: 'clip',
          label: 'Clip',
          sourceStartMs: 0,
          sourceEndMs: 1000,
        ),
      ],
    );
    await tester.pumpWidget(
      MaterialApp(
        home: TimelineEditorScreen(
          initialState: project,
          onAutoSave: states.add,
        ),
      ),
    );
    await tester.pump();
    await tester.tap(find.widgetWithText(OutlinedButton, 'Duplicate'));
    await tester.pump(const Duration(milliseconds: 1300));
    expect(states.last.clips.length, 2);
    await tester.tap(find.byTooltip('Undo'));
    await tester.pump(const Duration(milliseconds: 1300));
    expect(states.last.clips.length, 1);
    await tester.tap(find.byTooltip('Redo'));
    await tester.pump(const Duration(milliseconds: 1300));
    expect(states.last.clips.length, 2);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('media picker and export settings load at mobile dimensions', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MaterialApp(home: MediaImportScreen()));
    expect(find.text('Browse videos'), findsOneWidget);
    expect(tester.takeException(), isNull);

    const project = EditorProjectState(
      id: 'test',
      title: 'Project',
      videoPath: '',
      rawVideoDurationMs: 1000,
      resolution: '1080p',
      fps: 30,
    );
    await tester.pumpWidget(
      const MaterialApp(home: ExportSettingsScreen(project: project)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Render and save to Gallery'), findsOneWidget);
    expect(find.text('1080p'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('compact editor reserves about half the portrait workspace for video', (tester) async {
    tester.view.physicalSize = const Size(360, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    const state = EditorProjectState(id: 'test-blue', title: 'Demo',
      videoPath: '', rawVideoDurationMs: 0, resolution: '720p');
    await tester.pumpWidget(const MaterialApp(home: TimelineEditorScreen(initialState: state)));
    final canvas = tester.getSize(find.byKey(const ValueKey('editor-video-canvas')));
    expect(canvas.width, 360);
    expect(canvas.height, inInclusiveRange(310, 390));
    expect(find.byTooltip('Undo'), findsOneWidget);
    expect(find.byTooltip('Fullscreen edited preview'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('editable caption list seeks and saves millisecond interval', (tester) async {
    final saved = <EditorProjectState>[];
    const project = EditorProjectState(
      id: 'caption-ranges', title: 'Demo', videoPath: '', rawVideoDurationMs: 12000,
      clips: [VideoClipSegment(id: 'video', label: 'Clip', sourceStartMs: 0,
        sourceEndMs: 12000)],
      textLayers: [TextLayerItem(id: 'caption', text: 'Hello from CutPro',
        startMs: 5000, endMs: 7500, isCaption: true)],
    );
    await tester.pumpWidget(MaterialApp(home: TimelineEditorScreen(
      initialState: project, initialTool: TimelineTool.captions,
      onAutoSave: saved.add,
    )));
    await tester.tap(find.text('Caption list'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile, 'Hello from CutPro'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Timing'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Start in seconds'), '5.500');
    await tester.enterText(find.widgetWithText(TextField, 'End in seconds'), '8.000');
    await tester.tap(find.widgetWithText(FilledButton, 'Apply'));
    await tester.pump(const Duration(seconds: 2));
    expect(saved.last.textLayers.single.startMs, 5500);
    expect(saved.last.textLayers.single.endMs, 8000);
    await tester.tap(find.byTooltip('Undo'));
    await tester.pump(const Duration(seconds: 2));
    expect(saved.last.textLayers.single.startMs, 5000);
    expect(saved.last.textLayers.single.endMs, 7500);
    await tester.pumpWidget(const SizedBox());
  });

}
