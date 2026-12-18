import 'package:cutpro/clip_render_filters.dart';
import 'package:cutpro/editor_models.dart';
import 'package:cutpro/video_timeline.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('crop validation retains a usable image area on each axis', () {
    const clip = VideoClipSegment(id: 'a', label: 'A', sourceStartMs: 0, sourceEndMs: 1000);
    ClipRenderFilters filters(VideoClipSegment c) =>
        ClipRenderFilters(VideoTimelineSpan(c, 'a.mp4', 0));
    expect(filters(clip).hasCrop, isFalse);
    final valid = filters(clip.copyWith(cropLeft: .2, cropRight: .3));
    expect(valid.hasCrop, isTrue);
    expect(valid.validCrop, isTrue);
    expect(filters(clip.copyWith(cropTop: .5, cropBottom: .4)).validCrop, isFalse);
    expect(filters(clip.copyWith(cropLeft: double.nan)).validCrop, isFalse);
  });
}
