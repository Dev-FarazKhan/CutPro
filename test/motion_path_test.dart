import 'dart:io';

import 'support/ffmpeg_fixture.dart';

import 'package:cutpro/editor_models.dart';
import 'package:cutpro/motion_path.dart';
import 'package:cutpro/person_sequence.dart';
import 'package:cutpro/visual_layer.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const points = [MotionPoint(0, -.9, 0), MotionPoint(900, .9, 0)];

  test('renderable motion interpolates and survives project serialization', () {
    const clip = VideoClipSegment(
      id: 'a',
      label: 'A',
      sourceStartMs: 0,
      sourceEndMs: 1000,
      smartReframe: points,
    );
    const layer = OverlayLayerItem(
      id: 'o',
      label: 'Layer',
      emojiOrIcon: '*',
      startMs: 0,
      endMs: 1000,
      personMotion: points,
    );
    final stored = VideoClipSegment.fromJson(clip.toJson());
    final storedLayer = OverlayLayerItem.fromJson(layer.toJson());
    expect(MotionPath(stored.smartReframe).at(450).dx, closeTo(0, .001));
    expect(MotionPath(storedLayer.personMotion).at(900).dx, .9);
    expect(VisualLayer(storedLayer).valid, isTrue);
    final smooth = smoothPersonPath([
      for (var i = 0; i < PersonSequence.maximumFrames; i++)
        MotionPoint(
          PersonSequence.durationMs(i),
          i / PersonSequence.maximumFrames,
          0,
        ),
    ]);
    expect(MotionPath(smooth).valid, isTrue);
    expect(smooth.last.timeMs, greaterThan(29000));
    expect(PersonSequence.durationMs(PersonSequence.maximumFrames), 30000);
  });

  final ffmpeg = Platform.environment['CUTPRO_TEST_FFMPEG'];
  test('FFmpeg moves a subject crop and an overlay over time', () async {
    final scratch = await Directory.systemTemp.createTemp(
      'cutpro_motion_test_',
    );
    addTearDown(() => scratch.delete(recursive: true));
    Future<void> run(List<String> args) async {
      final result = await runFfmpegFixture(ffmpeg!, [
        '-hide_banner',
        '-v',
        'error',
        ...args,
      ]);
      expect(result.exitCode, 0, reason: '${result.stderr}');
    }

    final crop = File('${scratch.path}/crop.rgb');
    await run([
      '-f',
      'lavfi',
      '-i',
      'color=red:s=120x80:r=10:d=1,drawbox=x=60:y=0:w=60:h=80:c=blue:t=fill',
      '-vf',
      MotionPath(points).reframeFilter(.5, 0),
      '-pix_fmt',
      'rgb24',
      '-threads',
      '1',
      '-f',
      'rawvideo',
      crop.path,
    ]);
    final pixels = await crop.readAsBytes();
    const center = (40 * 40 + 20) * 3;
    const last = 9 * 40 * 80 * 3 + center;
    expect(pixels[center], greaterThan(205));
    expect(pixels[center + 2], lessThan(30));
    expect(pixels[last], lessThan(30));
    expect(pixels[last + 2], greaterThan(205));

    const moving = OverlayLayerItem(
      id: 'o',
      label: 'Layer',
      emojiOrIcon: '*',
      startMs: 0,
      endMs: 1000,
      x: 0,
      y: 0,
      personMotion: points,
    );
    final overlay = File('${scratch.path}/overlay.rgb');
    await run([
      '-f',
      'lavfi',
      '-i',
      'color=black:s=120x80:r=10:d=1',
      '-f',
      'lavfi',
      '-i',
      'color=white:s=40x40:r=10:d=1',
      '-filter_complex_threads',
      '1',
      '-filter_complex',
      VisualLayer(moving).filter(
        input: 1,
        previous: '0:v:0',
        width: 120,
        height: 80,
        timelineMs: 1000,
      ),
      '-map',
      '[video1]',
      '-pix_fmt',
      'rgb24',
      '-threads',
      '1',
      '-f',
      'rawvideo',
      overlay.path,
    ]);
    final rendered = await overlay.readAsBytes();
    int pixel(int frame, int x) =>
        rendered[(frame * 120 * 80 + 40 * 120 + x) * 3];
    expect(pixel(0, 8), greaterThan(216));
    expect(pixel(0, 112), lessThan(24));
    expect(pixel(9, 8), lessThan(24));
    expect(pixel(9, 112), greaterThan(216));
  }, skip: ffmpeg == null ? 'Enable the desktop FFmpeg fixtures' : false);
}
