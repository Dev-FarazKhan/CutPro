import 'package:cutpro/transition_overlap.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('overlaps must fit both clips and contain at least two frames', () {
    expect(TransitionOverlap.durationMs('Cross dissolve', 2000, 600, 1200, 30), 300);
    expect(TransitionOverlap.durationMs('Cross dissolve', 50, 1000, 1000, 30), 0);
    expect(TransitionOverlap.durationMs('Unknown', 500, 1000, 1000, 30), 0);
    expect(TransitionOverlap.durationMs('Cross dissolve', 500, 1000, 1000, 0), 0);
  });

  test('unsupported joins fail instead of emitting invalid filter graphs', () {
    expect(() => TransitionOverlap.joinFilter('Unknown', 0, 500, 30), throwsArgumentError);
    expect(() => TransitionOverlap.joinFilter('Cross dissolve', 0, 0, 30), throwsArgumentError);
  });
}
