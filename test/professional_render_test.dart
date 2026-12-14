import 'dart:io';

import 'support/ffmpeg_fixture.dart';
import 'dart:typed_data';

import 'package:cutpro/clip_render_filters.dart';
import 'package:cutpro/editor_models.dart';
import 'package:cutpro/render_look.dart';
import 'package:cutpro/video_timeline.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const clip = VideoClipSegment(
    id: 'a',
    label: 'Clip',
    sourceStartMs: 0,
    sourceEndMs: 1000,
  );
  final ffmpeg = Platform.environment['CUTPRO_TEST_FFMPEG'];
  final skip = ffmpeg == null ? 'Enable the desktop FFmpeg fixtures' : false;
  const size = 40;

  Future<Uint8List> frames(
    ClipRenderFilters plan,
    String source, {
    List<String> look = const [],
  }) async {
    final result = await runFfmpegFixture(ffmpeg!, [
      '-hide_banner',
      '-loglevel',
      'error',
      '-filter_complex_threads',
      '1',
      '-f',
      'lavfi',
      '-i',
      source,
      '-filter_complex',
      plan.graph(
        w: size,
        h: size,
        fps: 10,
        background: '000000',
        finishingFilters: look,
      ),
      '-map',
      '[v]',
      '-threads',
      '1',
      '-pix_fmt',
      'rgb24',
      '-f',
      'rawvideo',
      '-',
    ], stdoutEncoding: null);
    expect(result.exitCode, 0, reason: result.stderr.toString());
    return Uint8List.fromList(result.stdout as List<int>);
  }

  int channel(Uint8List frames, int frame, int x, int y, [int channel = 0]) =>
      frames[3 * (frame * size * size + y * size + x) + channel];

  test('renders crop and dip at the expected pixels and times', () async {
    final cropped = clip.copyWith(cropLeft: .3, cropRight: .3);
    final plan = ClipRenderFilters(
      VideoTimelineSpan(cropped, 'fixture', 0),
      incoming: (durationMs: 300, color: 'white'),
    );
    final result = await frames(plan, 'color=c=red:s=40x40:r=10:d=1');
    expect(channel(result, 0, 20, 20, 1), greaterThan(180));
    expect(channel(result, 5, 20, 20), greaterThan(200));
    expect(channel(result, 5, 2, 20), lessThan(20));
    expect(result.length, 10 * size * size * 3);
  }, skip: skip);

  test('reverses rendered frames and holds an actual decoded frame', () async {
    final reversed = ClipRenderFilters(
      VideoTimelineSpan(clip.copyWith(isReversed: true), 'fixture', 0),
    );
    final reversedPixels = await frames(
      reversed,
      'color=red:s=40x40:r=10:d=0.5[a];'
      'color=blue:s=40x40:r=10:d=0.5[b];[a][b]concat=n=2:v=1:a=0',
    );
    expect(channel(reversedPixels, 0, 20, 20, 2), greaterThan(200));
    expect(channel(reversedPixels, 8, 20, 20), greaterThan(200));

    final frozen = ClipRenderFilters(
      VideoTimelineSpan(clip.copyWith(isFrozen: true), 'fixture', 0),
    );
    final held = await frames(frozen, 'testsrc2=s=40x40:r=10:d=1');
    const frameSize = size * size * 3;
    expect(held.length, 20 * frameSize);
    expect(held.sublist(0, frameSize), held.sublist(19 * frameSize));
  }, skip: skip);

  test(
    'renders eased position and opacity keyframes in the actual filter graph',
    () async {
      final animated = clip.copyWith(
        keyframes: const [
          KeyframePoint(id: 'x0', timeMs: 0, value: 0, property: 'x'),
          KeyframePoint(id: 'x1', timeMs: 800, value: .8, property: 'x'),
          KeyframePoint(id: 'o1', timeMs: 800, value: .5, property: 'opacity'),
          KeyframePoint(
            id: 's1',
            timeMs: 800,
            value: 0,
            property: 'saturation',
          ),
        ],
      );
      final plan = ClipRenderFilters(VideoTimelineSpan(animated, 'fixture', 0));
      final result = await frames(plan, 'color=c=red:s=40x40:r=10:d=1');
      expect(channel(result, 0, 2, 20), greaterThan(200));
      expect(channel(result, 9, 2, 20), lessThan(20));
      expect(channel(result, 9, 36, 20), inInclusiveRange(20, 180));
      expect(
        (channel(result, 9, 36, 20) - channel(result, 9, 36, 20, 1)).abs(),
        lessThan(10),
      );
    },
    skip: skip,
  );

  test('applies a saved curve, color adjustment and validated LUT to actual frames', () async {
    final temp = await Directory.systemTemp.createTemp('cutpro_lut_');
    try {
      final table = ['LUT_3D_SIZE 2', for (var i = 0; i < 8; i++) '0 1 0'];
      expect(RenderLook.validCube(table), isTrue);
      expect(RenderLook.validCube(table.take(7)), isFalse);
      final lut = await File('${temp.path}/grade.cube')
          .writeAsString(table.join('\n'));
      final settings = ColorAdjustments(
        lutPath: lut.path,
        hue: 35,
        lightness: .1,
        redMid: .7,
      );
      final restored = ColorAdjustments.fromJson(settings.toJson());
      expect(restored.lutPath, lut.path);
      final look = RenderLook(restored, 'Sharpen');
      final plan = ClipRenderFilters(
        const VideoTimelineSpan(clip, 'fixture', 0),
      );
      final result = await frames(
        plan,
        'color=c=red:s=40x40:r=10:d=1',
        look: look.filters(stagedLut: lut.path),
      );
      expect(channel(result, 4, 20, 20), lessThan(30));
      expect(channel(result, 4, 20, 20, 1), greaterThan(180));
    } finally {
      await temp.delete(recursive: true);
    }
  }, skip: skip);

  test('retains source positions and easing after project serialization', () {
    final edited = clip.copyWith(
      isReversed: true,
      keyframes: const [
        KeyframePoint(
          id: 'k',
          property: 'rotation',
          value: 90,
          timeMs: 700,
          curveName: 'Ease Out',
        ),
      ],
    );
    final span = VideoTimelineSpan(
      VideoClipSegment.fromJson(edited.toJson()),
      'fixture',
      300,
    );
    expect(span.sourceAt(300), 999);
    expect(span.sourceAt(800), 499);
    expect(span.timelineAt(499), 800);
    expect(span.clip.keyframes.single.property, 'rotation');
    expect(span.clip.keyframes.single.curveName, 'Ease Out');
  });
}
