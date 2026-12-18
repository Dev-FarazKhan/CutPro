import 'dart:math' as math;

class SpeedPoint {
  const SpeedPoint(this.progress, this.rate);
  final double progress;
  final double rate;

  Map<String, double> toJson() => {'progress': progress, 'rate': rate};
  factory SpeedPoint.fromJson(Map<String, dynamic> data) {
    return SpeedPoint(
      data['progress'] is num ? (data['progress'] as num).toDouble() : -1,
      data['rate'] is num ? (data['rate'] as num).toDouble() : 0,
    );
  }
}

/// Speed is linear between points in source time. Its integral maps the
/// timeline, and its inverse is used when scrubbing the source.
class SpeedCurve {
  const SpeedCurve(this.points);

  static const minRate = .25;
  static const maxRate = 4.0;
  static const maxEditablePoints = 12;
  static const maxPoints = maxEditablePoints + 2;
  final List<SpeedPoint> points;

  bool get valid {
    if (points.isEmpty) return true;
    if (points.length < 2 ||
        points.length > maxPoints ||
        points.first.progress != 0 ||
        points.last.progress != 1) {
      return false;
    }
    var previous = -1.0;
    for (final p in points) {
      if (!p.progress.isFinite ||
          p.progress <= previous ||
          !p.rate.isFinite ||
          p.rate < minRate ||
          p.rate > maxRate) {
        return false;
      }
      previous = p.progress;
    }
    return true;
  }

  double rateAt(double progress) {
    if (points.isEmpty) return 1;
    for (var i = 1; i < points.length; i++) {
      final from = points[i - 1];
      final to = points[i];
      if (progress <= to.progress) {
        final amount =
            ((progress - from.progress) / (to.progress - from.progress)).clamp(
              0.0,
              1.0,
            );
        return from.rate + (to.rate - from.rate) * amount;
      }
    }
    return points.last.rate;
  }

  double _integral(double startRate, double rate, double slope, double width) =>
      slope.abs() < .000001
      ? width / startRate
      : math.log(rate / startRate) / slope;

  double mappedFraction(double sourceProgress) {
    final progress = sourceProgress.clamp(0.0, 1.0);
    if (points.isEmpty) return progress;
    var result = 0.0;
    for (var i = 1; i < points.length; i++) {
      final from = points[i - 1];
      final to = points[i];
      final width = math.min(progress, to.progress) - from.progress;
      final slope = (to.rate - from.rate) / (to.progress - from.progress);
      result += _integral(from.rate, from.rate + width * slope, slope, width);
      if (progress <= to.progress) break;
    }
    return result;
  }

  double sourceFraction(double mappedFraction) {
    if (points.isEmpty) return mappedFraction.clamp(0.0, 1.0);
    var left = 0.0;
    var right = 1.0;
    for (var iteration = 0; iteration < 24; iteration++) {
      final candidate = (left + right) / 2;
      if (this.mappedFraction(candidate) < mappedFraction) {
        left = candidate;
      } else {
        right = candidate;
      }
    }
    return (left + right) / 2;
  }

  List<SpeedPoint> slice(double start, double end) {
    if (points.isEmpty || !valid || end <= start || (start == 0 && end == 1)) {
      return points;
    }
    final candidates = [
      SpeedPoint(0, rateAt(start)),
      for (final point in points)
        if (point.progress > start && point.progress < end)
          SpeedPoint((point.progress - start) / (end - start), point.rate),
      SpeedPoint(1, rateAt(end)),
    ];
    final result = [candidates.first];
    for (var index = 1; index + 1 < candidates.length; index++) {
      final before = result.last;
      final point = candidates[index];
      final after = candidates[index + 1];
      final expected =
          before.rate +
          (after.rate - before.rate) *
              (point.progress - before.progress) /
              (after.progress - before.progress);
      if ((point.rate - expected).abs() > 1e-9) result.add(point);
    }
    return [...result, candidates.last];
  }

  /// setpts evaluates the same analytic integral as the editor clock.
  String videoFilter(int rawMs) {
    if (rawMs <= 0 || !valid) {
      throw const FormatException('Invalid speed curve or duration.');
    }
    if (points.isEmpty) return 'settb=AVTB,setpts=PTS-STARTPTS';
    final seconds = rawMs / 1000;
    final progress = 'clip((PTS-STARTPTS)*TB/$seconds,0,1)';
    var expression = mappedFraction(1).toString();
    for (var i = points.length - 1; i > 0; i--) {
      final from = points[i - 1];
      final to = points[i];
      final slope = (to.rate - from.rate) / (to.progress - from.progress);
      final dx = '($progress-${from.progress})';
      final time = slope.abs() < .000001
          ? '$dx/${from.rate}'
          : 'log((${from.rate}+$dx*($slope))/${from.rate})/($slope)';
      expression =
          'if(lte($progress,${to.progress}),${mappedFraction(from.progress)}+($time),$expression)';
    }
    return "settb=AVTB,setpts='($expression)*$seconds/TB'";
  }

  /// Rubber Band keeps a single pitch-preserving state for the clip. Fixed
  /// input blocks bound tempo-command latency without restarting the filter.
  String audioFilter(int rawMs) {
    if (rawMs <= 0 || !valid) {
      throw const FormatException('Invalid speed curve or duration.');
    }
    if (points.isEmpty) return 'aresample=48000,asetpts=PTS-STARTPTS';
    const sampleRate = 48000;
    const blockSamples = 512;
    final blockMs = blockSamples * 1000 / sampleRate;
    final stepBlocks = math.max(3, (rawMs / blockMs / 1600).ceil());
    final commands = StringBuffer();
    var initial = points.first.rate;
    var previous = initial;
    for (var block = 0; block * blockMs < rawMs; block += stepBlocks) {
      final from = block * blockMs / rawMs;
      final to = math.min(1.0, (block + stepBlocks) * blockMs / rawMs);
      // The harmonic rate over the block preserves the integral used by
      // video, avoiding systematic drift from always sampling the left edge.
      final rate = (to - from) / (mappedFraction(to) - mappedFraction(from));
      if (block == 0) {
        initial = previous = rate;
      } else if ((rate - previous).abs() > .00001) {
        if (commands.isNotEmpty) commands.write(';');
        final time = block * blockSamples / sampleRate - .000003;
        commands.write(
          '${time.toStringAsFixed(6)} rubberband tempo ${rate.toStringAsFixed(8)}',
        );
        previous = rate;
      }
    }
    return 'aresample=48000,asetpts=PTS-STARTPTS,asetnsamples=n=512:p=0,'
        "${commands.isEmpty ? '' : "asendcmd=c='$commands',"}"
        'rubberband=tempo=$initial:pitch=1:transients=mixed,asetpts=N/SR/TB';
  }
}
