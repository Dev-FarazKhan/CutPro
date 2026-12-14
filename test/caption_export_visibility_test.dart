import 'dart:io';
import 'dart:typed_data';

import 'package:cutpro/caption_template.dart';
import 'package:cutpro/editor_models.dart';
import 'package:cutpro/text_overlay_renderer.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/ffmpeg_fixture.dart';

void main() {
  final ffmpeg = Platform.environment['CUTPRO_TEST_FFMPEG'];
  testWidgets('caption templates rasterize and FFmpeg respects the edited visibility window',
      (tester) async {
    await tester.runAsync(() async {
      final scratch = await Directory.systemTemp.createTemp('cutpro-caption-visibility-');
      try {
        const width = 240;
        const height = 160;
        const cue = TextLayerItem(id: 'cue', text: 'Test words', startMs: 300, endMs: 700,
          isCaption: true, highlightedWord: 1, y: 0);
        final frames = <Uint8List>[];
        for (final preset in [CaptionTemplate.clean, CaptionTemplate.yellow, CaptionTemplate.podcast]) {
          final tile = await TextOverlayLayout.pngTile(preset.apply(cue), width, height);
          final png = await File('${scratch.path}/${preset.name}.png').writeAsBytes(tile.bytes);
          final result = await runFfmpegFixture(ffmpeg!, [
            '-v', 'error', '-f', 'lavfi', '-i', 'color=black:s=${width}x$height:r=10:d=1',
            '-i', png.path, '-filter_complex_threads', '1',
            '-filter_complex', "[0:v][1:v]overlay=x=${tile.left}:y=${tile.top}:eof_action=repeat:repeatlast=1:enable='gte(t,0.3)*lt(t,0.7)'",
            '-threads', '1', '-pix_fmt', 'rgb24', '-f', 'rawvideo', '-',
          ], stdoutEncoding: null, mediaLimit: const Duration(seconds: 1));
          expect(result.exitCode, 0, reason: result.stderr.toString());
          final pixels = result.stdout as Uint8List;
          const length = width * height * 3;
          expect(pixels.length, 10 * length);
          for (final time in [0, 2, 7, 9]) {
            expect(pixels.sublist(time * length, (time + 1) * length).every((v) => v == 0), isTrue);
          }
          final visible = pixels.sublist(3 * length, 4 * length);
          expect(visible.any((value) => value > 100), isTrue);
          expect(pixels.sublist(6 * length, 7 * length), visible);
          frames.add(visible);
        }
        expect(frames[0], isNot(frames[1]));
        expect(frames[0], isNot(frames[2]));
        expect(frames[1], isNot(frames[2]));
      } finally {
        await scratch.delete(recursive: true);
      }
    });
  }, skip: ffmpeg == null);
}
