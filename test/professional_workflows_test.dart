import 'dart:io';

import 'support/ffmpeg_fixture.dart';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cutpro/audio_mix.dart';
import 'package:cutpro/cutpro_fonts.dart';
import 'package:cutpro/editor_models.dart';
import 'package:cutpro/scene_detection.dart';
import 'package:cutpro/speed_steps.dart';
import 'package:cutpro/text_overlay_renderer.dart';
import 'package:cutpro/video_timeline.dart';
import 'package:cutpro/visual_layer.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final ffmpeg = Platform.environment['CUTPRO_TEST_FFMPEG'];
  final skip = ffmpeg == null ? 'Enable the desktop FFmpeg fixtures' : false;
  const clip = VideoClipSegment(
    id: 'a',
    label: 'A',
    sourceStartMs: 2000,
    sourceEndMs: 4000,
  );

  Future<ProcessResult> run(List<String> args, {bool binary = true}) async {
    final result = await runFfmpegFixture(ffmpeg!, [
      '-hide_banner',
      '-loglevel',
      binary ? 'error' : 'info',
      '-filter_complex_threads',
      '1',
      ...args,
    ], stdoutEncoding: binary ? null : systemEncoding);
    expect(result.exitCode, 0, reason: result.stderr.toString());
    return result;
  }

  test('saved track locks, hiding, snapping, and stepped ramps survive project reload', () {
    final clips = SpeedSteps.create(clip, accelerate: true, id: 'steps');
    expect(clips.length, 5);
    expect(clips.first.sourceStartMs, 2000);
    expect(clips.last.sourceEndMs, 4000);
    expect(clips.map((c) => c.speed), [.5, .75, 1, 1.5, 2]);
    for (var i = 1; i < clips.length; i++) {
      expect(clips[i - 1].sourceEndMs, clips[i].sourceStartMs);
    }
    const project = EditorProjectState(
      id: 'a',
      title: 'Project',
      videoPath: 'source',
      rawVideoDurationMs: 4000,
      lockedTracks: 1,
      hiddenTracks: 8,
    );
    final saved = EditorProjectState.fromJson(
      project.copyWith(clips: clips).toJson(),
    );
    expect(saved.trackLocked(EditorTrack.video), isTrue);
    expect(saved.trackHidden(EditorTrack.audio), isTrue);
    expect(saved.trackHidden(EditorTrack.layers), isFalse);
    final timeline = VideoTimeline(saved);
    expect(timeline.snapToCut(793, 30), 800);
    expect(timeline.snapToCut(720, 30), 720);
  });

  test(
    'real filters apply track DSP and duck additional audio under the source',
    () async {
      const item = AudioTrackItem(
        id: 'm',
        title: 'Music',
        filePath: 'fixture',
        startMs: 0,
        durationMs: 1500,
        fadeInMs: 0,
        fadeOutMs: 0,
        bassDb: 2,
        trebleDb: -2,
        compression: .4,
        noiseReduction: .2,
      );
      final restored = AudioTrackItem.fromJson(item.toJson());
      expect(restored.bassDb, 2);
      Future<double> musicAmplitude(bool duck) async {
        final graph = AudioMixTrack.filterGraph([
          AudioMixTrack(restored.copyWith(duckUnderSource: duck)),
        ], 1500);
        final result = await run([
          '-f',
          'lavfi',
          '-i',
          'sine=frequency=440:sample_rate=48000:duration=1.5,volume=6',
          '-f',
          'lavfi',
          '-i',
          'sine=frequency=800:sample_rate=48000:duration=1.5',
          '-filter_complex',
          graph.join(';'),
          '-map',
          '[mix]',
          '-ac',
          '2',
          '-ar',
          '48000',
          '-f',
          's16le',
          '-',
        ]);
        final data = ByteData.sublistView(
          Uint8List.fromList(result.stdout as List<int>),
        );
        var sine = 0.0;
        var cosine = 0.0;
        for (var i = 24000; i < 48000; i++) {
          final phase = i * 2 * math.pi * 800 / 48000;
          final sample = data.getInt16(i * 4, Endian.little);
          sine += sample * math.sin(phase);
          cosine += sample * math.cos(phase);
        }
        return math.sqrt(sine * sine + cosine * cosine);
      }

      final dry = await musicAmplitude(false);
      final ducked = await musicAmplitude(true);
      expect(dry, greaterThan(100000));
      expect(ducked, lessThan(dry * .9));
    },
    skip: skip,
  );

  test(
    'FFmpeg measures silence boundaries and produces a waveform image',
    () async {
      final detected = await run([
        '-f',
        'lavfi',
        '-i',
        'anullsrc=r=48000:cl=mono:d=0.6[a];'
            'sine=d=0.6:r=48000[b];anullsrc=r=48000:cl=mono:d=0.6[c];[a][b][c]concat=n=3:v=0:a=1',
        '-af',
        SceneDetection.silenceFilter,
        '-f',
        'null',
        '-',
      ], binary: false);
      expect(
        SceneDetection.cutPoints(
          detected.stderr.toString(),
          clip,
          silence: true,
        ),
        containsAll([2600, 3200]),
      );
      final waveform = await run([
        '-f',
        'lavfi',
        '-i',
        'sine=d=0.6:r=48000',
        '-filter_complex',
        '[0:a:0]showwavespic=s=640x160:split_channels=1:colors=0x22D3EE[v]',
        '-map',
        '[v]',
        '-frames:v',
        '1',
        '-threads',
        '1',
        '-f',
        'image2pipe',
        '-c:v',
        'png',
        '-',
      ]);
      expect((waveform.stdout as List<int>).take(4), [137, 80, 78, 71]);
    },
    skip: skip,
  );

  test(
    'feathered diamond and green key render the overlay center without green',
    () async {
      const layer = VisualLayer(
        OverlayLayerItem(
          id: 'v',
          label: 'Overlay',
          startMs: 0,
          endMs: 1000,
          videoPath: 'fixture',
          maskShape: 'Diamond',
          y: 0,
          feather: .1,
          chromaSimilarity: .19,
        ),
      );
      expect(layer.valid, isTrue);
      final filter = layer.filter(
        input: 1,
        previous: '0:v:0',
        width: 64,
        height: 64,
        timelineMs: 1000,
      );
      final result = await run([
        '-f',
        'lavfi',
        '-i',
        'color=blue:s=64x64:r=10:d=1',
        '-f',
        'lavfi',
        '-i',
        'color=0x00FF00:s=32x32:r=10:d=1,drawbox=x=10:y=10:w=12:h=12:c=red:t=fill',
        '-filter_complex',
        filter,
        '-map',
        '[video1]',
        '-frames:v',
        '1',
        '-threads',
        '1',
        '-pix_fmt',
        'rgb24',
        '-f',
        'rawvideo',
        '-',
      ]);
      final rgb = result.stdout as List<int>;
      int value(int x, int y, int color) => rgb[3 * (64 * y + x) + color];
      expect(value(32, 32, 0), greaterThan(180));
      expect(value(25, 32, 1), lessThan(60));
      expect(value(25, 32, 2), greaterThan(160));
    },
    skip: skip,
  );

  test(
    'recognizes font signatures and persists custom text with slide motion',
    () {
      expect(CutProFonts.validSignature(0x4f54544f), isTrue);
      expect(CutProFonts.validSignature(0x00010000), isTrue);
      expect(CutProFonts.validSignature(0x89504e47), isFalse);
      const original = TextLayerItem(
        id: 's',
        text: 'Hello',
        startMs: 500,
        endMs: 1500,
        fontFamily: 'Custom_0',
        customFontPath: 'local.ttf',
        animationType: 'Slide Up',
      );
      final restored = TextLayerItem.fromJson(original.toJson());
      expect(restored.customFontPath, 'local.ttf');
      expect(TextOverlayLayout.slideFraction(restored, 500, 1500), .16);
      expect(TextOverlayLayout.slideFraction(restored, 675, 1500), .04);
      expect(TextOverlayLayout.slideFraction(restored, 850, 1500), 0);
    },
  );
}
