import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/services.dart';

import 'package:ffmpeg_kit_flutter_new/ffmpeg_kit.dart';
import 'package:ffmpeg_kit_flutter_new/ffmpeg_session.dart';
import 'package:flutter/foundation.dart';

typedef RenderProgress = ({String stage, double fraction, bool cancellable});

class RenderCancelled implements Exception {}

class RenderJob extends ValueNotifier<RenderProgress> {
  RenderJob()
    : super((stage: 'Checking media', fraction: 0, cancellable: true));

  bool _cancelled = false;
  FFmpegSession? _session;
  static const _media = MethodChannel('cutpro/editor_media');
  static const minimumBytes = 32 * 1024 * 1024;

  static int reservation(int durationMs, int bitrateKbps) {
    final duration = math.max(0, durationMs);
    final bitrate = math.max(0, bitrateKbps);
    const cap = 1024 * 1024 * 1024;
    if (duration == 0 || bitrate == 0) return minimumBytes;
    // Compare before multiplying: an untrusted duration must not overflow
    // the integer product and turn a large estimate into a small reservation.
    if (duration > (cap * 4) ~/ bitrate) return minimumBytes + cap;
    final estimate = (duration * bitrate + 7) ~/ 8;
    return minimumBytes + math.min(estimate * 2, cap);
  }

  Future<void> requireStorage([int bytes = minimumBytes]) async {
    if (!Platform.isAndroid) return;
    final available = await _media.invokeMethod<int>('renderFreeBytes');
    if (available == null || available < bytes) {
      throw const FormatException(
        'Free more device storage before rendering this project.',
      );
    }
  }

  void check() {
    if (_cancelled) throw RenderCancelled();
  }

  void report(String label, double fraction, {bool cancellable = true}) {
    if (_cancelled || !fraction.isFinite) return;
    final next = fraction.clamp(value.fraction, 1.0);
    if (label != value.stage ||
        next - value.fraction >= .004 ||
        (next == 1 && value.fraction != 1) ||
        cancellable != value.cancellable) {
      value = (stage: label, fraction: next, cancellable: cancellable);
    }
  }

  Future<void> cancel() async {
    if (_cancelled || !value.cancellable) return;
    _cancelled = true;
    value = (
      stage: 'Stopping render...',
      fraction: value.fraction,
      cancellable: false,
    );
    await _cancelSession(_session);
  }

  Future<void> _cancelSession(FFmpegSession? session) async {
    try {
      await session?.cancel();
    } catch (_) {
      // Native completion still has to finish before temporary files can be removed.
    }
  }

  Future<FFmpegSession> encode(
    List<String> args,
    String stage,
    double start,
    double end,
    int durationMs,
  ) async {
    check();
    await requireStorage();
    check();
    report(stage, start);
    final stopwatch = Stopwatch()..start();
    final completed = Completer<FFmpegSession>();
    final session = await FFmpegKit.executeWithArgumentsAsync(
      args,
      (result) {
        if (!completed.isCompleted) completed.complete(result);
      },
      null,
      (stats) {
        if (!completed.isCompleted && durationMs > 0) {
          final portion = (stats.getTime() / durationMs).clamp(0.0, 1.0);
          report(stage, start + (end - start) * portion);
        }
      },
    );
    _session = session;
    try {
      if (_cancelled) await _cancelSession(session);
      final result = await completed.future;
      check();
      report(stage, end);
      return result;
    } finally {
      _session = null;
      if (kDebugMode) {
        debugPrint('CutPro render: $stage | ${stopwatch.elapsedMilliseconds} ms');
      }
    }
  }
}
