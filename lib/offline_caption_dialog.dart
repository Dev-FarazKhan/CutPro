import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data' show Int32List;

import 'package:ffmpeg_kit_flutter_new/ffprobe_kit.dart';
import 'package:ffmpeg_kit_flutter_new/return_code.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import 'audio_mix.dart';
import 'editor_models.dart';
import 'timeline_caption_audio.dart';
import 'offline_caption_data.dart';
import 'render_job.dart';
import 'video_timeline.dart';

const offlineCaptionChannel = MethodChannel('cutpro/offline_captions');

typedef OfflineCaptionOptions = ({
  String language,
  String model,
  CaptionPresentation presentation,
  bool install,
  bool fullTimeline,
});
typedef OfflineCaptionOutcome = ({OfflineCaptionData? result, String? message, bool cancelled});

class OfflineCaptionDialog extends StatefulWidget {
  const OfflineCaptionDialog({
    super.key,
    required this.span,
    required this.project,
    required this.options,
  });

  final VideoTimelineSpan? span;
  final EditorProjectState project;
  final OfflineCaptionOptions options;

  @override
  State<OfflineCaptionDialog> createState() => _OfflineCaptionDialogState();
}

class _OfflineCaptionDialogState extends State<OfflineCaptionDialog> {
  bool _cancelled = false;
  String _stage = 'Preparing offline captions';
  double? _fraction;
  RenderJob? _extractJob;
  final _elapsed = Stopwatch();
  Timer? _clock;

  @override
  void initState() {
    super.initState();
    _elapsed.start();
    _clock = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
    offlineCaptionChannel.setMethodCallHandler(_progress);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_run());
    });
  }

  Future<void> _progress(MethodCall call) async {
    final payload = call.arguments;
    if (!mounted ||
        _cancelled ||
        call.method != 'progress' ||
        payload is! Map) {
      return;
    }
    final stage = payload['stage'];
    final fraction = payload['fraction'];
    if (stage is String && fraction is num) {
      _display(stage, fraction.clamp(0, 1).toDouble());
    }
  }

  void _display(String stage, double? fraction) {
    if (mounted && !_cancelled) {
      setState(() {
        _stage = stage;
        _fraction = fraction == 0 ? null : fraction;
      });
    }
  }

  void _check() {
    if (_cancelled || !mounted) throw RenderCancelled();
  }

  Future<void> _cancel() async {
    if (_cancelled) return;
    setState(() {
      _cancelled = true;
      _stage = 'Stopping caption generation…';
      _fraction = null;
    });
    try {
      await Future.wait([
        if (_extractJob case final job?) job.cancel(),
        offlineCaptionChannel.invokeMethod<void>('cancel'),
      ]);
    } on PlatformException {
      // The operation still checks its cancellation flag before returning any captions.
    }
  }

  Future<OfflineCaptionData> _infer(
    File pcm,
    int offsetMs,
    int lengthMs,
  ) async {
    _check();
    final bytes = await offlineCaptionChannel.invokeMethod<Uint8List>(
      'transcribe',
      {
        'pcm': pcm.path,
        'language': widget.options.language,
        'model': widget.options.model,
      },
    );
    _check();
    if (bytes == null) {
      throw const FormatException('The speech engine returned no result.');
    }
    return OfflineCaptionData.decode(
      bytes,
      timelineStart: offsetMs,
      durationMs: lengthMs,
      words: widget.options.presentation == CaptionPresentation.words,
      highlight: widget.options.presentation == CaptionPresentation.highlight,
    );
  }

  Future<OfflineCaptionData> _runTimeline(Directory scratch) async {
    final project = widget.project;
    final clipAudioBytes = project.clips.fold<int>(
      0,
      (bytes, clip) =>
          bytes +
          clip.effectiveDurationMs * 192 +
          (clip.isReversed && !clip.isFrozen ? clip.rawDurationMs * 384 : 0),
    );
    final reserve =
        20 * 1024 * 1024 + clipAudioBytes + project.totalTimelineMs * 224;
    await offlineCaptionChannel.invokeMethod<void>('checkScratch', {
      'bytes': reserve,
    });
    _check();
    final job = RenderJob();
    _extractJob = job;
    File timeline;
    try {
      job.addListener(() => _display(job.value.stage, job.value.fraction));
      timeline = await TimelineCaptionAudio.render(
        project: widget.project,
        scratch: scratch,
        probe: (path, {required video}) async {
          _check();
          if (path.isEmpty || !await File(path).exists()) {
            throw const FormatException('Timeline media is missing.');
          }
          final info = (await FFprobeKit.getMediaInformation(path))
              .getMediaInformation();
          final streams = info?.getStreams();
          if (streams == null ||
              (video &&
                  !streams.any((stream) => stream.getType() == 'video'))) {
            throw const FormatException('A timeline video cannot be read.');
          }
          return streams.any((stream) => stream.getType() == 'audio');
        },
        encode: (args, stage, start, end, durationMs) async {
          _check();
          final session = await job.encode(args, stage, start, end, durationMs);
          if (!ReturnCode.isSuccess(await session.getReturnCode())) {
            throw FormatException(
              '$stage failed. Check media and available storage.',
            );
          }
        },
      );
    } finally {
      _extractJob = null;
      job.dispose();
    }
    final duration = widget.project.totalTimelineMs;
    final windows = captionAudioWindows(duration).toList();
    if (duration < 100) {
      throw const FormatException('The timeline is too short to caption.');
    }
    _check();
    _display('Loading speech model', null);
    final bytes = await offlineCaptionChannel.invokeMethod<Uint8List>(
      'transcribe',
      {
        'pcm': timeline.path,
        'language': widget.options.language,
        'model': widget.options.model,
        'ranges': Int32List.fromList([
          for (final window in windows) ...[window.from, window.to],
        ]),
      },
    );
    _check();
    final packet = bytes == null ? null : jsonDecode(utf8.decode(bytes));
    if (packet is! List || packet.length != windows.length) {
      throw const FormatException(
        'The speech engine returned an incomplete timeline.',
      );
    }
    final cues = <OfflineCue>[];
    var fallbacks = 0;
    var estimatedTimings = 0;
    for (final (index, window) in windows.indexed) {
      final data = OfflineCaptionData.fromDecoded(
        packet[index],
        timelineStart: window.from,
        durationMs: window.to - window.from,
        words: widget.options.presentation == CaptionPresentation.words,
        highlight: widget.options.presentation == CaptionPresentation.highlight,
      );
      fallbacks += data.phraseFallbacks;
      estimatedTimings += data.estimatedWordTimings;
      for (final cue in data.cues) {
        final midpoint = (cue.startMs + cue.endMs) ~/ 2;
        if (midpoint < window.ownsFrom || midpoint >= window.ownsTo) continue;
        final start = cues.isEmpty
            ? cue.startMs
            : cue.startMs.clamp(cues.last.endMs, duration);
        if (start >= cue.endMs) continue;
        cues.add((
          text: cue.text,
          startMs: start,
          endMs: cue.endMs,
          animated: cue.animated,
          highlightedWord: cue.highlightedWord,
        ));
      }
    }
    return OfflineCaptionData(List.unmodifiable(cues), fallbacks, estimatedWordTimings: estimatedTimings);
  }

  Future<OfflineCaptionData> _runClip(
    Directory scratch,
    VideoTimelineSpan span,
  ) async {
    final pcm = File('${scratch.path}/selected_clip.pcm');
    final clip = span.clip;
    final length = clip.effectiveDurationMs;
    final job = RenderJob();
    _extractJob = job;
    try {
      job.addListener(() => _display(job.value.stage, job.value.fraction));
      _check();
      final session = await job.encode(
        [
          '-y',
          '-ss',
          AudioMixTrack.seconds(clip.sourceStartMs),
          '-t',
          AudioMixTrack.seconds(clip.rawDurationMs),
          '-i',
          span.path,
          '-map',
          '0:a:0',
          '-vn',
          '-af',
          clip.speedPoints.isEmpty
              ? AudioMixTrack.tempo(clip.speed)
              : clip.speedCurve.audioFilter(clip.rawDurationMs),
          '-t',
          AudioMixTrack.seconds(length),
          '-ar',
          '16000',
          '-ac',
          '1',
          '-c:a',
          'pcm_s16le',
          '-f',
          's16le',
          pcm.path,
        ],
        'Extracting clip audio',
        0,
        1,
        length,
      );
      if (!ReturnCode.isSuccess(await session.getReturnCode()) ||
          !await pcm.exists()) {
        throw const FormatException(
          'The selected clip has no readable audio track.',
        );
      }
    } finally {
      _extractJob = null;
      job.dispose();
    }
    _display('Loading speech model', null);
    return _infer(pcm, span.startMs, length);
  }

  Future<void> _run() async {
    Directory? scratch;
    OfflineCaptionOutcome outcome;
    try {
      if (widget.options.install) {
        await offlineCaptionChannel.invokeMethod<void>('install', {
          'model': widget.options.model,
        });
      }
      _check();
      final base = await getTemporaryDirectory();
      scratch = await base.createTemp('cutpro_asr_');
      final data = widget.options.fullTimeline
          ? await _runTimeline(scratch)
          : await _runClip(scratch, widget.span!);
      outcome = (result: data, message: null, cancelled: false);
    } on RenderCancelled {
      outcome = (result: null, message: null, cancelled: true);
    } on PlatformException catch (error) {
      outcome = (
        result: null,
        cancelled: error.code == 'CANCELLED' || _cancelled,
        message: error.code == 'CANCELLED' || _cancelled
            ? null
            : error.message ?? 'Offline transcription could not complete.',
      );
    } on FormatException catch (error) {
      outcome = (result: null, message: _cancelled ? null : error.message, cancelled: _cancelled);
    } catch (_) {
      outcome = (
        result: null,
        cancelled: _cancelled,
        message: _cancelled ? null : 'Could not generate offline captions.',
      );
    } finally {
      if (scratch != null) {
        try {
          await scratch.delete(recursive: true);
        } on FileSystemException {
          /* app cache can reclaim it */
        }
      }
    }
    if (_cancelled) {
      outcome = (result: null, message: null, cancelled: true);
    }
    if (mounted) Navigator.pop(context, outcome);
  }

  @override
  void dispose() {
    _clock?.cancel();
    _elapsed.stop();
    offlineCaptionChannel.setMethodCallHandler(null);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    child: AlertDialog(
      title: Text(_stage),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          LinearProgressIndicator(value: _fraction),
          const SizedBox(height: 10),
          if (_fraction case final progress?)
            Text('${(progress * 100).round()}% · ${_elapsed.elapsed.inSeconds}s elapsed')
          else
            Text('${_elapsed.elapsed.inSeconds}s elapsed'),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _cancelled ? null : _cancel,
          child: const Text('Cancel'),
        ),
      ],
    ),
  );
}
