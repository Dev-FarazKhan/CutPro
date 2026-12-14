import 'dart:math' as math;

class TransitionOverlap {
  static const presets = {
    'Cross dissolve': 'fade',
    'Slide Left': 'slideleft',
    'Zoom In': 'zoomin',
    'Wipe Left': 'wipeleft',
    'Blur': 'hblur',
    'Soft slide': 'smoothleft',
    'Circle reveal': 'circleopen',
    'Radial reveal': 'radial',
    'Pixel dissolve': 'pixelize',
    'Diagonal wipe': 'wipetl',
    'Horizontal squeeze': 'squeezeh',
    'Gray dissolve': 'fadegrays',
  };

  static int durationMs(
    String name,
    int requestedMs,
    int beforeMs,
    int afterMs,
    int fps,
  ) {
    if (!presets.containsKey(name) || fps < 1) return 0;
    final maximum = math.min(beforeMs, afterMs) ~/ 2;
    final requested = math.min(requestedMs, maximum);
    final frames = requested * fps ~/ 1000;
    return frames < 2 ? 0 : (frames * 1000 / fps).round();
  }

  static String seconds(int ms) => (ms / 1000).toStringAsFixed(6);

  static String _video(int input, int start, int duration, int fps) =>
      '[$input:v:0]fps=$fps,trim=start=${seconds(start)}:duration=${seconds(duration)},'
      'settb=AVTB,setpts=PTS-STARTPTS,format=yuv444p';

  static String _audio(int input, int start, int duration) =>
      '[$input:a:0]aresample=48000,aformat=channel_layouts=stereo,'
      'atrim=start=${seconds(start)}:duration=${seconds(duration)},asetpts=PTS-STARTPTS,'
      'apad=whole_dur=${seconds(duration)}';

  static String audioBodyFilter(int startMs, int durationMs) =>
      '${_audio(0, startMs, durationMs)}[a]';

  static String audioJoinFilter(int beforeStartMs, int durationMs) =>
      '${_audio(0, beforeStartMs, durationMs)}[soundleft];'
      '${_audio(1, 0, durationMs)}[soundright];'
      '[soundleft][soundright]acrossfade=d=${seconds(durationMs)}:c1=tri:c2=tri[a]';

  static String bodyFilter(int startMs, int durationMs, int fps) =>
      '${_video(0, startMs, durationMs, fps)},format=yuv420p[v];'
      '${audioBodyFilter(startMs, durationMs)}';

  static String joinFilter(
    String name,
    int beforeStartMs,
    int durationMs,
    int fps,
  ) {
    final mode = presets[name];
    if (mode == null || durationMs <= 0) {
      throw ArgumentError('Unsupported overlap');
    }
    final duration = seconds(durationMs);
    return '${_video(0, beforeStartMs, durationMs, fps)}[left];'
        '${_video(1, 0, durationMs, fps)}[right];'
        '[left][right]xfade=transition=$mode:duration=$duration:offset=0,format=yuv420p[v];'
        '${audioJoinFilter(beforeStartMs, durationMs)}';
  }
}
