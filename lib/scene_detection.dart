import 'editor_models.dart';

class SceneDetection {
  static const filter = "setpts=PTS-STARTPTS,select='gt(scene,0.35)',showinfo";
  static final _timestamp = RegExp(
    r'\bpts_time:([+-]?(?:\d+(?:\.\d*)?|\.\d+)(?:e[+-]?\d+)?)',
    caseSensitive: false,
  );

  static const silenceFilter =
      'asetpts=PTS-STARTPTS,silencedetect=n=-35dB:d=0.35';
  static final _silence = RegExp(
    r'\bsilence_(?:start|end):\s*([+-]?\d+(?:\.\d+)?(?:e[+-]?\d+)?)',
  );

  static List<int> cutPoints(
    String logs,
    VideoClipSegment clip, {
    bool silence = false,
  }) {
    final times = <int>{};
    for (final line in logs.split('\n')) {
      final tag = silence ? 'silencedetect' : 'showinfo';
      if (!line.contains(tag)) continue;
      final value = double.tryParse(
        (silence ? _silence : _timestamp).firstMatch(line)?[1] ?? '',
      );
      if (value == null ||
          !value.isFinite ||
          value < 0 ||
          value * 1000 >= clip.rawDurationMs) {
        continue;
      }
      times.add(clip.sourceStartMs + (value * 1000).round());
    }
    final ordered = times.toList()..sort();
    final selected = <int>[];
    var previous = clip.sourceStartMs;
    for (final time in ordered) {
      if (time - previous < 200 || clip.sourceEndMs - time < 200) continue;
      selected.add(time);
      previous = time;
    }
    return selected;
  }
}
