import 'package:cutpro/timeline_range_edit.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a trim cannot shrink below the minimum length', () {
    const edit = TimelineRangeEdit(
      original: (start: 1000, end: 3000),
      duration: 5000,
      minimumLength: 500,
    );
    expect(edit.resolve(TimelineRangeHandle.start, 5000),
        (start: 2500, end: 3000));
    expect(edit.resolve(TimelineRangeHandle.end, -5000),
        (start: 1000, end: 1500));
  });

  test('snapping cannot cross a blocked neighboring clip', () {
    const edit = TimelineRangeEdit(
      original: (start: 1000, end: 2000),
      duration: 5000,
      blocked: [(start: 2500, end: 4000)],
      snapTargets: [2600],
      snapDistance: 300,
    );
    expect(edit.resolve(TimelineRangeHandle.end, 450),
        (start: 1000, end: 2450));
  });
}
