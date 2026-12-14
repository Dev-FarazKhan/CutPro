import 'editor_models.dart';

class KeyframeCurve {
  const KeyframeCurve(this.points);

  static const kinds = [
    'Linear',
    'Ease In',
    'Ease Out',
    'Ease In Out',
    'Hold',
    'Custom',
  ];
  final List<KeyframePoint> points;

  static bool validEasing(KeyframePoint point) =>
      kinds.contains(point.curveName) &&
      point.easeA.isFinite &&
      point.easeB.isFinite &&
      point.easeA >= 0 &&
      point.easeB <= 1 &&
      point.easeA <= point.easeB;

  static double eased(KeyframePoint point, double t) {
    final inverse = 1 - t;
    return switch (point.curveName) {
      'Ease In' => t * t,
      'Ease Out' => 1 - inverse * inverse,
      'Ease In Out' => t * t * (3 - 2 * t),
      'Hold' => 0,
      'Custom' =>
        3 * inverse * inverse * t * point.easeA +
            3 * inverse * t * t * point.easeB +
            t * t * t,
      _ => t,
    };
  }

  static String _easeExpression(
    KeyframePoint point,
    String t,
  ) => switch (point.curveName) {
    'Ease In' => 'pow($t,2)',
    'Ease Out' => '(1-pow(1-$t,2))',
    'Ease In Out' => '(pow($t,2)*(3-2*$t))',
    'Hold' => '0',
    'Custom' =>
      '(3*pow(1-$t,2)*$t*${point.easeA}+3*(1-$t)*pow($t,2)*${point.easeB}+pow($t,3))',
    _ => t,
  };

  List<KeyframePoint> _ordered(String property, double base) {
    final unique = <int, KeyframePoint>{
      0: KeyframePoint(id: '', timeMs: 0, value: base, curveName: 'Linear'),
      for (final point in points)
        if (point.property == property) point.timeMs: point,
    };
    final times = unique.keys.toList()..sort();
    return [for (final time in times) unique[time]!];
  }

  double at(String property, int ms, double base) {
    final path = _ordered(property, base);
    for (var index = 1; index < path.length; index++) {
      final before = path[index - 1];
      final point = path[index];
      if (ms < point.timeMs) {
        final fraction = ((ms - before.timeMs) / (point.timeMs - before.timeMs))
            .clamp(0.0, 1.0);
        return before.value +
            (point.value - before.value) * eased(point, fraction);
      }
    }
    return path.last.value;
  }

  bool has(String property) =>
      points.any((point) => point.property == property);

  String expression(String property, String clock, double base) {
    final path = _ordered(property, base);
    var result = path.last.value.toString();
    for (var index = path.length - 1; index > 0; index--) {
      final before = path[index - 1];
      final point = path[index];
      final start = before.timeMs / 1000;
      final end = point.timeMs / 1000;
      final interval = (point.timeMs - before.timeMs) / 1000;
      final t = 'clip(($clock-$start)/$interval,0,1)';
      result =
          'if(lt($clock,$end),${before.value}+(${point.value - before.value})*${_easeExpression(point, t)},$result)';
    }
    return result;
  }

  static const commonProperties = {
    'x': (label: 'Position X', min: -1.0, max: 1.0),
    'y': (label: 'Position Y', min: -1.0, max: 1.0),
    'opacity': (label: 'Opacity', min: 0.0, max: 1.0),
    'rotation': (label: 'Rotation', min: -360.0, max: 360.0),
  };
  static const textProperties = {
    ...commonProperties,
    'scale': (label: 'Scale', min: .1, max: 5.0),
  };
  static const overlayProperties = {
    ...commonProperties,
    'scale': (label: 'Scale', min: .2, max: 3.0),
    'feather': (label: 'Mask feather', min: 0.0, max: .3),
    'maskSize': (label: 'Mask size', min: .25, max: 1.5),
    'maskX': (label: 'Mask center X', min: -.75, max: .75),
    'maskY': (label: 'Mask center Y', min: -.75, max: .75),
  };
  static const audioProperties = {
    'volume': (label: 'Volume', min: 0.0, max: 1.0),
    'pan': (label: 'Stereo balance', min: -1.0, max: 1.0),
  };

  bool validFor(
    int duration,
    Map<String, ({String label, double min, double max})> properties,
  ) =>
      points.length <= 48 &&
      points.every((point) {
        final range = properties[point.property];
        return range != null &&
            point.timeMs >= 0 &&
            point.timeMs <= duration &&
            point.value.isFinite &&
            point.value >= range.min &&
            point.value <= range.max &&
            validEasing(point);
      });

  double maximum(String property, double base) => points
      .where((point) => point.property == property)
      .fold(
        base,
        (largest, point) => point.value > largest ? point.value : largest,
      );

  bool get animatesOpacity => has('opacity');
  bool get animatesTransform => has('rotation') || has('scale');
  bool get animatesMask =>
      has('feather') || has('maskSize') || has('maskX') || has('maskY');
}
