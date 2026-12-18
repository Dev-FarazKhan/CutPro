import 'package:cutpro/timeline_range_edit.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('movement clamps both edges and preserves duration', () {
    const edit = TimelineRangeEdit(original: (start: 3000, end: 8000), duration: 20000);
    expect(edit.resolve(TimelineRangeHandle.body, 7000), (start: 10000, end: 15000));
    expect(edit.resolve(TimelineRangeHandle.body, 16000), (start: 15000, end: 20000));
    expect(edit.resolve(TimelineRangeHandle.body, -4000), (start: 0, end: 5000));
  });

  test('adjacent captions constrain the handles and leave later gaps reachable', () {
    const edit = TimelineRangeEdit(
      original: (start: 0, end: 2000), duration: 10000,
      blocked: [(start: 2500, end: 5000), (start: 5200, end: 6000)],
    );
    expect(edit.resolve(TimelineRangeHandle.end, 2500), (start: 0, end: 2500));
    expect(edit.resolve(TimelineRangeHandle.body, 3000), (start: 500, end: 2500));
    expect(edit.resolve(TimelineRangeHandle.body, 8000), (start: 8000, end: 10000));
  });

  test('snapping uses the closest eligible edge without stretching the item', () {
    const edit = TimelineRangeEdit(
      original: (start: 1000, end: 3000), duration: 10000,
      snapTargets: [4100, 5980], snapDistance: 150,
    );
    expect(edit.resolve(TimelineRangeHandle.body, 3000), (start: 3980, end: 5980));
    expect(edit.resolve(TimelineRangeHandle.end, 1030), (start: 1000, end: 4100));
  });

  test('known audio boundaries constrain trimming but allow relocation', () {
    const edit = TimelineRangeEdit(
      original: (start: 1000, end: 3000), duration: 10000,
      minimumStart: 1000, maximumEnd: 3000,
    );
    expect(edit.resolve(TimelineRangeHandle.start, -500), (start: 1000, end: 3000));
    expect(edit.resolve(TimelineRangeHandle.end, 500), (start: 1000, end: 3000));
    expect(edit.resolve(TimelineRangeHandle.start, 500), (start: 1500, end: 3000));
    expect(edit.resolve(TimelineRangeHandle.body, 500), (start: 1500, end: 3500));
  });

  test('ignores malformed obstacles and clips blocked ranges to the timeline', () {
    const edit = TimelineRangeEdit(
      original: (start: 1000, end: 2000), duration: 5000,
      blocked: [(start: -500, end: 400), (start: 7000, end: 8000),
        (start: 3800, end: 3000)],
    );
    expect(edit.resolve(TimelineRangeHandle.body, 10000), (start: 4000, end: 5000));
    expect(edit.resolve(TimelineRangeHandle.body, -10000), (start: 400, end: 1400));
    expect(edit.resolve(TimelineRangeHandle.end, 10000), (start: 1000, end: 5000));
  });

  test('trimming preserves positive length and rejects contradictory bounds', () {
    const edit = TimelineRangeEdit(
      original: (start: 1000, end: 2000), duration: 5000, minimumLength: 0,
    );
    expect(edit.resolve(TimelineRangeHandle.start, 5000), (start: 1999, end: 2000));
    expect(edit.resolve(TimelineRangeHandle.end, -5000), (start: 1000, end: 1001));
    const impossible = TimelineRangeEdit(
      original: (start: 1000, end: 2000), duration: 5000,
      minimumStart: 2500, maximumEnd: 500,
    );
    expect(impossible.resolve(TimelineRangeHandle.start, 10000), impossible.original);
    expect(impossible.resolve(TimelineRangeHandle.end, 10000), impossible.original);
  });
}
