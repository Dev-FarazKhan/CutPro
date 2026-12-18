import 'dart:math' as math;

import 'editor_models.dart';
import 'neural_denoise.dart';
import 'motion_path.dart';
import 'keyframe_curve.dart';

class AudioMixTrack {
  const AudioMixTrack(this.item);

  final AudioTrackItem item;

  int get sourceStartMs => item.sourceStartMs ?? 0;
  int get fadeInMs => item.fadeInMs.clamp(0, item.durationMs);
  int get fadeOutMs => item.fadeOutMs.clamp(0, item.durationMs - fadeInMs);
  int get fadeOutStartMs => item.durationMs - fadeOutMs;
  MotionPath get _volumePath => MotionPath([
    if (item.volumeKeyframes.isEmpty || item.volumeKeyframes.first.timeMs > 0)
      MotionPoint(0, item.volume, 0),
    ...item.volumeKeyframes,
  ]);

  KeyframeCurve get animation => KeyframeCurve(item.automation);

  bool get hasSignal =>
      !item.isMuted &&
      (item.volume > 0 ||
          item.volumeKeyframes.any((point) => point.x > 0) ||
          item.automation.any(
            (point) => point.property == 'volume' && point.value > 0,
          ));

  double volumeAt(int timelineMs) {
    final time = timelineMs - item.startMs;
    return animation.has('volume')
        ? animation.at('volume', time, item.volume)
        : _volumePath.at(time).dx;
  }

  bool get valid =>
      item.filePath.isNotEmpty &&
      item.startMs >= 0 &&
      item.durationMs > 0 &&
      sourceStartMs >= 0 &&
      (!item.isExtracted || item.sourceStartMs != null) &&
      item.volume.isFinite &&
      item.volume >= 0 &&
      item.volume <= 1 &&
      item.speed.isFinite &&
      item.speed >= .25 &&
      item.speed <= 4 &&
      [
        item.bassDb,
        item.trebleDb,
        item.compression,
        item.noiseReduction,
        item.neuralDenoise,
      ].every((v) => v.isFinite) &&
      item.bassDb.abs() <= 12 &&
      item.trebleDb.abs() <= 12 &&
      item.compression >= 0 &&
      item.compression <= 1 &&
      item.noiseReduction >= 0 &&
      item.noiseReduction <= 1 &&
      item.neuralDenoise >= 0 &&
      item.neuralDenoise <= 1 &&
      _volumePath.valid &&
      animation.validFor(item.durationMs, KeyframeCurve.audioProperties) &&
      item.volumeKeyframes.every(
        (point) =>
            point.timeMs <= item.durationMs && point.x >= 0 && point.x <= 1,
      );

  bool get processed =>
      item.bassDb != 0 ||
      item.trebleDb != 0 ||
      item.compression != 0 ||
      item.noiseReduction != 0 ||
      item.neuralDenoise != 0 ||
      item.duckUnderSource ||
      animation.has('pan');

  bool activeAt(int timeMs) =>
      valid &&
      hasSignal &&
      timeMs >= item.startMs &&
      timeMs < item.startMs + item.durationMs;

  int sourceAt(int timeMs) =>
      sourceStartMs +
      ((timeMs - item.startMs).clamp(0, item.durationMs) * item.speed).round();

  double gainAt(int timeMs) {
    final elapsed = timeMs - item.startMs;
    if (!activeAt(timeMs)) return 0;
    final fadeIn = fadeInMs == 0 ? 1.0 : math.min(1.0, elapsed / fadeInMs);
    final fadeOut = fadeOutMs == 0
        ? 1.0
        : math.min(1.0, (item.durationMs - elapsed) / fadeOutMs);
    return volumeAt(timeMs) * fadeIn * fadeOut;
  }

  String ffmpegFilter(
    int input,
    int timelineMs, {
    String? duckKey,
    String? neuralModel,
  }) {
    final length = math.min(item.durationMs, timelineMs - item.startMs);
    final processing = [
      if (item.neuralDenoise > 0)
        NeuralDenoise.filter(neuralModel, item.neuralDenoise),
      if (item.noiseReduction > 0)
        'afftdn=nr=${item.noiseReduction * 28 + 1}:tn=1',
      if (item.bassDb != 0) 'bass=f=150:g=${item.bassDb}',
      if (item.trebleDb != 0) 'treble=f=4000:g=${item.trebleDb}',
      if (item.compression > 0)
        'acompressor=threshold=0.125:ratio=${1 + item.compression * 7}:attack=20:release=220',
    ];
    final output = duckKey == null ? 'music$input' : 'duckable$input';
    final volume = animation.has('volume')
        ? "volume='${animation.expression('volume', 't', item.volume)}':eval=frame"
        : item.volumeKeyframes.isEmpty
        ? 'volume=${item.volume}'
        : "volume='${_volumePath.expression('t', horizontal: true)}':eval=frame";
    final balance = animation.expression('pan', 't', 0);
    final stereo = animation.has('pan')
        ? ",aeval=exprs='val(0)*(1-max($balance,0))|val(1)*(1+min($balance,0))':channel_layout=stereo"
        : '';
    return '[$input:a:0]${tempo(item.speed)},aresample=48000,'
        'aformat=channel_layouts=stereo,atrim=duration=${seconds(length)},'
        'asetpts=PTS-STARTPTS,'
        '${processing.isEmpty ? "" : "${processing.join(',')},"}$volume$stereo'
        '${fadeInMs > 0 ? ",afade=t=in:d=${seconds(fadeInMs)}" : ""}'
        '${fadeOutMs > 0 ? ",afade=t=out:st=${seconds(fadeOutStartMs)}:d=${seconds(fadeOutMs)}" : ""}'
        ',adelay=${item.startMs}:all=1[$output]'
        '${duckKey == null ? "" : ";[$output][$duckKey]sidechaincompress=threshold=0.07:ratio=8:attack=20:release=300[music$input]"}';
  }

  static List<String> filterGraph(
    List<AudioMixTrack> tracks,
    int durationMs, {
    String? neuralModel,
  }) {
    final ducking = [
      for (final (i, track) in tracks.indexed)
        if (track.item.duckUnderSource) i + 1,
    ];
    final filters = [
      if (ducking.isEmpty)
        '[0:a:0]asetpts=PTS-STARTPTS[baseaudio]'
      else
        '[0:a:0]asetpts=PTS-STARTPTS,asplit=${ducking.length + 1}'
            '[baseaudio]${ducking.map((i) => '[key$i]').join()}',
    ];
    final inputs = StringBuffer('[baseaudio]');
    for (final (i, track) in tracks.indexed) {
      final input = i + 1;
      filters.add(
        track.ffmpegFilter(
          input,
          durationMs,
          duckKey: track.item.duckUnderSource ? 'key$input' : null,
          neuralModel: neuralModel,
        ),
      );
      inputs.write('[music$input]');
    }
    filters.add(
      // Preserve ordinary gains but catch peaks when several tracks overlap.
      // Delay compensation keeps the processing aligned with video and captions.
      '${inputs}amix=inputs=${tracks.length + 1}:duration=first:normalize=0,'
          'alimiter=limit=0.95:level=0:latency=1[mix]',
    );
    return filters;
  }

  static String seconds(int ms) => (ms / 1000).toStringAsFixed(6);

  static String tempo(double speed) {
    if (!speed.isFinite || speed <= 0) {
      throw ArgumentError.value(speed, 'speed', 'Must be finite and positive');
    }
    final filters = <String>[];
    while (speed > 2) {
      filters.add('atempo=2');
      speed /= 2;
    }
    while (speed < .5) {
      filters.add('atempo=0.5');
      speed *= 2;
    }
    return [...filters, 'atempo=$speed'].join(',');
  }
}
