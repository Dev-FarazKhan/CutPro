import 'package:cutpro/auto_caption_review_screen.dart';
import 'package:cutpro/editor_models.dart';
import 'package:cutpro/offline_caption_data.dart';
import 'package:cutpro/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('blank initial cue cannot be applied until text is entered', (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: CP.theme,
      home: const AutoCaptionReviewScreen(
        data: OfflineCaptionData([], 0),
        layers: [TextLayerItem(id: 'blank', text: ' ', startMs: 0, endMs: 500,
          isCaption: true)],
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Apply captions (0)'), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('blank')), 'Hello');
    await tester.pumpAndSettle();
    expect(find.text('Apply captions (1)'), findsOneWidget);
  });

  testWidgets('caption review preserves Urdu direction and timing on apply', (tester) async {
    tester.view.physicalSize = const Size(360, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    AutoCaptionReviewResult? applied;
    const layers = [
      TextLayerItem(id: 'a', text: 'السلام علیکم', startMs: 120, endMs: 1820,
        isCaption: true, writingDirection: 'Right to left', animationType: 'Slide Up'),
      TextLayerItem(id: 'b', text: 'Remove this', startMs: 1820, endMs: 2490,
        isCaption: true),
    ];
    await tester.pumpWidget(MaterialApp(
      theme: CP.theme,
      home: Builder(builder: (context) => Scaffold(body: TextButton(
        child: const Text('Open review'),
        onPressed: () async => applied = await Navigator.of(context)
            .push<AutoCaptionReviewResult>(MaterialPageRoute(
              builder: (_) => const AutoCaptionReviewScreen(
                data: OfflineCaptionData([], 1), layers: layers,
              ),
            )),
      ))),
    ));
    await tester.tap(find.text('Open review'));
    await tester.pumpAndSettle();
    final first = find.byKey(const ValueKey('a'));
    expect(tester.widget<TextField>(find.descendant(of: first, matching: find.byType(TextField))).textDirection,
        TextDirection.rtl);
    await tester.enterText(first, 'پاکستان، خوش آمدید!');
    await tester.tap(find.byKey(const ValueKey('caption-timing-a')));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, 'Start (seconds)'), '0.385');
    await tester.enterText(find.widgetWithText(TextFormField, 'End (seconds)'), '0.280');
    await tester.tap(find.text('Apply timing'));
    await tester.pumpAndSettle();
    expect(find.text('End must be after start.'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextFormField, 'End (seconds)'), '1.915');
    await tester.tap(find.text('Apply timing'));
    await tester.pumpAndSettle();
    expect(find.text('0:00.385 – 0:01.915'), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('b')), ' ');
    await tester.pumpAndSettle();
    expect(find.text('Apply captions (1)'), findsOneWidget);
    await tester.ensureVisible(find.text('Aqua'));
    await tester.tap(find.text('Aqua'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apply captions (1)'));
    await tester.pumpAndSettle();
    final result = applied!;
    expect(result.replacedIds, isEmpty);
    expect(result.layers, hasLength(1));
    final restored = TextLayerItem.fromJson(result.layers.single.toJson());
    expect(restored.text, 'پاکستان، خوش آمدید!');
    expect(restored.startMs, 385);
    expect(restored.endMs, 1915);
    expect(restored.animationType, 'Slide Up');
    expect(restored.writingDirection, 'Right to left');
    expect(restored.textColor, CP.primary);
    expect(CP.primary, const Color(0xFF00C9DE));
    expect(CP.secondary, const Color(0xFFABABAB));
  });

  for (final replace in [false, true]) {
    testWidgets('repeat generation lets the editor ${replace ? 'replace overlaps' : 'keep both sets'}',
        (tester) async {
      AutoCaptionReviewResult? applied;
      const previous = [
        TextLayerItem(id: 'asr_1_0', text: 'Old cue', startMs: 400, endMs: 650,
          isCaption: true),
        TextLayerItem(id: 'asr_1_1', text: 'Adjacent cue', startMs: 0, endMs: 400,
          isCaption: true),
        TextLayerItem(id: 'asr_1_2', text: 'Later cue', startMs: 800, endMs: 950,
          isCaption: true),
        TextLayerItem(id: 'manual', text: 'Handwritten cue', startMs: 540, endMs: 650,
          isCaption: true),
        TextLayerItem(id: 'srt_1_0', text: 'Imported cue', startMs: 480, endMs: 650,
          isCaption: true),
      ];
      await tester.pumpWidget(MaterialApp(
        theme: CP.theme,
        home: Builder(builder: (context) => Scaffold(body: TextButton(
          child: const Text('Open review'),
          onPressed: () async => applied = await Navigator.of(context)
              .push<AutoCaptionReviewResult>(MaterialPageRoute(
                builder: (_) => const AutoCaptionReviewScreen(
                  data: OfflineCaptionData([], 0),
                  layers: [TextLayerItem(id: 'asr_2_0', text: 'New cue',
                    startMs: 400, endMs: 800, isCaption: true)],
                  existingLayers: previous,
                ),
              )),
        ))),
      ));
      await tester.tap(find.text('Open review'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const ValueKey('asr_2_0')), 'Edited cue');
      await tester.tap(find.text('Apply captions (1)'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Back to review'));
      await tester.pumpAndSettle();
      expect(applied, isNull);
      expect(find.text('Edited cue'), findsWidgets);
      await tester.tap(find.text('Apply captions (1)'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(replace ? 'Replace overlaps' : 'Keep both'));
      await tester.pumpAndSettle();
      final result = applied!;
      expect(result.layers.single.text, 'Edited cue');
      expect(result.replacedIds, replace ? {'asr_1_0'} : <String>{});
    });
  }
}
