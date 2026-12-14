import 'dart:math' as math;

import 'keyframe_curve.dart';
import 'motion_path.dart';

/// Keeps the filtered output centered in a stable transparent canvas even
/// though its content size and angle change from one frame to the next.
List<String> animatedLayerTransform(
  KeyframeCurve animation, {
  required int width,
  required int height,
  required double baseScale,
  required double baseRotation,
  double minimumScale = .1,
  double maximumScale = 5,
  MotionPath motion = const MotionPath([]),
}) {
  final scale = animation.expression('scale', 'T', baseScale);
  final angle = animation.expression('rotation', 'T', baseRotation);
  final trackedScale = motion.scaleExpression('T');
  final trackedAngle = motion.rotationExpression('T');
  final largest =
      (animation.maximum('scale', baseScale) * motion.maximumScale).clamp(
        minimumScale,
        maximumScale,
      ) /
      baseScale;
  final diagonal = math.sqrt(width * width + height * height);
  final side = ((diagonal * math.max(1, largest) + 4) / 2).ceil() * 2;
  final setup =
      'st(0,X-(W-1)/2);st(1,Y-(H-1)/2);'
      'st(2,(($angle)+($trackedAngle))*PI/180);'
      'st(3,clip(($scale)*($trackedScale),$minimumScale,$maximumScale)/$baseScale);'
      'st(4,(cos(ld(2))*ld(0)+sin(ld(2))*ld(1))/ld(3)+(W-1)/2);'
      'st(5,(-sin(ld(2))*ld(0)+cos(ld(2))*ld(1))/ld(3)+(H-1)/2);';
  String sample(String channel) => "$channel='$setup$channel(ld(4),ld(5))'";
  return [
    'pad=$side:$side:(ow-iw)/2:(oh-ih)/2:color=black@0',
    "geq=${sample('r')}:${sample('g')}:${sample('b')}:"
        "a='${setup}if(between(ld(4),0,W-1)*between(ld(5),0,H-1),alpha(ld(4),ld(5)),0)'",
  ];
}
