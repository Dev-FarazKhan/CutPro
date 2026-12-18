import 'package:cutpro/render_job.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('progress never moves backward or accepts a non-finite fraction', () {
    final job = RenderJob();
    addTearDown(job.dispose);
    job.report('Encoding', .4);
    job.report('Muxing', .2);
    expect(job.value.fraction, .4);
    job.report('Invalid', double.nan);
    expect(job.value.stage, 'Muxing');
    job.report('Done', 1.2, cancellable: false);
    expect(job.value.fraction, 1);
    expect(job.value.cancellable, isFalse);
  });

  test('completion and cancellation state changes are never throttled', () {
    final job = RenderJob();
    addTearDown(job.dispose);
    job.report('Encoding', .999);
    job.report('Encoding', .999, cancellable: false);
    expect(job.value.cancellable, isFalse);
    job.report('Encoding', .999, cancellable: true);
    expect(job.value.cancellable, isTrue);
    job.report('Encoding', 1);
    expect(job.value.fraction, 1);
  });

  test('cancelled job rejects subsequent work', () async {
    final job = RenderJob();
    addTearDown(job.dispose);
    await job.cancel();
    expect(job.check, throwsA(isA<RenderCancelled>()));
    expect(job.value.cancellable, isFalse);
  });
}
