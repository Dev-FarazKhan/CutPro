import 'dart:io';
import 'dart:typed_data';

import 'package:cutpro/editor_models.dart';
import 'package:cutpro/gallery_export_service.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/ffmpeg_fixture.dart';

const effect = TimedLookItem(
  id: 'blur', kind: TimedLookKind.effect, preset: 'Monochrome',
  startMs: 200, endMs: 700,
);
const filter = TimedLookItem(
  id: 'cool', kind: TimedLookKind.filter, preset: 'Cool',
  startMs: 400, endMs: 800,
);
const adjustment = TimedLookItem(
  id: 'lift', kind: TimedLookKind.adjustment, preset: 'Exposure up',
  startMs: 500, endMs: 600,
);
const draft = EditorProjectState(
  id: 'look-test', title: 'Project', videoPath: '',
  rawVideoDurationMs: 1000,
  timedLooks: [effect, filter, adjustment],
);

void main() {
  test('timed looks round trip; solo only affects their category', () {
    final reopened = EditorProjectState.fromJson(draft.copyWith(timedLooks: [
      effect.copyWith(locked: true),
      effect.copyWith(id: 'solo', solo: true),
      filter,
      adjustment.copyWith(hidden: true),
    ]).toJson());
    expect(reopened.timedLooks.first.locked, isTrue);
    expect(reopened.timedLooks.last.hidden, isTrue);
    expect(reopened.activeTimedLooks.map((item) => item.id), ['solo', 'cool']);
    expect(reopened.activeTimedLooks.first.endMs, 700);
    expect(EditorProjectState.fromJson(draft.toJson()).timedLooks, hasLength(3));
  });

  test('invalid timed look kind falls back without crashing project recovery', () {
    final saved = draft.toJson();
    final items = (saved['timedLooks'] as List)
        .map((entry) => Map<String, dynamic>.from(entry as Map))
        .toList();
    items[0]['kind'] = 'unknown-kind';
    saved['timedLooks'] = items;
    expect(EditorProjectState.fromJson(saved).timedLooks.first.kind,
        TimedLookKind.effect);
  });

  final ffmpeg = Platform.environment['CUTPRO_TEST_FFMPEG'];
  test('FFmpeg times stacked looks with exclusive end frames', () async {
    Future<Uint8List> render(List<TimedLookItem> looks) async {
      final graph = GalleryExportService.timedLookGraph(
        looks, input: '0:v', output: 'v',
      );
      final result = await runFfmpegFixture(ffmpeg!, [
        '-v', 'error', '-f', 'lavfi', '-i',
        'color=c=red:s=48x48:r=10:d=1',
        '-filter_complex_threads', '1',
        '-filter_complex', graph, '-map', '[v]',
        '-threads', '1', '-f', 'rawvideo', '-',
      ], stdoutEncoding: null, mediaLimit: const Duration(seconds: 1));
      expect(result.exitCode, 0, reason: result.stderr.toString());
      return result.stdout as Uint8List;
    }

    final baseline = await render([]);
    final stacked = await render([effect, filter, adjustment]);
    final withoutAdjustment = await render([effect, filter]);
    final effectOnly = await render([effect]);
    const frameSize = 48 * 48 * 3 ~/ 2;
    Uint8List frame(Uint8List frames, int index) =>
        frames.sublist(index * frameSize, (index + 1) * frameSize);

    expect(frame(stacked, 1), frame(baseline, 1));
    expect(frame(stacked, 2), frame(effectOnly, 2));
    expect(frame(stacked, 4), isNot(frame(effectOnly, 4)));
    expect(frame(stacked, 5), isNot(frame(withoutAdjustment, 5)));
    expect(frame(stacked, 6), frame(withoutAdjustment, 6));
    expect(frame(stacked, 8), frame(baseline, 8));
  }, skip: ffmpeg == null);
}
