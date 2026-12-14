import 'dart:io';
import 'dart:typed_data';

import 'package:cutpro/audio_mix.dart';
import 'package:cutpro/clip_render_filters.dart';
import 'package:cutpro/editor_models.dart';
import 'package:cutpro/video_timeline.dart';
import 'package:cutpro/visual_layer.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/ffmpeg_fixture.dart';

void main() {
  final ffmpeg = Platform.environment['CUTPRO_TEST_FFMPEG'];
  final skip = ffmpeg == null ? 'Enable desktop FFmpeg render tests' : false;

  test('FFmpeg applies overlay size, rotation, and mask automation', () async {
    Future<Uint8List> render(OverlayLayerItem layer, String foreground) async {
      final result = await runFfmpegFixture(ffmpeg!, [
        '-v',
        'error',
        '-f',
        'lavfi',
        '-i',
        'color=black:s=96x96:r=10:d=1',
        '-f',
        'lavfi',
        '-i',
        foreground,
        '-filter_complex_threads',
        '1',
        '-filter_complex',
        VisualLayer(layer).filter(
          input: 1,
          previous: '0:v:0',
          width: 96,
          height: 96,
          timelineMs: 1000,
          fps: 10,
        ),
        '-map',
        '[video1]',
        '-threads',
        '1',
        '-pix_fmt',
        'rgb24',
        '-f',
        'rawvideo',
        '-',
      ], stdoutEncoding: null);
      expect(result.exitCode, 0, reason: result.stderr.toString());
      return result.stdout as Uint8List;
    }

    const narrow = OverlayLayerItem(
      id: 'layer',
      label: 'Layer',
      startMs: 0,
      endMs: 1000,
      x: 0,
      y: 0,
      videoPath: 'fixture',
      keyframes: [
        KeyframePoint(
          id: 'a',
          timeMs: 900,
          value: 1.55,
          property: 'scale',
          curveName: 'Linear',
        ),
        KeyframePoint(
          id: 'b',
          timeMs: 900,
          value: 90,
          property: 'rotation',
          curveName: 'Linear',
        ),
      ],
    );
    final restored = OverlayLayerItem.fromJson(narrow.toJson());
    expect(VisualLayer(restored).valid, isTrue);
    final rotated = await render(restored, 'color=white:s=40x10:r=10:d=1');
    int pixel(Uint8List frames, int i, int x, int y) =>
        frames[(i * 96 * 96 + y * 96 + x) * 3];
    expect(pixel(rotated, 0, 58, 48), greaterThan(230));
    expect(pixel(rotated, 0, 48, 58), lessThan(20));
    expect(pixel(rotated, 9, 58, 48), lessThan(20));
    expect(pixel(rotated, 9, 48, 58), greaterThan(225));

    final withMask = narrow.copyWith(
      maskShape: 'Circle',
      keyframes: const [
        KeyframePoint(id: 'a', timeMs: 0, value: .35, property: 'maskSize'),
        KeyframePoint(id: 'b', timeMs: 900, value: 1, property: 'maskSize'),
      ],
    );
    const solidForeground = 'color=white:s=40x40:r=10:d=1';
    final masked = await render(withMask, solidForeground);
    expect(pixel(masked, 0, 58, 48), lessThan(20));
    expect(pixel(masked, 9, 58, 48), greaterThan(220));

    final disabled = OverlayLayerItem.fromJson(
      withMask.copyWith(maskShape: 'None').toJson(),
    );
    expect(VisualLayer(disabled).valid, isTrue);
    expect(VisualLayer(disabled).requiresRender, isFalse);
    final unmasked = await render(disabled, solidForeground);
    expect(pixel(unmasked, 0, 58, 48), greaterThan(220));
    final restoredMask = await render(
      disabled.copyWith(maskShape: 'Circle'),
      solidForeground,
    );
    expect(restoredMask, masked);
  }, skip: skip);

  test('FFmpeg scales template clips around the canvas center over time', () async {
    const clip = VideoClipSegment(
      id: 'template', label: 'Template shot', sourceStartMs: 0, sourceEndMs: 1000,
      keyframes: [
        KeyframePoint(id: 'first', timeMs: 0, value: 1, property: 'scale'),
        KeyframePoint(id: 'last', timeMs: 900, value: 2, property: 'scale', curveName: 'Linear'),
      ],
    );
    const plan = ClipRenderFilters(VideoTimelineSpan(clip, '', 0));
    final graph = plan.graph(w: 64, h: 64, fps: 10, background: '000000');
    expect(graph, isNot(contains('geq=')));
    final result = await runFfmpegFixture(ffmpeg!, [
      '-v', 'error', '-f', 'lavfi', '-i',
      'color=black:s=64x64:r=10:d=1,drawbox=x=24:y=24:w=16:h=16:color=white:t=fill',
      '-filter_complex_threads', '1', '-filter_complex', graph,
      '-map', '[v]', '-threads', '1', '-pix_fmt', 'rgb24', '-f', 'rawvideo', '-',
    ], stdoutEncoding: null);
    expect(result.exitCode, 0, reason: result.stderr.toString());
    final frames = result.stdout as Uint8List;
    int red(int frame, int x, int y) => frames[(frame * 64 * 64 + y * 64 + x) * 3];
    expect(red(0, 43, 32), lessThan(25));
    expect(red(9, 43, 32), greaterThan(225));
    expect(red(0, 32, 32), greaterThan(225));
    expect(red(9, 32, 32), greaterThan(225));
  }, skip: skip);

  test('FFmpeg renders clip-local hue and vignette changes', () async {
    const clip = VideoClipSegment(
      id: 'video',
      label: 'Video',
      sourceStartMs: 0,
      sourceEndMs: 1000,
      keyframes: [
        KeyframePoint(
          id: 'hue',
          timeMs: 900,
          value: 90,
          property: 'hue',
          curveName: 'Linear',
        ),
        KeyframePoint(
          id: 'vignette',
          timeMs: 900,
          value: .75,
          property: 'vignette',
          curveName: 'Linear',
        ),
      ],
    );
    const plan = ClipRenderFilters(VideoTimelineSpan(clip, '', 0));
    final result = await runFfmpegFixture(ffmpeg!, [
      '-v',
      'error',
      '-f',
      'lavfi',
      '-i',
      'color=red:s=64x64:r=10:d=1',
      '-filter_complex_threads',
      '1',
      '-filter_complex',
      plan.graph(w: 64, h: 64, fps: 10, background: '000000'),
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
    final output = result.stdout as Uint8List;
    final initial = output[(64 * 32 + 32) * 3];
    final tailRed = output[(9 * 64 * 64 + 64 * 32 + 32) * 3];
    final tailGreen = output[(9 * 64 * 64 + 64 * 32 + 32) * 3 + 1];
    final cornerGreen = output[(9 * 64 * 64 + 64 * 3 + 3) * 3 + 1];
    expect(initial, greaterThan(200));
    expect(tailRed, lessThan(180));
    expect(tailGreen, greaterThan(cornerGreen + 30));
  }, skip: skip);

  test(
    'eased stereo and volume automation reaches the actual audio mix',
    () async {
      const track = AudioTrackItem(
        id: 'audio',
        title: 'Sound',
        filePath: 'fixture',
        startMs: 0,
        durationMs: 1000,
        volume: .2,
        fadeInMs: 0,
        fadeOutMs: 0,
        automation: [
          KeyframePoint(id: 'left', timeMs: 0, value: -1, property: 'pan'),
          KeyframePoint(
            id: 'right',
            timeMs: 900,
            value: 1,
            property: 'pan',
            curveName: 'Linear',
          ),
          KeyframePoint(
            id: 'gain',
            timeMs: 900,
            value: 1,
            property: 'volume',
            curveName: 'Ease In',
          ),
        ],
      );
      final encoded = AudioTrackItem.fromJson(track.toJson());
      final mix = AudioMixTrack(encoded);
      expect(mix.valid, isTrue);
      expect(mix.gainAt(450), closeTo(.4, .001));
      final result = await runFfmpegFixture(ffmpeg!, [
        '-v',
        'error',
        '-f',
        'lavfi',
        '-i',
        'anullsrc=r=48000:cl=stereo:d=1',
        '-f',
        'lavfi',
        '-i',
        'sine=f=620:r=48000:d=1',
        '-filter_complex',
        AudioMixTrack.filterGraph([mix], 1000).join(';'),
        '-map',
        '[mix]',
        '-ac',
        '2',
        '-c:a',
        'pcm_s16le',
        '-f',
        's16le',
        '-',
      ], stdoutEncoding: null);
      expect(result.exitCode, 0, reason: result.stderr.toString());
      final samples = ByteData.sublistView(result.stdout as Uint8List);
      int power(int start, int channel) {
        var sum = 0;
        for (var frame = start * 48; frame < (start + 50) * 48; frame++) {
          sum += samples.getInt16(frame * 4 + channel * 2, Endian.little).abs();
        }
        return sum;
      }

      expect(power(70, 0), greaterThan(power(70, 1) * 3));
      expect(power(890, 1), greaterThan(power(890, 0) * 10));
      expect(power(890, 1), greaterThan(power(70, 0) * 2));
    },
    skip: skip,
  );
}
