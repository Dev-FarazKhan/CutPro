import 'package:cutpro/clip_render_filters.dart';
import 'package:cutpro/editor_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('dip timing rejects zero fps and clamps to short clip length', () {
    const before = VideoClipSegment(id: 'a', label: 'A', sourceStartMs: 0, sourceEndMs: 400);
    const after = VideoClipSegment(id: 'b', label: 'B', sourceStartMs: 0, sourceEndMs: 1000,
      transitionIn: 'Dip to white', transitionDurationMs: 1000);
    expect(ClipRenderFilters.atCut(before, after, 0), isNull);
    expect(ClipRenderFilters.atCut(before, after, 30), (durationMs: 200, color: 'white'));
  });
}
