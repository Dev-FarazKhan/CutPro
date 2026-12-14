import 'dart:convert';
import 'dart:io';

import 'support/ffmpeg_fixture.dart';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:cutpro/editor_models.dart';
import 'package:cutpro/offline_caption_data.dart';
import 'package:cutpro/person_sequence.dart';
import 'package:cutpro/text_overlay_renderer.dart';
import 'package:cutpro/visual_layer.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Uint8List packet(List<Object?> data) =>
      Uint8List.fromList(utf8.encode(jsonEncode(data)));

  test('keeps real word ranges, remaps edited timeline time, and preserves Urdu text', () {
    final result = OfflineCaptionData.decode(
      packet([
        {
          'text': 'پاکستان زندہ باد',
          'startMs': 500,
          'endMs': 1500,
          'words': [
            {'text': 'پاکستان', 'startMs': 500, 'endMs': 850},
            {'text': 'زندہ', 'startMs': 860, 'endMs': 1050},
            {'text': 'باد', 'startMs': 1070, 'endMs': 1350},
          ],
        },
      ]),
      timelineStart: 6000,
      durationMs: 2100,
      words: true,
    );
    expect(result.phraseFallbacks, 0);
    expect(result.cues.map((cue) => cue.text), ['پاکستان', 'زندہ', 'باد']);
    expect(result.cues.first.startMs, 6500);
    expect(result.cues.last.endMs, 7350);
    expect(result.cues.every((cue) => cue.animated), isTrue);
  });

  test('long phrases group verified Urdu words into readable timeline cues', () {
    final words = 'پاکستان میں آج موسم اچھا ہے اور ہم سب باہر ضرور جائیں گے'.split(' ');
    final raw = [{
      'text': words.join(' '), 'startMs': 0, 'endMs': 6500,
      'words': [
        for (final (index, word) in words.indexed)
          {'text': word, 'startMs': 200 + index * 400, 'endMs': 560 + index * 400, 'estimated': index == 0},
      ],
    }];
    final grouped = OfflineCaptionData.decode(packet(raw),
      timelineStart: 1500, durationMs: 6500, words: false);
    expect(grouped.cues.length, greaterThan(1));
    expect(grouped.cues.map((cue) => cue.text).join(' '), words.join(' '));
    expect(grouped.cues.first.startMs, 1700);
    expect(grouped.cues.last.endMs, 1500 + 560 + (words.length - 1) * 400);
    expect(grouped.cues.every((cue) => !cue.animated && cue.endMs - cue.startMs <= 3500), isTrue);

    final animated = OfflineCaptionData.decode(packet(raw),
      timelineStart: 1500, durationMs: 6500, words: true);
    expect(animated.cues.length, words.length);
    expect(animated.estimatedWordTimings, 1);
    expect(animated.cues.every((cue) => cue.animated), isTrue);
  });


  test('keeps complete phrases when token timing is incomplete or exceeds the animation limit', () {
    final result = OfflineCaptionData.decode(
      packet([
        {
          'text': 'Do not drop this phrase.',
          'startMs': 0,
          'endMs': 1400,
          'words': [
            {'text': 'Do', 'startMs': 0, 'endMs': 200},
            {'text': 'not', 'startMs': 200, 'endMs': 320},
          ],
        },
        {'text': 'Another phrase', 'startMs': 1500, 'endMs': 2300, 'words': []},
      ]),
      timelineStart: 900,
      durationMs: 2000,
      words: true,
      wordLimit: 1,
    );
    expect(result.phraseFallbacks, 2);
    expect(result.cues.map((cue) => cue.text), [
      'Do not drop this phrase.',
      'Another phrase',
    ]);
    expect(result.cues.last.endMs, 2900);
    expect(result.cues.every((cue) => !cue.animated), isTrue);
  });

  testWidgets(
    'compact caption tile keeps valid placement and uses a fraction of canvas area',
    (tester) async {
      await tester.runAsync(() async {
        const item = TextLayerItem(
          id: '1',
          text: 'CutPro',
          startMs: 0,
          endMs: 1000,
          y: .5,
          fontSize: 26,
          animationType: 'Slide Up',
        );
        final tile = await TextOverlayLayout.pngTile(item, 720, 1280);
        final codec = await ui.instantiateImageCodec(tile.bytes);
        try {
          final frame = await codec.getNextFrame();
          try {
            expect(frame.image.width, lessThan(400));
            expect(frame.image.height, lessThan(220));
            expect(tile.left, greaterThan(100));
            expect(tile.top, inInclusiveRange(800, 960));
          } finally {
            frame.image.dispose();
          }
        } finally {
          codec.dispose();
        }
      });
    },
  );

  test('saved cutout sequence uses the same frame cadence and filename in preview and export', () {
    const item = OverlayLayerItem(
      id: 'v',
      label: 'Cutout',
      startMs: 100,
      endMs: 1100,
      sequenceDirectory: 'media/person',
      sequenceFrames: 6,
    );
    final restored = OverlayLayerItem.fromJson(item.toJson());
    expect(VisualLayer(restored).valid, isTrue);
    expect(
      PersonSequence.currentFrame(restored, 100),
      'media/person/frame_0001.png',
    );
    expect(
      PersonSequence.currentFrame(restored, 1099),
      'media/person/frame_0006.png',
    );
    expect(PersonSequence.ffmpegInput(restored), [
      '-framerate',
      '6',
      '-start_number',
      '1',
      '-i',
      'media/person/frame_%04d.png',
    ]);
    expect(VisualLayer(restored.copyWith(sequenceFrames: 1)).valid, isFalse);
  });

  final ffmpeg = Platform.environment['CUTPRO_TEST_FFMPEG'];
  test('desktop FFmpeg renders alpha from real PNG sequences at their stored timeline window', () async {
    final directory = await Directory.systemTemp.createTemp('cutpro-sequence-');
    addTearDown(() => directory.delete(recursive: true));
    Future<ProcessResult> run(List<String> args, {bool raw = false}) async {
      final output = await runFfmpegFixture(ffmpeg!, [
        '-y',
        '-hide_banner',
        '-loglevel',
        'error',
        '-filter_complex_threads',
        '1',
        ...args,
      ], stdoutEncoding: raw ? null : systemEncoding);
      expect(output.exitCode, 0, reason: output.stderr.toString());
      return output;
    }

    for (var i = 1; i <= 4; i++) {
      final source = i <= 2
          ? 'color=red:s=30x30:d=0.2,format=rgba'
          : 'color=black@0:s=30x30:d=0.2,format=rgba';
      await run([
        '-f',
        'lavfi',
        '-i',
        source,
        '-frames:v',
        '1',
        '-threads',
        '1',
        '${directory.path}/${PersonSequence.filename(i)}',
      ]);
    }
    final item = OverlayLayerItem(
      id: 'm',
      label: 'Person',
      startMs: 250,
      endMs: 900,
      y: 0,
      sequenceDirectory: directory.path,
      sequenceFrames: 4,
    );
    final layer = VisualLayer(item);
    final graph = layer.filter(
      input: 1,
      previous: '0:v:0',
      width: 48,
      height: 48,
      timelineMs: 1000,
    );
    final result = await run([
      '-f',
      'lavfi',
      '-i',
      'color=blue:s=48x48:r=20:d=1',
      ...PersonSequence.ffmpegInput(item),
      '-filter_complex',
      graph,
      '-map',
      '[video1]',
      '-threads',
      '1',
      '-pix_fmt',
      'rgb24',
      '-f',
      'rawvideo',
      '-',
    ], raw: true);
    final pixels = result.stdout as List<int>;
    int pixel(int frame, int x, int y, int channel) =>
        pixels[(frame * 48 * 48 + y * 48 + x) * 3 + channel];
    expect(pixels.length, 20 * 48 * 48 * 3);
    expect(pixel(2, 24, 24, 2), greaterThan(175));
    expect(pixel(8, 24, 24, 0), greaterThan(175));
    expect(pixel(15, 24, 24, 2), greaterThan(175));
  }, skip: ffmpeg == null ? 'Enable the desktop FFmpeg fixtures' : false);
}
