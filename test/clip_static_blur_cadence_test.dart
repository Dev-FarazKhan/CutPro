import 'package:cutpro/clip_render_filters.dart';
import 'package:cutpro/editor_models.dart';
import 'package:cutpro/video_timeline.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const segment = VideoClipSegment(
    id: 'static-blur', label: 'Static blur',
    sourceStartMs: 0, sourceEndMs: 1000,
  );

  ClipRenderFilters filters(VideoClipSegment clip) =>
      ClipRenderFilters(VideoTimelineSpan(clip, 'source.mp4', 0));

  String graph({String? colorFilter, List<String> finishing = const []}) =>
      filters(segment).graph(
        w: 96, h: 64, fps: 120, background: '000000',
        colorFilter: colorFilter,
        finishingFilters: finishing,
      );

  test('single static Gaussian blur is calculated before FPS expansion', () {
    final result = graph(finishing: ['gblur=sigma=2']);
    expect(result.indexOf('gblur=sigma=2'), lessThan(result.indexOf('fps=120')));
    expect('gblur=sigma=2'.allMatches(result).length, 1);
  });

  test('color correction retains blur after FPS expansion', () {
    final result = graph(
      colorFilter: 'eq=contrast=1.1', finishing: ['gblur=sigma=2'],
    );
    expect(result.indexOf('gblur=sigma=2'), greaterThan(result.indexOf('fps=120')));
  });

  test('multiple finishing filters retain their specified order', () {
    final result = graph(finishing: ['gblur=sigma=2', 'unsharp=3:3:0.5']);
    final frame = result.indexOf('fps=120');
    final blur = result.indexOf('gblur=sigma=2');
    final sharpen = result.indexOf('unsharp=3:3:0.5');
    expect(blur, greaterThan(frame));
    expect(sharpen, greaterThan(blur));
  });

  test('non-Gaussian filters still run at target cadence', () {
    final result = graph(finishing: ['hue=s=0']);
    expect(result.indexOf('hue=s=0'), greaterThan(result.indexOf('fps=120')));
  });
}
