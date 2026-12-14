import 'dart:async';
import 'dart:io';

import 'package:ffmpeg_kit_flutter_new/return_code.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import 'audio_mix.dart';
import 'motion_path.dart';
import 'offline_image_dialog.dart';
import 'person_sequence.dart';
import 'render_job.dart';
import 'video_timeline.dart';

typedef OfflineVideoOutcome = ({
  String? path,
  int frames,
  String? message,
  List<MotionPoint> motion,
  double sourceAspect,
});

class OfflineVideoCutoutDialog extends StatefulWidget {
  const OfflineVideoCutoutDialog({
    super.key,
    required this.source,
    required this.durationMs,
    this.trackOnly = false,
    this.frameRate = PersonSequence.fps,
    this.frameEdge = 720,
  });

  final VideoTimelineSpan source;
  final int durationMs;
  final bool trackOnly;
  final int frameRate;
  final int frameEdge;

  @override
  State<OfflineVideoCutoutDialog> createState() =>
      _OfflineVideoCutoutDialogState();
}

class _OfflineVideoCutoutDialogState extends State<OfflineVideoCutoutDialog> {
  bool _stopping = false;
  bool _persisting = false;
  String _stage = 'Extracting video frames';
  double? _progressValue;
  RenderJob? _extractJob;

  @override
  void initState() {
    super.initState();
    offlineImageChannel.setMethodCallHandler(_progress);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_run());
    });
  }

  Future<void> _progress(MethodCall call) async {
    final data = call.arguments;
    if (!mounted || _stopping || call.method != 'progress' || data is! Map) {
      return;
    }
    final fraction = data['fraction'];
    if (data['stage'] case final String stage) {
      setState(() {
        _stage = stage;
        _progressValue = fraction is num ? .2 + .75 * fraction : null;
      });
    }
  }

  void _check() {
    if (_stopping || !mounted) throw RenderCancelled();
  }

  Future<void> _cancel() async {
    if (_stopping || _persisting) return;
    setState(() {
      _stopping = true;
      _stage = 'Stopping video cutout…';
      _progressValue = null;
    });
    try {
      await Future.wait([
        if (_extractJob case final job?) job.cancel(),
        offlineImageChannel.invokeMethod<void>('cancel'),
      ]);
    } on PlatformException {
      // A late result still cannot be added when cancellation was requested.
    }
  }

  Future<void> _run() async {
    Directory? scratch;
    Directory? stored;
    OfflineVideoOutcome outcome = (
      path: null,
      frames: 0,
      message: null,
      motion: const [],
      sourceAspect: 1,
    );
    try {
      final temp = await getTemporaryDirectory();
      scratch = await temp.createTemp('cutpro_video_person_');
      final source = await Directory('${scratch.path}/source').create();
      final output = await Directory('${scratch.path}/output').create();
      final clip = widget.source.clip;
      final rate = widget.frameRate;
      final requestedFrames = (widget.durationMs * rate ~/ 1000).clamp(
        2,
        PersonSequence.maximumAt(rate),
      );
      final renderedDuration = PersonSequence.durationMs(
        requestedFrames,
        rate: rate,
      );
      await offlineImageChannel.invokeMethod<void>('checkVideoStorage', {
        'frames': requestedFrames,
        'rate': rate,
        'edge': widget.frameEdge,
      });
      _check();
      final job = RenderJob();
      _extractJob = job;
      try {
        job.addListener(() {
          if (mounted && !_stopping) {
            setState(() => _progressValue = job.value.fraction);
          }
        });
        _check();
        final result = await job.encode(
          [
            '-y',
            '-ss',
            AudioMixTrack.seconds(clip.sourceStartMs),
            '-t',
            AudioMixTrack.seconds(clip.rawDurationMs),
            '-i',
            widget.source.path,
            '-map',
            '0:v:0',
            '-an',
            '-vf',
            [
              clip.speedPoints.isEmpty
                  ? 'setpts=(PTS-STARTPTS)/${clip.speed}'
                  : clip.speedCurve.videoFilter(clip.rawDurationMs),
              'fps=$rate',
              'tpad=stop_mode=clone:stop_duration=${1 / rate}',
              'scale=${widget.frameEdge}:${widget.frameEdge}:force_original_aspect_ratio=decrease',
            ].join(','),
            '-frames:v',
            '$requestedFrames',
            '-threads',
            '1',
            '${source.path}/frame_%04d.png',
          ],
          'Extracting video frames',
          0,
          .2,
          renderedDuration,
        );
        if (!ReturnCode.isSuccess(await result.getReturnCode())) {
          throw const FormatException(
            'Could not extract frames from the selected clip.',
          );
        }
      } finally {
        _extractJob = null;
        job.dispose();
      }
      _check();
      final response = await offlineImageChannel
          .invokeMapMethod<String, Object?>('processSequence', {
            'input': source.path,
            'output': output.path,
            'trackOnly': widget.trackOnly,
          });
      _check();
      final frames = response?['frames'] as int? ?? 0;
      if (frames != requestedFrames) {
        throw const FormatException(
          'The generated cutout returned an incomplete frame sequence.',
        );
      }
      if (widget.trackOnly) {
        final width = response?['width'] as int? ?? 0;
        final height = response?['height'] as int? ?? 0;
        final observations = <MotionPoint>[];
        for (final entry in response?['positions'] as List? ?? const []) {
          if (entry is! Map) continue;
          final index = entry['index'];
          final x = entry['centerX'];
          final y = entry['centerY'];
          if (index is int && x is int && y is int) {
            observations.add(
              MotionPoint(PersonSequence.durationMs(index), x / 1000, y / 1000),
            );
          }
        }
        final motion = smoothPersonPath(observations);
        if (width <= 0 ||
            height <= 0 ||
            observations.length < 3 ||
            observations.length * 4 < frames ||
            !MotionPath(motion).valid) {
          throw const FormatException(
            'A person could not be followed reliably in this clip.',
          );
        }
        outcome = (
          path: null,
          frames: frames,
          message: null,
          motion: motion,
          sourceAspect: width / height,
        );
        return;
      }
      final docs = await getApplicationDocumentsDirectory();
      _check();
      setState(() {
        _persisting = true;
        _stage = 'Adding video layer';
        _progressValue = null;
      });
      final media = await Directory('${docs.path}/CutPro_Media')
          .create(recursive: true);
      final reservation = await media.createTemp('person_sequence_');
      stored = reservation;
      final destination = '${reservation.path}/frames';
      try {
        stored = await output.rename(destination);
      } on FileSystemException {
        stored = await Directory(destination).create();
        try {
          for (var i = 1; i <= frames; i++) {
            final filename = PersonSequence.filename(i);
            await File('${output.path}/$filename')
                .copy('${stored.path}/$filename');
          }
        } catch (_) {
          await reservation.delete(recursive: true);
          stored = null;
          rethrow;
        }
      }
      outcome = (
        path: stored.path,
        frames: frames,
        message: null,
        motion: const [],
        sourceAspect: 1,
      );
    } on RenderCancelled {
      // Leave the editor unchanged.
    } on PlatformException catch (error) {
      if (!_stopping && error.code != 'CANCELLED') {
        outcome = (
          path: null,
          frames: 0,
          message: error.message,
          motion: const [],
          sourceAspect: 1,
        );
      }
    } on FormatException catch (error) {
      if (!_stopping) {
        outcome = (
          path: null,
          frames: 0,
          message: error.message,
          motion: const [],
          sourceAspect: 1,
        );
      }
    } catch (_) {
      if (!_stopping) {
        outcome = (
          path: null,
          frames: 0,
          message: widget.trackOnly
              ? 'Could not follow a person.'
              : 'Could not create the video cutout.',
          motion: const [],
          sourceAspect: 1,
        );
      }
    } finally {
      for (final created in [scratch, if (outcome.path == null) stored]) {
        if (created == null) continue;
        try {
          await created.delete(recursive: true);
        } on FileSystemException {
          /* app cache can reclaim it */
        }
      }
      if (mounted) Navigator.pop(context, outcome);
    }
  }

  @override
  void dispose() {
    offlineImageChannel.setMethodCallHandler(null);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    child: AlertDialog(
      title: Text(_stage),
      content: LinearProgressIndicator(value: _progressValue),
      actions: [
        TextButton(
          onPressed: _stopping || _persisting ? null : _cancel,
          child: const Text('Cancel'),
        ),
      ],
    ),
  );
}
