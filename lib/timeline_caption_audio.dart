import 'dart:io';
import 'dart:math' as math;

import 'audio_mix.dart';
import 'clip_render_filters.dart';
import 'editor_models.dart';
import 'neural_denoise.dart';
import 'long_reverse.dart';
import 'transition_overlap.dart';
import 'video_timeline.dart';

typedef CaptionAudioEncode = Future<void> Function(
  List<String> args,
  String stage,
  double start,
  double end,
  int durationMs,
);
typedef CaptionAudioProbe = Future<bool> Function(
  String path, {
  required bool video,
});

/// Renders just the audible timeline to 16 kHz mono PCM. Clip processing,
/// transition fades and auxiliary audio use the same filters as video export.
class TimelineCaptionAudio {
  static const bytesPerMillisecond = 32;

  static Future<File> render({
    required EditorProjectState project,
    required Directory scratch,
    required CaptionAudioProbe probe,
    required CaptionAudioEncode encode,
  }) async {
    final timeline = VideoTimeline(project);
    final count = timeline.spans.length;
    if (count == 0) throw const FormatException('Import a video first.');
    String seconds(int ms) => AudioMixTrack.seconds(ms);
    final media = <String, bool>{};
    for (final path in timeline.spans.map((span) => span.path).toSet()) {
      media[path] = await probe(path, video: true);
    }
    final tracks = [
      if (!project.trackHidden(EditorTrack.audio))
        for (final item in project.audioTracks)
          if (AudioMixTrack(item).hasSignal) AudioMixTrack(item),
    ];
    for (final track in tracks) {
      if (!track.valid ||
          track.item.startMs >= timeline.durationMs ||
          !await probe(track.item.filePath, video: false)) {
        throw const FormatException(
          'An audible timeline audio track cannot be read.',
        );
      }
    }

    final parts = <String>[];
    for (final (index, span) in timeline.spans.indexed) {
      final clip = span.clip;
      if (!clip.speed.isFinite ||
          clip.speed < .25 ||
          clip.speed > 4 ||
          !clip.speedCurve.valid ||
          clip.sourceStartMs < 0 ||
          clip.rawDurationMs <= 0 ||
          (clip.isReversed &&
              !clip.isFrozen &&
              clip.rawDurationMs > LongReverse.maximumSourceMs)) {
        throw FormatException('Unsupported audio timing on clip ${index + 1}.');
      }
      var plan = ClipRenderFilters.forTimeline(project, timeline, index);
      final hasSound =
          media[span.path]! &&
          !clip.isFrozen &&
          !clip.isMuted &&
          (clip.volume > 0 || plan.animation.has('volume'));
      final start = .01 + .48 * index / count;
      final end = .01 + .48 * (index + 1) / count;
      var input = ['-i', span.path];
      ReverseInput? reverse;
      var inputSeek = clip.sourceStartMs;
      var renderStart = start;
      if (hasSound &&
          clip.isReversed &&
          clip.rawDurationMs > LongReverse.directLimitMs) {
        renderStart = (start + end) / 2;
        reverse = await LongReverse.prepare(
          work: scratch,
          source: span.path,
          from: inputSeek,
          to: clip.sourceEndMs,
          fps: project.fps,
          video: false,
          audio: true,
          encode: encode,
          progressStart: start,
          progressEnd: renderStart,
        );
        inputSeek = 0;
        input = reverse.arguments;
        plan = ClipRenderFilters(
          VideoTimelineSpan(
            clip.copyWith(isReversed: false, speedPoints: clip.speedPoints),
            span.path,
            span.startMs,
          ),
          incoming: plan.incoming,
          outgoing: plan.outgoing,
        );
      }
      final part = 'segment_$index.wav';
      parts.add(part);
      await encode(
        [
          '-y',
          if (hasSound) ...[
            '-ss',
            seconds(inputSeek),
            '-t',
            seconds(clip.rawDurationMs),
            ...input,
          ] else ...[
            '-f',
            'lavfi',
            '-i',
            'anullsrc=r=48000:cl=stereo',
          ],
          '-map',
          '0:a:0',
          '-af',
          plan.audioFilter(hasAudio: hasSound),
          ..._lossless(plan.durationMs),
          '${scratch.path}/$part',
        ],
        'Preparing clip audio (${index + 1}/$count)',
        renderStart,
        end,
        plan.durationMs,
      );
      if (reverse != null) await reverse.directory.delete(recursive: true);
    }
    final assembly = <String>[];
    for (final (index, part) in parts.indexed) {
      final incoming = project.overlapAt(index);
      final outgoing = project.overlapAt(index + 1);
      final length = timeline.spans[index].clip.effectiveDurationMs;
      final body = length - incoming - outgoing;
      final start = .49 + .31 * index / count;
      final middle = .49 + .31 * (index + .5) / count;
      final end = .49 + .31 * (index + 1) / count;
      if (incoming == 0 && outgoing == 0) {
        assembly.add(part);
      } else if (body * project.fps >= 500) {
        final name = 'body_$index.wav';
        await encode(
          [
            '-y',
            '-i',
            '${scratch.path}/$part',
            '-filter_complex',
            TransitionOverlap.audioBodyFilter(incoming, body),
            '-map',
            '[a]',
            ..._lossless(body),
            '${scratch.path}/$name',
          ],
          'Joining clip audio',
          start,
          middle,
          body,
        );
        assembly.add(name);
      }
      if (outgoing > 0) {
        final name = 'overlap_$index.wav';
        await encode(
          [
            '-y',
            '-i',
            '${scratch.path}/$part',
            '-i',
            '${scratch.path}/${parts[index + 1]}',
            '-filter_complex',
            TransitionOverlap.audioJoinFilter(length - outgoing, outgoing),
            '-map',
            '[a]',
            ..._lossless(outgoing),
            '${scratch.path}/$name',
          ],
          'Mixing transition audio',
          middle,
          end,
          outgoing,
        );
        assembly.add(name);
      }
    }
    final manifest = File('${scratch.path}/audio_concat.txt');
    await manifest.writeAsString(
      assembly.map((name) => "file '$name'").join('\n'),
    );
    final output = File('${scratch.path}/timeline.pcm');
    final neuralModel = tracks.any((track) => track.item.neuralDenoise > 0)
        ? await NeuralDenoise.stage(scratch)
        : null;
    await encode(
      [
        '-y',
        '-f',
        'concat',
        '-safe',
        '1',
        '-i',
        manifest.path,
        for (final track in tracks) ...[
          '-ss',
          seconds(track.sourceStartMs),
          '-i',
          track.item.filePath,
        ],
        if (tracks.isEmpty) ...[
          '-map',
          '0:a:0',
          '-af',
          'apad',
        ] else ...[
          '-filter_complex_threads',
          '1',
          '-filter_complex',
          [
            ...AudioMixTrack.filterGraph(
              tracks,
              timeline.durationMs,
              neuralModel: neuralModel,
            ),
            '[mix]apad[padded]',
          ].join(';'),
          '-map',
          '[padded]',
        ],
        '-vn',
        '-t',
        seconds(timeline.durationMs),
        '-ar',
        '16000',
        '-ac',
        '1',
        '-c:a',
        'pcm_s16le',
        '-f',
        's16le',
        output.path,
      ],
      'Mixing timeline audio',
      .8,
      1,
      timeline.durationMs,
    );
    if (!await output.exists() ||
        (await output.length() - timeline.durationMs * bytesPerMillisecond)
                .abs() >
            bytesPerMillisecond * 2) {
      throw const FormatException(
        'The timeline audio did not render to its expected length.',
      );
    }
    return output;
  }

  static List<String> _lossless(int ms) => [
    '-vn',
    '-t',
    AudioMixTrack.seconds(ms),
    '-ar',
    '48000',
    '-ac',
    '2',
    '-c:a',
    'pcm_s16le',
  ];
}

typedef CaptionAudioWindow = ({int from, int to, int ownsFrom, int ownsTo});

/// Context on both sides of a seam helps recognize words across chunks.
Iterable<CaptionAudioWindow> captionAudioWindows(
  int durationMs, {
  int targetMs = 120000,
  int contextMs = 1500,
}) sync* {
  if (durationMs < 0 || targetMs <= 0 || contextMs < 0) {
    throw ArgumentError('Caption duration and context must be nonnegative, and the window must be positive.');
  }
  for (var start = 0; start < durationMs;) {
    final end = targetMs < durationMs - start ? start + targetMs : durationMs;
    yield (
      from: math.max(0, start - contextMs),
      to: contextMs < durationMs - end ? end + contextMs : durationMs,
      ownsFrom: start,
      ownsTo: end,
    );
    start = end;
  }
}
