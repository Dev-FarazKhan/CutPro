import 'package:cutpro/editor_models.dart';
import 'package:cutpro/export_frame_rate.dart';
import 'package:cutpro/export_workspace.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const project = EditorProjectState(
    id: 'cadence', title: 'Cadence', videoPath: '',
    rawVideoDurationMs: 1000,
  );

  test('interpolation setting survives project JSON round trip', () {
    final saved = project.copyWith(fps: 120, interpolateFrames: true).toJson();
    expect(saved['interpolateFrames'], isTrue);
    final reopened = EditorProjectState.fromJson(saved);
    expect(reopened.fps, 120);
    expect(reopened.interpolateFrames, isTrue);
    expect(reopened.copyWith(fps: 60, interpolateFrames: false)
        .interpolateFrames, isFalse);

    final older = Map<String, dynamic>.of(saved)..remove('interpolateFrames');
    expect(EditorProjectState.fromJson(older).interpolateFrames, isFalse);
  });

  test('high-cadence options exclude 4K but permit 1080p', () {
    expect(ExportFrameRate.options('1080p'), containsAll([90, 120]));
    expect(ExportFrameRate.options('2160p'), isNot(contains(120)));
    expect(ExportFrameRate.supportsInterpolation('1080p', 120), isTrue);
    expect(ExportFrameRate.supportsInterpolation('2160p', 120), isFalse);
  });

  testWidgets('4K disables 120 fps and offers a 1080p shortcut', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: ExportSettingsScreen(project: project),
    ));
    expect(find.text('Frame rate'), findsOneWidget);
    await tester.pumpWidget(MaterialApp(
      home: ExportSettingsScreen(project: project.copyWith(resolution: '2160p')),
    ));
    await tester.pumpAndSettle();
    expect(find.text('120 fps requires 1080p or lower'), findsOneWidget);
    await tester.tap(find.text('Use 1080p'));
    await tester.pumpAndSettle();
    expect(find.text('120 fps'), findsOneWidget);
    expect(find.text('Frame conversion'), findsOneWidget);
  });
}
