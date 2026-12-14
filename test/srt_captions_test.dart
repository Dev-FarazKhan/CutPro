import 'package:cutpro/editor_models.dart';
import 'package:cutpro/srt_captions.dart';
import 'package:cutpro/text_overlay_renderer.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('SRT round trips Unicode, multiline text and millisecond timestamps', () {
    final cues = SrtCaptions.decode(
      '\uFEFF1\r\n00:00:01,050 --> 00:00:03,999\r\nپاکستان\r\nSecond line\r\n',
    );
    expect(cues.single, (
      startMs: 1050,
      endMs: 3999,
      text: 'پاکستان\nSecond line',
    ));
    expect(SrtCaptions.decode(SrtCaptions.encode(cues)), cues);
    expect(
      () => SrtCaptions.decode('1\n00:00:02,000 --> 00:00:01,000\nBad'),
      throwsFormatException,
    );
  });

  test('text fade uses the clipped caption window', () {
    const item = TextLayerItem(
      id: '1',
      text: 'Text',
      startMs: 1000,
      endMs: 1800,
      animationType: 'Fade',
    );
    expect(TextOverlayLayout.supported(item), isTrue);
    expect(TextOverlayLayout.fadeMs(item, 1400), 200);
    expect(TextOverlayLayout.opacityAt(item, 1100, 1400), .5);
    expect(TextOverlayLayout.opacityAt(item, 1200, 1400), 1);
    expect(TextOverlayLayout.opacityAt(item, 1300, 1400), .5);
    expect(TextOverlayLayout.opacityAt(item, 1400, 1400), 0);
  });
}
