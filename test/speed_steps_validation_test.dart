import 'package:cutpro/editor_models.dart';
import 'package:cutpro/speed_steps.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const original = VideoClipSegment(
    id: 'clip',
    label: 'Clip',
    sourceStartMs: 123,
    sourceEndMs: 2126,
    speed: 1,
    transitionIn: 'Fade',
  );

  test('steps preserve non-divisible source coverage and first transition', () {
    final steps = SpeedSteps.create(original, accelerate: false, id: 'ramp');
    expect(steps.map((clip) => clip.speed), [2, 1.5, 1, .75, .5]);
    expect(steps.first.sourceStartMs, original.sourceStartMs);
    expect(steps.last.sourceEndMs, original.sourceEndMs);
    expect(steps.first.transitionIn, 'Fade');
    expect(steps.skip(1).every((clip) => clip.transitionIn == 'None'), isTrue);
    for (var i = 1; i < steps.length; i++) {
      expect(steps[i - 1].sourceEndMs, steps[i].sourceStartMs);
    }
  });

  test('invalid clip rates and identifiers cannot create a ramp', () {
    for (final rate in [double.nan, double.infinity, 0.0, -1.0]) {
      expect(
        SpeedSteps.create(original.copyWith(speed: rate), accelerate: true, id: 'ramp'),
        isEmpty,
      );
    }
    expect(SpeedSteps.create(original, accelerate: true, id: ' '), isEmpty);
    expect(
      SpeedSteps.create(original.copyWith(sourceStartMs: -1), accelerate: true, id: 'ramp'),
      isEmpty,
    );
  });

  test('out-of-range source speed uses the same bounded base as playback', () {
    final slow = SpeedSteps.create(original.copyWith(speed: .1), accelerate: true, id: 'slow');
    final fast = SpeedSteps.create(original.copyWith(speed: 8), accelerate: true, id: 'fast');
    expect(slow.map((clip) => clip.speed), [.25, .25, .25, .375, .5]);
    expect(fast.map((clip) => clip.speed), [2, 3, 4, 4, 4]);
  });
}
