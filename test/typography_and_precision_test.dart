import 'package:cutpro/editor_models.dart';
import 'package:cutpro/text_overlay_renderer.dart';
import 'package:cutpro/video_timeline.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Urdu defaults to RTL and the user can save an explicit paragraph direction', () {
    const caption = TextLayerItem(
      id: 'rtl',
      text: '2026 پاکستان',
      startMs: 0,
      endMs: 2000,
      lineHeight: 1.5,
      paragraphAlign: 'Start',
    );
    expect(TextOverlayLayout.directionFor(caption), TextDirection.rtl);
    final revised = TextLayerItem.fromJson(
      caption.copyWith(writingDirection: 'Left to right').toJson(),
    );
    expect(revised.paragraphAlign, 'Start');
    expect(revised.lineHeight, 1.5);
    expect(TextOverlayLayout.directionFor(revised), TextDirection.ltr);
  });

  test(
    'direct frame controls follow integer export frame numbers without drift',
    () {
      const project = EditorProjectState(
        id: 'test',
        title: 'Timeline',
        videoPath: 'fixture',
        rawVideoDurationMs: 2000,
        clips: [
          VideoClipSegment(
            id: 'test',
            label: 'Test',
            sourceStartMs: 0,
            sourceEndMs: 2000,
          ),
        ],
      );
      final timeline = VideoTimeline(project);
      var time = 0;
      for (var frame = 1; frame <= 30; frame++) {
        time = timeline.stepFrame(time, 1, 30);
        expect(time, (frame * 1000 / 30).round());
      }
      expect(timeline.stepFrame(0, -1, 30), 0);
      expect(timeline.stepFrame(2000, 1, 30), 2000);
    },
  );

  test(
    'caption entry, exit and repeat animation compute distinct alpha envelopes',
    () {
      const layer = TextLayerItem(
        id: 'caption',
        text: 'Caption',
        startMs: 0,
        endMs: 2000,
      );
      double alpha(String kind, int time) => TextOverlayLayout.opacityAt(
        layer.copyWith(animationType: kind),
        time,
        2000,
      );
      expect(alpha('Fade in', 100), lessThan(.5));
      expect(alpha('Fade out', 100), 1);
      expect(alpha('Fade out', 1850), lessThan(.5));
      expect(alpha('Soft pulse', 500), closeTo(.68, .001));
      expect(alpha('Soft pulse', 1000), 1);
    },
  );
}
