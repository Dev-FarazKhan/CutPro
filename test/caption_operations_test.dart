import 'package:cutpro/caption_template.dart';
import 'package:cutpro/editor_models.dart';
import 'package:cutpro/theme.dart';
import 'package:cutpro/timeline_editor_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const cues = [
  TextLayerItem(id: 'asr_123_0', text: 'First auto caption', startMs: 0, endMs: 900, isCaption: true),
  TextLayerItem(id: 'asr_123_1', text: 'Second auto caption', startMs: 1000, endMs: 1800, isCaption: true),
  TextLayerItem(id: 'manual', text: 'Manual subtitle', startMs: 2000, endMs: 3000, isCaption: true),
  TextLayerItem(id: 'title', text: 'Manual title', startMs: 0, endMs: 2000),
];

void main() {
  test('caption presets preserve text, timing, batch and highlight intervals', () {
    final source = cues.first.copyWith(highlightedWord: 1, captionBatch: '123');
    final styles = CaptionTemplate.values.map((template) => template.apply(source)).toList();
    for (final styled in styles) {
      final recovered = TextLayerItem.fromJson(styled.toJson());
      expect(recovered.text, source.text);
      expect(recovered.startMs, source.startMs);
      expect(recovered.endMs, source.endMs);
      expect(recovered.generatedCaptionBatch, '123');
      expect(recovered.highlightedWord, 1);
      expect(recovered.highlightColor, styled.highlightColor);
    }
    expect(styles.map((cue) => (cue.fontSize, cue.textColor, cue.backgroundColor,
        cue.strokeWidth, cue.animationType, cue.highlightColor)).toSet().length, 12);
    expect(cues.first.generatedCaptionBatch, '123');
    expect(cues.last.generatedCaptionBatch, isNull);
  });

  testWidgets('group caption deletion autosaves and can be undone and redone', (tester) async {
    tester.view.physicalSize = const Size(430, 820);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    const draft = EditorProjectState(
      id: 'caption-delete', title: 'Caption test', videoPath: '', rawVideoDurationMs: 4000,
      clips: [VideoClipSegment(id: 'clip', label: 'Video', sourceStartMs: 0, sourceEndMs: 4000)],
      textLayers: cues,
    );
    final persisted = <EditorProjectState>[];
    await tester.pumpWidget(MaterialApp(theme: CP.theme, home: TimelineEditorScreen(
      initialState: draft, initialTool: TimelineTool.captions, onAutoSave: persisted.add,
    )));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Caption list').hitTestable().first);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Delete this caption').first);
    await tester.pumpAndSettle();
    expect(find.widgetWithText(ListTile, 'First auto caption'), findsNothing);
    expect(find.widgetWithText(ListTile, 'Second auto caption'), findsOneWidget);
    await tester.tap(find.byTooltip('Caption options').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete generated group'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete captions'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(ListTile, 'Second auto caption'), findsNothing);
    expect(find.widgetWithText(ListTile, 'Manual subtitle'), findsOneWidget);
    await tester.tap(find.widgetWithText(ListTile, 'Manual subtitle'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 1400));
    expect(persisted.last.textLayers.map((cue) => cue.id), ['manual', 'title']);
    await tester.tap(find.byTooltip('Undo'));
    await tester.pump(const Duration(milliseconds: 1400));
    expect(persisted.last.textLayers.map((cue) => cue.id), ['asr_123_1', 'manual', 'title']);
    await tester.tap(find.byTooltip('Redo'));
    await tester.pump(const Duration(milliseconds: 1400));
    expect(EditorProjectState.fromJson(persisted.last.toJson()).textLayers.map((cue) => cue.id), ['manual', 'title']);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
