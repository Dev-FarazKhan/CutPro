import 'package:cutpro/editor_models.dart';
import 'package:cutpro/theme.dart';
import 'package:cutpro/timeline_editor_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('narrow editor keeps transport and separate lanes visible', (tester) async {
    tester.view.physicalSize = const Size(320, 670);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final states = <EditorProjectState>[];
    const project = EditorProjectState(
      id: 'lanes-test',
      title: 'Project',
      videoPath: '',
      rawVideoDurationMs: 4000,
      clips: [VideoClipSegment(id: 'clip', label: 'Video clip', sourceStartMs: 0, sourceEndMs: 4000)],
    );
    final semantics = tester.ensureSemantics();

    await tester.pumpWidget(MaterialApp(
      theme: CP.theme,
      home: TimelineEditorScreen(initialState: project, onAutoSave: states.add),
    ));
    await tester.pump();
    expect(find.byTooltip('Fullscreen edited preview').hitTestable(), findsOneWidget);
    expect(find.text('Overlay').hitTestable(), findsOneWidget);
    expect(find.text('Captions').hitTestable(), findsWidgets);
    expect(tester.takeException(), isNull);

    await tester.drag(find.bySemanticsLabel('Trim start').first, const Offset(64, 0));
    await tester.pump(const Duration(milliseconds: 1400));
    expect(states.last.clips.single.sourceStartMs, greaterThan(0));
    expect(states.last.clips.single.sourceEndMs, 4000);

    await tester.tap(find.byTooltip('Undo'));
    await tester.pump(const Duration(milliseconds: 1400));
    expect(states.last.clips.single.sourceStartMs, 0);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    semantics.dispose();
  });
}
