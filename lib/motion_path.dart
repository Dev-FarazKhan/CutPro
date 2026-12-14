import 'dart:math' as math;
import 'dart:ui';

class MotionPoint {
  const MotionPoint(
    this.timeMs,
    this.x,
    this.y, {
    this.scale = 1,
    this.rotationDeg = 0,
  });

  final int timeMs;
  final double x;
  final double y;
  final double scale, rotationDeg;

  Map<String, Object?> toJson() => {
    'timeMs': timeMs,
    'x': x,
    'y': y,
    if (scale != 1) 'scale': scale,
    if (rotationDeg != 0) 'rotationDeg': rotationDeg,
  };

  factory MotionPoint.fromJson(Map<String, dynamic> json) {
    final time = json['timeMs'];
    final x = json['x'];
    final y = json['y'];
    return MotionPoint(
      time is int ? time : -1,
      x is num ? x.toDouble() : double.nan,
      y is num ? y.toDouble() : double.nan,
      scale: json['scale'] is num ? (json['scale'] as num).toDouble() : 1,
      rotationDeg: json['rotationDeg'] is num
          ? (json['rotationDeg'] as num).toDouble()
          : 0,
    );
  }
}

class MotionPath {
  const MotionPath(this.points);
  static const maximumPoints = 32;

  final List<MotionPoint> points;

  bool get valid {
    if (points.length > maximumPoints) return false;
    var previous = -1;
    for (final point in points) {
      if (point.timeMs <= previous ||
          !point.x.isFinite ||
          !point.y.isFinite ||
          point.x.abs() > 2 ||
          point.y.abs() > 2 ||
          !point.scale.isFinite ||
          point.scale < .3 ||
          point.scale > 3.3 ||
          !point.rotationDeg.isFinite ||
          point.rotationDeg.abs() > 360) {
        return false;
      }
      previous = point.timeMs;
    }
    return true;
  }

  bool get hasPose =>
      points.any((point) => point.scale != 1 || point.rotationDeg != 0);
  double get maximumScale =>
      points.fold<double>(1, (max, point) => math.max(max, point.scale));

  Offset at(int timeMs) {
    final sample = poseAt(timeMs);
    return Offset(sample.x, sample.y);
  }

  MotionPoint poseAt(int timeMs) {
    if (points.isEmpty) return MotionPoint(timeMs, 0, 0);
    var before = points.first;
    if (timeMs <= before.timeMs) return before;
    for (final after in points.skip(1)) {
      if (timeMs <= after.timeMs) {
        final fraction =
            (timeMs - before.timeMs) / (after.timeMs - before.timeMs);
        double lerp(double from, double to) => from + (to - from) * fraction;
        return MotionPoint(
          timeMs,
          lerp(before.x, after.x),
          lerp(before.y, after.y),
          scale: lerp(before.scale, after.scale),
          rotationDeg: lerp(before.rotationDeg, after.rotationDeg),
        );
      }
      before = after;
    }
    return before;
  }

  String expression(String seconds, {required bool horizontal}) =>
      _expression(seconds, (point) => horizontal ? point.x : point.y, '0');
  String scaleExpression(String seconds) =>
      _expression(seconds, (point) => point.scale, '1');
  String rotationExpression(String seconds) =>
      _expression(seconds, (point) => point.rotationDeg, '0');

  String _expression(
    String seconds,
    double Function(MotionPoint) coordinate,
    String fallback,
  ) {
    if (points.isEmpty) return fallback;
    var result = coordinate(points.last).toStringAsFixed(6);
    for (var index = points.length - 2; index >= 0; index--) {
      final before = points[index];
      final after = points[index + 1];
      final end = (after.timeMs / 1000).toStringAsFixed(3);
      final start = (before.timeMs / 1000).toStringAsFixed(3);
      final duration = ((after.timeMs - before.timeMs) / 1000).toStringAsFixed(
        3,
      );
      final base = coordinate(before).toStringAsFixed(6);
      final change = (coordinate(after) - coordinate(before)).toStringAsFixed(
        6,
      );
      result =
          'if(lt($seconds,$end),$base+($change)*clip(($seconds-$start)/$duration,0,1),$result)';
    }
    return result;
  }

  String reframeFilter(double aspectRatio, int sourceStartMs) {
    final clock = '(t+${sourceStartMs / 1000})';
    final x = expression(clock, horizontal: true);
    final y = expression(clock, horizontal: false);
    return "crop=w='max(2,trunc(min(iw,ih*$aspectRatio)/2)*2)':"
        "h='max(2,trunc(min(ih,iw/$aspectRatio)/2)*2)':"
        "x='clip(iw*(1+($x))/2-ow/2,0,iw-ow)':"
        "y='clip(ih*(1+($y))/2-oh/2,0,ih-oh)'";
  }
}

/// Suppresses frame-to-frame mask jitter and keeps the stored render graph small.
List<MotionPoint> smoothPersonPath(List<MotionPoint> observations) {
  if (observations.length < 2) return const [];
  final samples = <MotionPoint>[];
  var smoothed = Offset(observations.first.x, observations.first.y);
  var scale = observations.first.scale;
  var rotation = observations.first.rotationDeg;
  for (final (index, point) in observations.indexed) {
    final position = Offset(point.x, point.y);
    final gap = index == 0 ? 0 : point.timeMs - observations[index - 1].timeMs;
    final confidence = (gap / 380).clamp(.35, 1).toDouble();
    smoothed = Offset.lerp(smoothed, position, confidence)!;
    scale += (point.scale - scale) * confidence;
    rotation += (point.rotationDeg - rotation) * confidence;
    samples.add(
      MotionPoint(
        point.timeMs,
        smoothed.dx,
        smoothed.dy,
        scale: scale,
        rotationDeg: rotation,
      ),
    );
  }
  final count = math.min(samples.length, MotionPath.maximumPoints - 2);
  return [
    for (var i = 0; i < count; i++)
      samples[(i * (samples.length - 1) / (count - 1)).round()],
  ];
}
