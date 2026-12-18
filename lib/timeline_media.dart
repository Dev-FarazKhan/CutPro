import 'dart:io';
import 'dart:typed_data';

import 'package:ffmpeg_kit_flutter_new/ffmpeg_kit.dart';
import 'package:ffmpeg_kit_flutter_new/return_code.dart';
import 'package:path_provider/path_provider.dart';

import 'audio_mix.dart';
import 'editor_models.dart';
import 'video_timeline.dart';

class TimelineMedia {
  TimelineMedia({Future<Uint8List?> Function(List<String>, String)? generate})
    : _generateOverride = generate;

  static const _maxEntries = 48;
  static const _maxPending = 8;
  final Future<Uint8List?> Function(List<String>, String)? _generateOverride;
  final _cache = <(String, int, int), Future<Uint8List?>>{};
  Future<void> _queue = Future.value();
  bool _disposed = false;

  Future<Uint8List?> thumbnail(VideoTimelineSpan span, {int? timelineMs, bool detailed = false}) {
    final time = span.sourceAt(
      timelineMs ?? span.startMs + span.clip.effectiveDurationMs ~/ 2,
    );
    return _load(
      (span.path, time, detailed ? -2 : -1),
      [
        '-ss',
        AudioMixTrack.seconds(time),
        '-i',
        span.path,
        '-map',
        '0:v:0',
        '-an',
        '-vf',
        detailed ? 'scale=640:640:force_original_aspect_ratio=decrease' : 'scale=160:128:force_original_aspect_ratio=decrease',
        '-frames:v',
        '1',
        '-q:v',
        '5',
      ],
      'jpg',
    );
  }

  Future<Uint8List?> waveform(AudioTrackItem item, int timelineMs) {
    final track = AudioMixTrack(item);
    if (!track.valid) return Future.value(null);
    final length =
        ((timelineMs - item.startMs).clamp(0, item.durationMs) * item.speed)
            .round();
    if (length <= 0) return Future.value(null);
    return _load(
      (item.filePath, track.sourceStartMs, length),
      [
        '-ss',
        AudioMixTrack.seconds(track.sourceStartMs),
        '-t',
        AudioMixTrack.seconds(length),
        '-i',
        item.filePath,
        '-filter_complex',
        '[0:a:0]showwavespic=s=384x32:colors=0xF8A4F5[v]',
        '-map',
        '[v]',
        '-frames:v',
        '1',
        '-threads',
        '1',
      ],
      'png',
    );
  }

  Future<Uint8List?> _load(
    (String, int, int) key,
    List<String> args,
    String extension,
  ) {
    if (_disposed) return Future.value(null);
    final cached = _cache.remove(key);
    if (cached != null) {
      _cache[key] = cached;
      return cached;
    }
    if (_queueDepth >= _maxPending) return Future.value(null);
    if (_cache.length >= _maxEntries) _cache.remove(_cache.keys.first);
    _queueDepth++;
    final next = _queue.then((_) async {
      if (_disposed) return null;
      try {
        final result = await (_generateOverride ?? _generate)(args, extension);
        return _disposed ? null : result;
      } catch (_) {
        // A preview failure must not poison the serialized queue.
        return null;
      }
    });
    _queue = next.then<void>((result) {
      _queueDepth--;
      // Retry transient errors when a thumbnail/waveform is requested again.
      if (result == null && identical(_cache[key], next)) _cache.remove(key);
    });
    _cache[key] = next;
    return next;
  }

  int _queueDepth = 0;

  Future<Uint8List?> _generate(List<String> args, String extension) async {
    if (_disposed) return null;
    Directory? scratch;
    File? target;
    try {
      final root = await getTemporaryDirectory();
      scratch = await root.createTemp('cutpro_lane_');
      target = File('${scratch.path}/preview.$extension');
      final session = await FFmpegKit.executeWithArguments([
        '-y',
        '-hide_banner',
        '-loglevel',
        'error',
        ...args,
        target.path,
      ]);
      if (ReturnCode.isSuccess(await session.getReturnCode()) &&
          await target.exists()) {
        return await target.readAsBytes();
      }
    } catch (_) {
      return null;
    } finally {
      if (target != null) {
        try {
          await target.delete();
        } on FileSystemException {
          /* no output to reclaim */
        }
      }
      if (scratch != null) {
        try {
          await scratch.delete();
        } on FileSystemException {
          /* app cache can reclaim it */
        }
      }
    }
    return null;
  }

  void dispose() {
    _disposed = true;
    _cache.clear();
  }
}
