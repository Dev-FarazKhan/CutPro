import 'dart:convert';
import 'dart:io';

import 'support/ffmpeg_fixture.dart';
import 'dart:typed_data';

import 'package:cutpro/editor_models.dart';
import 'package:cutpro/offline_caption_data.dart';
import 'package:cutpro/render_look.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('keeps valid animated word timings past the old 64-cue limit', () {
    final data = [
      for (var i = 0; i < 120; i++)
        {
          'text': 'word$i',
          'startMs': i * 120,
          'endMs': i * 120 + 110,
          'words': [
            {'text': 'word$i', 'startMs': i * 120, 'endMs': i * 120 + 110},
          ],
        },
    ];
    final parsed = OfflineCaptionData.decode(
      Uint8List.fromList(utf8.encode(jsonEncode(data))),
      timelineStart: 0,
      durationMs: 16000,
      words: true,
    );
    expect(parsed.cues.length, 120);
    expect(parsed.phraseFallbacks, 0);
    expect(parsed.cues.every((cue) => cue.animated), isTrue);
  });

  final ffmpeg = Platform.environment['CUTPRO_TEST_FFMPEG'];
  test(
    'new effects encode visibly different output with real FFmpeg',
    () async {
      final scratch = await Directory.systemTemp.createTemp('cutpro_effects_');
      addTearDown(() => scratch.delete(recursive: true));
      Future<Uint8List> render(String effect) async {
        final look = RenderLook(
          const ColorAdjustments(effectIntensity: .85),
          effect,
        );
        expect(look.valid, isTrue);
        final output = File(
          '${scratch.path}/${effect.replaceAll(' ', '_')}.rgb',
        );
        final result = await runFfmpegFixture(ffmpeg!, [
          '-v',
          'error',
          '-f',
          'lavfi',
          '-i',
          'testsrc2=s=96x64:r=10:d=0.3',
          '-vf',
          [...look.filters(), 'format=rgb24'].join(','),
          '-pix_fmt',
          'rgb24',
          '-threads',
          '1',
          '-f',
          'rawvideo',
          output.path,
        ]);
        expect(result.exitCode, 0, reason: '${result.stderr}');
        return output.readAsBytes();
      }

      final neutral = await render('None');
      for (final choice in [
        'Film grain',
        'Warm highlights',
        'Chroma offset',
        'Monochrome',
        'Cool shadows',
        'Lifted blacks',
      ]) {
        final effected = await render(choice);
        expect(effected.length, neutral.length);
        expect(
          List.generate(
            effected.length,
            (i) => (effected[i] - neutral[i]).abs(),
          ).where((difference) => difference > 7).length,
          greaterThan(200),
          reason: choice,
        );
      }
    },
    skip: ffmpeg == null ? 'Enable the desktop FFmpeg fixtures' : false,
  );
}
