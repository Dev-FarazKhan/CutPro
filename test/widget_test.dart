import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:cutpro/text_overlay_renderer.dart';
import 'package:cutpro/main.dart';
import 'package:cutpro/editor_models.dart';
import 'package:cutpro/gallery_export_service.dart';

void main() {
  const project = EditorProjectState(id: 'test', title: 'test',
      videoPath: '', rawVideoDurationMs: 1000);
  test('Neutral color matrix is identity', () {
    expect(GalleryExportService.colorMatrix(project),
      [1,0,0,0,0, 0,1,0,0,0, 0,0,1,0,0, 0,0,0,1,0]);
  });
  test('Zero saturation produces identical RGB rows', () {
    final matrix = GalleryExportService.colorMatrix(project.copyWith(
        adjustments: const ColorAdjustments(saturation: 0)));
    expect(matrix.sublist(0,5), matrix.sublist(5,10));
    expect(matrix.sublist(5,10), matrix.sublist(10,15));
    expect(matrix[0], closeTo(.2126, .00001));
    expect(matrix[1], closeTo(.7152, .00001));
    expect(matrix[2], closeTo(.0722, .00001));
  });
  test('Exposure shifts RGB but not alpha', () {
    final matrix = GalleryExportService.colorMatrix(project.copyWith(
        adjustments: const ColorAdjustments(exposure: .5)));
    for (final index in [4,9,14]) { expect(matrix[index], 40); }
    expect(matrix.sublist(15), [0,0,0,1,0]);
  });
  testWidgets('Text position and proportional canvas layout', (tester) async {
    const item = TextLayerItem(id: 'title', text: 'CutPro', startMs: 0, endMs: 1000, x: .5, y: 0);
    final small = TextOverlayLayout(item, const Size(360,640));
    final large = TextOverlayLayout(item, const Size(720,1280));
    expect(small.bounds.center, const Offset(270,320));
    expect(large.bounds.center, const Offset(540,640));
    expect(large.bounds.width, closeTo(small.bounds.width * 2, 2));
    small.dispose(); large.dispose();
  });
  test('CutPro application can be constructed', () {
    expect(const CutProApp(), isA<CutProApp>());
  });
}
