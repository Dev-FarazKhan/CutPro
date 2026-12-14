import 'dart:io';

import 'support/ffmpeg_fixture.dart';

import 'package:cutpro/editor_models.dart';
import 'package:cutpro/visual_layer.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const layer = OverlayLayerItem(
    id: 'b',
    label: 'Blend',
    emojiOrIcon: '*',
    startMs: 300,
    endMs: 700,
    x: 0,
    y: 0,
    opacity: .5,
    blendMode: 'Multiply',
  );
  test('blend mode survives save and invalid modes fail validation', () {
    final loaded = OverlayLayerItem.fromJson(layer.toJson());
    expect(loaded.blendMode, 'Multiply');
    expect(VisualLayer(loaded).requiresRender, isTrue);
    expect(VisualLayer(loaded.copyWith(blendMode: 'Unknown')).valid, isFalse);
    expect(OverlayLayerItem.fromJson({'id': 'legacy'}).blendMode, 'Normal');
  });

  final ffmpeg = Platform.environment['CUTPRO_TEST_FFMPEG'];
  test(
    'real FFmpeg blends only under the overlay mask and during its time range',
    () async {
      final scratch = await Directory.systemTemp.createTemp(
        'cutpro_blend_test_',
      );
      addTearDown(() => scratch.delete(recursive: true));
      for (final mode in [
        'Multiply',
        'Screen',
        'Overlay',
        'Darken',
        'Lighten',
        'Difference',
      ]) {
        final rendered = File('${scratch.path}/$mode.rgb');
        final filter = VisualLayer(layer.copyWith(blendMode: mode)).filter(
          input: 1,
          previous: '0:v:0',
          width: 64,
          height: 64,
          timelineMs: 1000,
          fps: 10,
        );
        final result = await runFfmpegFixture(ffmpeg!, [
          '-v',
          'error',
          '-f',
          'lavfi',
          '-i',
          'color=0x808080:s=64x64:r=10:d=1',
          '-f',
          'lavfi',
          '-i',
          'color=red:s=40x40:r=10:d=1',
          '-filter_complex_threads',
          '1',
          '-filter_complex',
          filter,
          '-map',
          '[video1]',
          '-pix_fmt',
          'rgb24',
          '-threads',
          '1',
          '-f',
          'rawvideo',
          rendered.path,
        ]);
        expect(result.exitCode, 0, reason: '${result.stderr}');
        final pixels = await rendered.readAsBytes();
        expect(pixels.length, 64 * 64 * 3 * 10);
        int channel(int frame, int x, int y, int color) =>
            pixels[((frame * 64 + y) * 64 + x) * 3 + color];
        for (var color = 0; color < 3; color++) {
          expect(channel(5, 2, 2, color), closeTo(128, 8), reason: mode);
          expect(channel(9, 32, 32, color), closeTo(128, 8), reason: mode);
        }
        if (mode == 'Multiply') {
          expect(channel(5, 32, 32, 0), closeTo(128, 12));
          expect(channel(5, 32, 32, 1), closeTo(64, 12));
        } else if (mode == 'Screen') {
          expect(channel(5, 32, 32, 0), closeTo(190, 12));
          expect(channel(5, 32, 32, 1), closeTo(128, 12));
        }
      }
    },
    skip: ffmpeg == null ? 'Enable the desktop FFmpeg fixtures' : false,
  );
}
