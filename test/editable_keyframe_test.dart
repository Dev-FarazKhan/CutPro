import 'dart:io';

import 'support/ffmpeg_fixture.dart';

import 'package:cutpro/editor_models.dart';
import 'package:cutpro/keyframe_curve.dart';
import 'package:cutpro/visual_layer.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const key = KeyframePoint(
    id: 'custom',
    timeMs: 900,
    value: 1,
    property: 'opacity',
    curveName: 'Custom',
    easeA: .02,
    easeB: .15,
  );
  test(
    'custom layer easing survives reload and produces the configured curve',
    () {
      final restored = KeyframePoint.fromJson(key.toJson());
      expect(restored.easeB, .15);
      final curve = KeyframeCurve([restored]);
      expect(curve.validFor(1000, KeyframeCurve.overlayProperties), isTrue);
      expect(curve.at('opacity', 450, 0), closeTo(.18875, .01));
      expect(curve.at('opacity', 900, 0), 1);
    },
  );

  final ffmpeg = Platform.environment['CUTPRO_TEST_FFMPEG'];
  test('FFmpeg renders eased layer opacity and position', () async {
    final scratch = await Directory.systemTemp.createTemp('cutpro_keyframes_');
    addTearDown(() => scratch.delete(recursive: true));
    final file = '${scratch.path}/frames.rgb';
    const layer = OverlayLayerItem(
      id: 'i',
      label: 'Layer',
      startMs: 0,
      endMs: 1000,
      x: -.6,
      y: 0,
      opacity: 0,
      videoPath: 'fixture',
      keyframes: [
        key,
        KeyframePoint(
          id: 'position',
          timeMs: 900,
          value: .6,
          property: 'x',
          curveName: 'Linear',
        ),
      ],
    );
    final result = await runFfmpegFixture(ffmpeg!, [
      '-v',
      'error',
      '-f',
      'lavfi',
      '-i',
      'color=black:s=80x60:r=10:d=1',
      '-f',
      'lavfi',
      '-i',
      'color=white:s=28x28:r=10:d=1',
      '-filter_complex_threads',
      '1',
      '-filter_complex',
      VisualLayer(layer).filter(
        input: 1,
        previous: '0:v:0',
        width: 80,
        height: 60,
        timelineMs: 1000,
        fps: 10,
      ),
      '-map',
      '[video1]',
      '-pix_fmt',
      'rgb24',
      '-threads',
      '1',
      '-f',
      'rawvideo',
      file,
    ]);
    expect(result.exitCode, 0, reason: '${result.stderr}');
    final frames = await File(file).readAsBytes();
    int gray(int frame, int x) => frames[(frame * 80 * 60 + 30 * 80 + x) * 3];
    expect(gray(0, 16), lessThan(14));
    expect(gray(5, 43), inInclusiveRange(20, 125));
    expect(gray(9, 64), greaterThan(230));
  }, skip: ffmpeg == null ? 'Enable the desktop FFmpeg fixtures' : false);
}
