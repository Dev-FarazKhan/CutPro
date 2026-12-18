import 'package:cutpro/timeline_range_edit.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('unordered obstacles cannot be crossed by a moved range', () {
    const edit = TimelineRangeEdit(
      original: (start: 0, end: 1000),
      duration: 8000,
      blocked: [(start: 5000, end: 6000), (start: 2000, end: 4000)],
    );
    expect(edit.resolve(TimelineRangeHandle.body, 2500),
        (start: 1000, end: 2000));
    expect(edit.resolve(TimelineRangeHandle.body, 4500),
        (start: 4000, end: 5000));
  });

  test('overlapping obstacles form a single exclusion interval', () {
    const edit = TimelineRangeEdit(
      original: (start: 0, end: 1000),
      duration: 9000,
      blocked: [(start: 4000, end: 7000), (start: 2000, end: 5000)],
    );
    expect(edit.resolve(TimelineRangeHandle.body, 5000),
        (start: 7000, end: 8000));
  });
}
