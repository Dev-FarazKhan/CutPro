import 'dart:math' as math;
import 'dart:typed_data';

import 'motion_path.dart';

typedef _Pose = ({int scale, int rotation});
typedef _Match = ({int x, int y, _Pose pose, double score});

/// Tracks a fixed texture using normalized correlation. A small pose bank
/// estimates in-plane scale and rotation without learning from occluders.
class ObjectTracker {
  ObjectTracker(
    this.width,
    this.height,
    Uint8List first,
    int x,
    int y,
    int radius,
  ) : radius = radius.clamp(4, math.min(width, height) ~/ 4) {
    if (width < 20 || height < 20 || first.length != width * height) {
      throw const FormatException('Invalid tracking frame.');
    }
    _x = x.clamp(this.radius, width - this.radius - 1);
    _y = y.clamp(this.radius, height - this.radius - 1);
    for (var dy = -this.radius; dy <= this.radius; dy += 2) {
      for (var dx = -this.radius; dx <= this.radius; dx += 2) {
        if (dx * dx + dy * dy > this.radius * this.radius) continue;
        _samples.add((dx: dx, dy: dy));
        _template.add(first[(_y + dy) * width + _x + dx].toDouble());
      }
    }
    final mean = _template.reduce((a, b) => a + b) / _template.length;
    for (var i = 0; i < _template.length; i++) {
      _template[i] -= mean;
      _energy += _template[i] * _template[i];
    }
    if (_energy / _template.length < 100) {
      throw const FormatException(
        'The selection needs a textured edge or logo.',
      );
    }
  }

  final int width, height, radius;
  final _samples = <({int dx, int dy})>[];
  final _template = <double>[];
  final _offsetCache = <_Pose, ({Int32List offsets, int margin})>{};
  late int _x, _y;
  _Pose _pose = (scale: 100, rotation: 0);
  double _energy = 0;
  int _misses = 0;
  int _vx = 0, _vy = 0;

  MotionPoint position(int ms) => MotionPoint(
    ms,
    2 * (_x + .5) / width - 1,
    2 * (_y + .5) / height - 1,
    scale: _pose.scale / 100,
    rotationDeg: _pose.rotation.toDouble(),
  );

  ({Int32List offsets, int margin}) _offsets(_Pose pose) =>
      _offsetCache.putIfAbsent(pose, () {
        final angle = pose.rotation * math.pi / 180;
        final scale = pose.scale / 100;
        final cosAngle = math.cos(angle) * scale;
        final sinAngle = math.sin(angle) * scale;
        var margin = 0;
        final offsets = Int32List(_samples.length);
        for (final (index, sample) in _samples.indexed) {
          final x = (cosAngle * sample.dx - sinAngle * sample.dy).round();
          final y = (sinAngle * sample.dx + cosAngle * sample.dy).round();
          margin = math.max(margin, math.max(x.abs(), y.abs()));
          offsets[index] = y * width + x;
        }
        return (offsets: offsets, margin: margin);
      });

  double _score(Uint8List frame, int center, Int32List offsets) {
    var sum = 0;
    var squared = 0;
    var covariance = 0.0;
    for (var i = 0; i < offsets.length; i++) {
      final value = frame[center + offsets[i]];
      sum += value;
      squared += value * value;
      covariance += _template[i] * value;
    }
    final variance = squared - sum * sum / offsets.length;
    return variance <= 0 ? -1 : covariance / math.sqrt(_energy * variance);
  }

  MotionPoint? update(Uint8List frame, int ms) {
    if (frame.length != width * height) {
      throw const FormatException('Invalid tracking frame.');
    }
    final cx = (_x + _vx * (_misses + 1)).clamp(0, width - 1);
    final cy = (_y + _vy * (_misses + 1)).clamp(0, height - 1);
    final distance = (12 + 5 * _misses).clamp(12, 29);
    _Match best = (x: cx, y: cy, pose: _pose, score: -1);
    void search(_Pose pose, int x, int y, int reach, int stride) {
      final template = _offsets(pose);
      final margin = template.margin;
      final cost =
          .0004 * (pose.rotation - _pose.rotation).abs() +
          .0003 * (pose.scale - _pose.scale).abs();
      final minY = math.max(margin, y - reach);
      final maxY = math.min(height - margin - 1, y + reach);
      final minX = math.max(margin, x - reach);
      final maxX = math.min(width - margin - 1, x + reach);
      for (var py = minY; py <= maxY; py += stride) {
        for (var px = minX; px <= maxX; px += stride) {
          final score =
              _score(frame, py * width + px, template.offsets) -
              cost -
              .00015 * ((cx - px).abs() + (cy - py).abs());
          if (score > best.score) {
            best = (x: px, y: py, pose: pose, score: score);
          }
        }
      }
    }

    search(_pose, cx, cy, distance, 1);
    if (best.score < .90) {
      final reach = _misses > 0 ? distance : math.min(distance, 10);
      for (final scale in [-15, 0, 15]) {
        for (final angle in [-18, 0, 18]) {
          if (scale == 0 && angle == 0) continue;
          search(
            (
              scale: (_pose.scale + scale).clamp(55, 175),
              rotation: (_pose.rotation + angle).clamp(-90, 90),
            ),
            cx,
            cy,
            reach,
            2,
          );
        }
      }
    }
    if (best.score < .70 && _misses > 0 && _misses <= 6) {
      // Retain the original template and require higher confidence outside
      // the predicted neighborhood after an occlusion.
      for (final angle in [-24, 0, 24]) {
        search(
          (
            scale: _pose.scale,
            rotation: (_pose.rotation + angle).clamp(-90, 90),
          ),
          width ~/ 2,
          height ~/ 2,
          math.max(width, height),
          3,
        );
      }
    }
    final candidate = best;
    if (candidate.score > .50 && candidate.score < .97) {
      for (final scale in [-8, 0, 8]) {
        for (final angle in [-9, 0, 9]) {
          search(
            (
              scale: (candidate.pose.scale + scale).clamp(55, 175),
              rotation: (candidate.pose.rotation + angle).clamp(-90, 90),
            ),
            candidate.x,
            candidate.y,
            3,
            1,
          );
        }
      }
    }
    if (best.score < (_misses > 0 ? .71 : .63)) {
      _misses++;
      return null;
    }
    _vx = _misses == 0 ? (best.x - _x).clamp(-10, 10) : 0;
    _vy = _misses == 0 ? (best.y - _y).clamp(-10, 10) : 0;
    _misses = 0;
    _x = best.x;
    _y = best.y;
    _pose = best.pose;
    return position(ms);
  }
}
