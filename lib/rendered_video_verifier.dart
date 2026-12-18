import 'dart:math' as math;

class RenderedVideoVerifier {
  static bool matches(
    Map<dynamic, dynamic>? media, {
    required int width,
    required int height,
    required int fps,
    required int timelineMs,
    required int clipCount,
  }) {
    final streams = media?['streams'];
    final format = media?['format'];
    if (streams is! List || format is! Map || timelineMs <= 0 || fps <= 0 ||
        width <= 0 || height <= 0 || clipCount <= 0) {
      return false;
    }

    final videoStreams = streams.whereType<Map>().where((stream) {
      final disposition = stream['disposition'];
      return stream['codec_type'] == 'video' &&
          !(disposition is Map && '${disposition['attached_pic']}' == '1');
    });
    if (videoStreams.length != 1) return false;
    final video = videoStreams.single;
    final audioStreams = streams.whereType<Map>().where(
      (stream) => stream['codec_type'] == 'audio',
    );
    if (audioStreams.length != 1) return false;
    final audio = audioStreams.single;
    if (audio['codec_name'] != 'aac' ||
        (audio['channels'] != null && _number(audio['channels']) != 2) ||
        (audio['sample_rate'] != null && _number(audio['sample_rate']) != 48000) ||
        video['codec_name'] != 'h264' ||
        video['pix_fmt'] != 'yuv420p' ||
        _number(video['width']) != width ||
        _number(video['height']) != height) {
      return false;
    }

    final timelineSeconds = timelineMs / 1000;
    final durationTolerance = 0.25 + clipCount / fps;
    if (!_durationMatches(
      format['duration'],
      timelineSeconds,
      durationTolerance,
    )) {
      return false;
    }
    final videoDuration = video['duration'];
    if (videoDuration != null &&
        videoDuration != 'N/A' &&
        !_durationMatches(videoDuration, timelineSeconds, durationTolerance)) {
      return false;
    }

    // A valid video/container can still contain a truncated soundtrack.
    final audioDuration = audio['duration'];
    if (audioDuration != null &&
        audioDuration != 'N/A' &&
        !_durationMatches(audioDuration, timelineSeconds, durationTolerance + .05)) {
      return false;
    }

    // Concatenation can add small timestamp gaps at segment boundaries.
    final rate =
        _frameRate(video['avg_frame_rate']) ??
        _frameRate(video['r_frame_rate']);
    final rateTolerance = math.max(
      fps * 0.01,
      (clipCount + 1) / timelineSeconds,
    );
    return rate != null && (rate - fps).abs() <= rateTolerance;
  }

  static bool _durationMatches(
    Object? value,
    double expected,
    double tolerance,
  ) {
    final seconds = _number(value);
    return seconds != null &&
        seconds > 0 &&
        (seconds - expected).abs() <= tolerance;
  }

  static double? _number(Object? value) {
    final number = double.tryParse('$value');
    return number != null && number.isFinite ? number : null;
  }

  static double? _frameRate(Object? value) {
    if (value is! String) return null;
    final parts = value.split('/');
    if (parts.length != 2) return null;
    final numerator = _number(parts[0]);
    final denominator = _number(parts[1]);
    if (numerator == null ||
        numerator <= 0 ||
        denominator == null ||
        denominator <= 0) {
      return null;
    }
    return numerator / denominator;
  }
}
