import 'package:cutpro/render_job.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('storage reservation includes safety margin and caps large estimates', () {
    expect(RenderJob.reservation(0, 8000), RenderJob.minimumBytes);
    expect(RenderJob.reservation(10000, 8000), RenderJob.minimumBytes + 20000000);
    expect(RenderJob.reservation(3600000, 35000), RenderJob.minimumBytes + 1024 * 1024 * 1024);
  });

  test('huge inputs saturate before integer multiplication can overflow', () {
    expect(RenderJob.reservation(1 << 62, 100000),
        RenderJob.minimumBytes + 1024 * 1024 * 1024);
    expect(RenderJob.reservation(1, 1), RenderJob.minimumBytes + 2);
  });

  test('invalid negative inputs cannot reduce the minimum reservation', () {
    expect(RenderJob.reservation(-10000, 8000), RenderJob.minimumBytes);
    expect(RenderJob.reservation(10000, -8000), RenderJob.minimumBytes);
  });
}
