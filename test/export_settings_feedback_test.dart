import 'package:cutpro/editor_models.dart';
import 'package:cutpro/export_workspace.dart';
import 'package:cutpro/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> openSettings(WidgetTester tester, int bitrate, int fps) async {
    final project = EditorProjectState(
      id: 'export-test',
      title: 'Demo clip',
      videoPath: '',
      rawVideoDurationMs: 10000,
      exportBitrateKbps: bitrate,
      fps: fps,
    );
    await tester.pumpWidget(MaterialApp(
      theme: CP.theme,
      home: ExportSettingsScreen(project: project),
    ));
    await tester.pumpAndSettle();
  }

  testWidgets('Automatic bitrate explains variable output size', (tester) async {
    await openSettings(tester, 0, 30);
    expect(find.textContaining('final file size depends'), findsOneWidget);
  });

  testWidgets('Manual bitrate estimate excludes audio and overhead', (tester) async {
    await openSettings(tester, 8000, 30);
    expect(find.textContaining('10.0 MB'), findsOneWidget);
    expect(find.textContaining('excludes audio'), findsOneWidget);
  });

  testWidgets('60 fps warns about render cost', (tester) async {
    await openSettings(tester, 0, 60);
    expect(find.textContaining('increase render time'), findsOneWidget);
  });
}
