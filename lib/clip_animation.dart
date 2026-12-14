import 'editor_models.dart';
import 'keyframe_curve.dart';

class ClipAnimation {
  ClipAnimation(this.clip, this.timelineStartMs);

  static const properties = {
    'x': (label: 'Position X', min: -.85, max: .85),
    'y': (label: 'Position Y', min: -.85, max: .85),
    'scale': (label: 'Scale', min: .4, max: 2.5),
    'rotation': (label: 'Rotation', min: -360.0, max: 360.0),
    'opacity': (label: 'Opacity', min: .05, max: 1.0),
    'saturation': (label: 'Clip saturation', min: 0.0, max: 2.0),
    'hue': (label: 'Clip hue', min: -180.0, max: 180.0),
    'lightness': (label: 'Clip lightness', min: -.35, max: .35),
    'contrast': (label: 'Clip contrast', min: .5, max: 2.0),
    'vignette': (label: 'Vignette intensity', min: 0.0, max: .8),
    'volume': (label: 'Clip volume', min: 0.0, max: 1.0),
  };
  static const easing = KeyframeCurve.kinds;

  final VideoClipSegment clip;
  final int timelineStartMs;

  double base(String name) => switch (name) {
    'x' => clip.posX,
    'y' => clip.posY,
    'scale' => clip.scale,
    'rotation' => clip.rotationDeg,
    'opacity' => clip.opacity,
    'volume' => clip.volume.clamp(0.0, 1.0),
    'hue' || 'lightness' || 'vignette' => 0,
    _ => 1,
  };

  bool has(String name) =>
      clip.keyframes.any((point) => point.property == name);

  int localTime(KeyframePoint point) =>
      (point.property == null ? point.timeMs - timelineStartMs : point.timeMs)
          .clamp(0, clip.effectiveDurationMs);

  bool get valid =>
      clip.keyframes.length <= 64 &&
      clip.keyframes.every((point) {
        final property = properties[point.property ?? 'scale'];
        return property != null &&
            point.value.isFinite &&
            point.value >= property.min &&
            point.value <= property.max &&
            KeyframeCurve.validEasing(point);
      });

  String expression(String name, String clock) {
    return KeyframeCurve([
      for (final point in clip.keyframes)
        if ((point.property ?? 'scale') == name)
          point.copyWith(timeMs: localTime(point), property: name),
    ]).expression(name, clock, base(name));
  }
}
