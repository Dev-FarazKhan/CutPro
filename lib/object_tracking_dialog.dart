import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:ffmpeg_kit_flutter_new/return_code.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

import 'audio_mix.dart';
import 'motion_path.dart';
import 'object_tracker.dart';
import 'render_job.dart';
import 'video_timeline.dart';

typedef ObjectTrackResult = ({List<MotionPoint> points, double aspect});

const _w = 160, _h = 120, _fps = 6;
typedef _WorkerInput = ({
  SendPort reply,
  TransferableTypedData frames,
  int x,
  int y,
  int radius,
});

void _track(_WorkerInput input) {
  try {
    final bytes = input.frames.materialize().asUint8List();
    const stride = _w * _h;
    final count = bytes.length ~/ stride;
    final tracker = ObjectTracker(
      _w,
      _h,
      Uint8List.sublistView(bytes, 0, stride),
      input.x,
      input.y,
      input.radius,
    );
    final points = <MotionPoint>[tracker.position(0)];
    for (var frame = 1; frame < count; frame++) {
      final point = tracker.update(
        Uint8List.sublistView(bytes, frame * stride, (frame + 1) * stride),
        frame * 1000 ~/ _fps,
      );
      if (point != null) points.add(point);
      if (frame % 5 == 0) input.reply.send(frame / count);
    }
    if (points.length < count * .6) {
      throw const FormatException(
        'Tracking lost the selection. Try a shorter shot or a more distinctive detail.',
      );
    }
    input.reply.send(smoothPersonPath(points));
  } on FormatException catch (error) {
    input.reply.send(error.message);
  } catch (_) {
    input.reply.send('Object tracking could not finish.');
  }
}

class ObjectTrackingDialog extends StatefulWidget {
  const ObjectTrackingDialog({
    super.key,
    required this.span,
    required this.aspect,
  });
  final VideoTimelineSpan span;
  final double aspect;

  @override
  State<ObjectTrackingDialog> createState() => _ObjectTrackingDialogState();
}

class _ObjectTrackingDialogState extends State<ObjectTrackingDialog> {
  final _job = RenderJob();
  Uint8List? _frames;
  Uint8List? _thumbnail;
  Offset _center = const Offset(.5, .5);
  double _radius = 10;
  String? _error;
  double? _progress;
  bool _loading = true;
  bool _tracking = false;
  bool _stopped = false;
  ReceivePort? _messages;
  Isolate? _worker;

  @override
  void initState() {
    super.initState();
    _job.addListener(() {
      if (mounted) setState(() => _progress = _job.value.fraction);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_prepare());
    });
  }

  Future<void> _prepare() async {
    Directory? work;
    try {
      final cache = await getTemporaryDirectory();
      work = await cache.createTemp('cutpro_object_tracking_');
      final clip = widget.span.clip;
      final file = File('${work.path}/frames.gray');
      final timing = clip.speedPoints.isEmpty
          ? 'setpts=(PTS-STARTPTS)/${clip.speed}'
          : clip.speedCurve.videoFilter(clip.rawDurationMs);
      final session = await _job.encode(
        [
          '-y',
          '-ss',
          AudioMixTrack.seconds(clip.sourceStartMs),
          '-t',
          AudioMixTrack.seconds(clip.rawDurationMs),
          '-i',
          widget.span.path,
          '-map',
          '0:v:0',
          '-an',
          '-vf',
          '$timing,fps=$_fps,scale=$_w:$_h,format=gray',
          '-frames:v',
          '180',
          '-threads',
          '1',
          '-f',
          'rawvideo',
          file.path,
        ],
        'Preparing tracking frames',
        0,
        1,
        clip.effectiveDurationMs,
      );
      if (!ReturnCode.isSuccess(await session.getReturnCode())) {
        throw const FormatException(
          'Could not read tracking frames from this clip.',
        );
      }
      final data = await file.readAsBytes();
      const frameBytes = _w * _h;
      if (data.length < 3 * frameBytes || data.length % frameBytes != 0) {
        throw const FormatException('This clip has too few readable frames.');
      }
      final display = Uint8List(frameBytes * 4);
      for (var i = 0; i < frameBytes; i++) {
        display[i * 4] = display[i * 4 + 1] = display[i * 4 + 2] = data[i];
        display[i * 4 + 3] = 255;
      }
      final pending = Completer<ui.Image>();
      ui.decodeImageFromPixels(
        display,
        _w,
        _h,
        ui.PixelFormat.rgba8888,
        pending.complete,
      );
      final image = await pending.future;
      try {
        final png = await image.toByteData(format: ui.ImageByteFormat.png);
        if (mounted && !_stopped && png != null) {
          setState(() {
            _frames = data;
            _thumbnail = png.buffer.asUint8List(
              png.offsetInBytes,
              png.lengthInBytes,
            );
          });
        }
      } finally {
        image.dispose();
      }
    } on RenderCancelled {
      // The user cancelled extraction.
    } catch (error) {
      if (mounted && !_stopped) {
        setState(
          () => _error = error is FormatException
              ? error.message
              : 'Could not read tracking frames.',
        );
      }
    } finally {
      try {
        await work?.delete(recursive: true);
      } on FileSystemException {
        /* app cache can reclaim it */
      }
      if (mounted) {
        if (_stopped) {
          Navigator.pop(context);
        } else {
          setState(() {
            _loading = false;
            _progress = null;
          });
        }
      }
    }
  }

  Future<void> _start() async {
    final frames = _frames;
    if (frames == null) return;
    setState(() {
      _tracking = true;
      _error = null;
      _progress = 0;
    });
    final messages = ReceivePort();
    _messages = messages;
    messages.listen((data) {
      if (!mounted || _stopped) return;
      if (data is double) {
        setState(() => _progress = data);
      } else {
        _stopWorker();
        if (data is List<MotionPoint>) {
          Navigator.pop(context, (points: data, aspect: widget.aspect));
        } else {
          setState(() {
            _tracking = false;
            _progress = null;
            _error = data as String;
          });
        }
      }
    });
    try {
      final worker = await Isolate.spawn(_track, (
        reply: messages.sendPort,
        frames: TransferableTypedData.fromList([frames]),
        x: (_center.dx * _w).round(),
        y: (_center.dy * _h).round(),
        radius: _radius.round(),
      ));
      if (!mounted || _stopped || !identical(_messages, messages)) {
        worker.kill(priority: Isolate.immediate);
      } else {
        _worker = worker;
      }
    } catch (_) {
      _stopWorker();
      if (mounted && !_stopped) {
        setState(() {
          _tracking = false;
          _error = 'Could not start object tracking.';
        });
      }
    }
  }

  void _stopWorker() {
    _messages?.close();
    _messages = null;
    _worker?.kill(priority: Isolate.immediate);
    _worker = null;
  }

  Future<void> _cancel() async {
    _stopped = true;
    if (_loading) {
      await _job.cancel();
    } else {
      _stopWorker();
      if (mounted) Navigator.pop(context);
    }
  }

  @override
  void dispose() {
    _stopWorker();
    _job.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    child: AlertDialog(
      title: Text(
        _loading
            ? 'Preparing the shot'
            : _tracking
            ? 'Following the object'
            : 'Select an object',
      ),
      content: SizedBox(
        width: 380,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_loading || _tracking)
              LinearProgressIndicator(value: _progress),
            if (_thumbnail case final bytes?)
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 250),
                child: AspectRatio(
                  aspectRatio: widget.aspect.clamp(.42, 2.8),
                  child: LayoutBuilder(
                    builder: (context, box) {
                      final size = box.biggest;
                      final xMargin = _radius / _w;
                      final yMargin = _radius / _h;
                      return GestureDetector(
                        onTapUp: _tracking
                            ? null
                            : (event) => setState(() {
                                _center = Offset(
                                  (event.localPosition.dx / size.width).clamp(
                                    xMargin,
                                    1 - xMargin,
                                  ),
                                  (event.localPosition.dy / size.height).clamp(
                                    yMargin,
                                    1 - yMargin,
                                  ),
                                );
                              }),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.memory(
                              bytes,
                              fit: BoxFit.fill,
                              gaplessPlayback: true,
                            ),
                            Positioned(
                              left: (_center.dx - xMargin) * size.width,
                              top: (_center.dy - yMargin) * size.height,
                              width: xMargin * 2 * size.width,
                              height: yMargin * 2 * size.height,
                              child: IgnorePointer(
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    border: Border.all(
                                      color: Colors.lightGreenAccent,
                                      width: 2,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),
            if (_thumbnail != null && !_tracking) ...[
              Slider(
                value: _radius,
                min: 5,
                max: 20,
                onChanged: (value) => setState(() {
                  _radius = value;
                  _center = Offset(
                    _center.dx.clamp(value / _w, 1 - value / _w),
                    _center.dy.clamp(value / _h, 1 - value / _h),
                  );
                }),
              ),
              const Text(
                'Tap a detailed part of the object in the first frame.',
              ),
            ],
            if (_error != null)
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: _cancel, child: const Text('Cancel')),
        if (_frames != null && !_tracking)
          FilledButton(onPressed: _start, child: const Text('Track object')),
      ],
    ),
  );
}
