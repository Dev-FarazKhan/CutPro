import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'audio_mix.dart';
import 'editor_models.dart';
import 'person_sequence.dart';
import 'motion_path.dart';
import 'keyframe_curve.dart';
import 'layer_transform_filters.dart';

class VisualLayer {
  const VisualLayer(this.item);

  final OverlayLayerItem item;
  KeyframeCurve get animation => KeyframeCurve(item.keyframes);
  MotionPath get tracked => MotionPath(item.personMotion);
  bool get animatesTransform => animation.animatesTransform || tracked.hasPose;
  double opacityAt(int timelineMs) =>
      animation.at('opacity', timelineMs - item.startMs, item.opacity);
  static const blendModes = {
    'Normal': 'normal',
    'Multiply': 'multiply',
    'Screen': 'screen',
    'Overlay': 'overlay',
    'Darken': 'darken',
    'Lighten': 'lighten',
    'Difference': 'difference',
  };
  static const maskShapes = ['None', 'Circle', 'Diamond', 'Rounded rectangle'];
  String get mask => item.maskShape.isEmpty
      ? (item.circleMask ? 'Circle' : 'None')
      : item.maskShape;
  bool get requiresRender =>
      item.blendMode != 'Normal' ||
      activeMaskAnimation ||
      (item.sequenceDirectory != null &&
          item.sequenceFps > PersonSequence.fps) ||
      item.chromaSimilarity > 0 ||
      (mask != 'None' && (item.feather > 0 || mask != 'Circle'));

  bool get activeMaskAnimation => mask != 'None' && animation.animatesMask;

  bool get valid =>
      [
            item.imagePath,
            item.videoPath,
            item.sequenceDirectory,
            item.emojiOrIcon,
          ].where((value) => value != null && value.isNotEmpty).length ==
          1 &&
      item.startMs >= 0 &&
      item.endMs > item.startMs &&
      (item.sequenceDirectory == null ||
          (item.sequenceFrames >= 2 &&
              PersonSequence.supportedRates.contains(item.sequenceFps) &&
              item.sequenceFrames <=
                  PersonSequence.maximumAt(item.sequenceFps) &&
              item.endMs - item.startMs <=
                  PersonSequence.durationMs(
                    item.sequenceFrames,
                    rate: item.sequenceFps,
                  ))) &&
      MotionPath(item.personMotion).valid &&
      animation.validFor(
        item.endMs - item.startMs,
        KeyframeCurve.overlayProperties,
      ) &&
      blendModes.containsKey(item.blendMode) &&
      item.x.isFinite &&
      item.x.abs() <= 1 &&
      item.y.isFinite &&
      item.y.abs() <= 1 &&
      item.scale.isFinite &&
      item.scale >= .2 &&
      item.scale <= 3 &&
      item.rotationDeg.isFinite &&
      item.opacity.isFinite &&
      item.opacity >= 0 &&
      item.opacity <= 1 &&
      maskShapes.contains(mask) &&
      item.feather.isFinite &&
      item.feather >= 0 &&
      item.feather <= .3 &&
      item.chromaSimilarity.isFinite &&
      item.chromaSimilarity >= 0 &&
      item.chromaSimilarity <= .45 &&
      (item.chromaSimilarity == 0 || item.videoPath != null);

  Rect bounds(Size canvas, {int? timelineMs}) {
    final motion = timelineMs == null
        ? Offset.zero
        : MotionPath(item.personMotion).at(timelineMs - item.startMs);
    final time = (timelineMs ?? item.startMs) - item.startMs;
    final scale = timelineMs == null
        ? item.scale
        : (animation.at('scale', time, item.scale) * tracked.poseAt(time).scale)
              .clamp(.2, 3);
    final side = canvas.shortestSide * .32 * scale;
    final x = timelineMs == null ? item.x : animation.at('x', time, item.x);
    final y = timelineMs == null ? item.y : animation.at('y', time, item.y);
    return Rect.fromCenter(
      center: Offset(
        canvas.width * (1 + (x + motion.dx).clamp(-1, 1)) / 2,
        canvas.height * (1 + (y + motion.dy).clamp(-1, 1)) / 2,
      ),
      width: side,
      height: side,
    );
  }

  double get angle => (item.rotationDeg % 360) * math.pi / 180;
  double angleAt(int ms) =>
      (animation.at('rotation', ms - item.startMs, item.rotationDeg) +
          tracked.poseAt(ms - item.startMs).rotationDeg) *
      math.pi /
      180;

  TextPainter stickerPainter(double side) => TextPainter(
    text: TextSpan(
      text: item.emojiOrIcon,
      style: TextStyle(fontSize: side * .7),
    ),
    textDirection: TextDirection.ltr,
  )..layout(maxWidth: side);

  Future<Uint8List> stickerPng(int side) async {
    final pictureRecorder = ui.PictureRecorder();
    final canvas = Canvas(pictureRecorder);
    final painter = stickerPainter(side.toDouble());
    painter.paint(
      canvas,
      Offset((side - painter.width) / 2, (side - painter.height) / 2),
    );
    painter.dispose();
    final picture = pictureRecorder.endRecording();
    try {
      final image = await picture.toImage(side, side);
      try {
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        if (data == null) throw StateError('PNG encoding failed');
        return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
      } finally {
        image.dispose();
      }
    } finally {
      picture.dispose();
    }
  }

  String? _maskFilter() {
    if (mask == 'None') return null;
    final size = animation.expression('maskSize', 'T', 1);
    final x = 'abs(X-W*(.5+${animation.expression('maskX', 'T', 0)}/2))';
    final y = 'abs(Y-H*(.5+${animation.expression('maskY', 'T', 0)}/2))';
    final distance = switch (mask) {
      'Circle' => 'hypot($x,$y)-W*($size)/2',
      'Diamond' => '$x+$y-W*($size)/2',
      'Rounded rectangle' =>
        'hypot(max($x-W*($size)*0.34,0),max($y-H*($size)*0.34,0))-W*($size)*0.16',
      _ => null,
    };
    if (distance == null) return null;
    final feather = animation.expression('feather', 'T', item.feather);
    final multiplier = !animation.has('feather') && item.feather == 0
        ? 'lte($distance,0)'
        : 'if(lte($feather,0),lte($distance,0),clip(-($distance)/(W*max($feather,0.000001)),0,1))';
    return "geq=r='r(X,Y)':g='g(X,Y)':b='b(X,Y)':a='alpha(X,Y)*$multiplier'";
  }

  String filter({
    required int input,
    required String previous,
    required int width,
    required int height,
    required int timelineMs,
    int fps = 30,
  }) {
    final side = math.max(
      2,
      (bounds(Size(width.toDouble(), height.toDouble())).width / 2).round() * 2,
    );
    final start = AudioMixTrack.seconds(item.startMs);
    final end = AudioMixTrack.seconds(math.min(timelineMs, item.endMs));
    final motion = MotionPath(item.personMotion);
    String displacement(double base, int size, {required bool horizontal}) {
      if (item.personMotion.isEmpty && item.keyframes.isEmpty) {
        return (size * base / 2).toString();
      }
      final clock = '(t-$start)';
      final value = motion.expression(clock, horizontal: horizontal);
      final coordinate = animation.expression(
        horizontal ? 'x' : 'y',
        clock,
        base,
      );
      return '$size*clip(($coordinate)+($value),-1,1)/2';
    }

    final dx = displacement(item.x, width, horizontal: true);
    final dy = displacement(item.y, height, horizontal: false);
    final layers = [
      'scale=$side:$side:force_original_aspect_ratio=decrease',
      if (item.chromaSimilarity > 0)
        'chromakey=0x00FF00:similarity=${item.chromaSimilarity}:blend=0.07',
      'format=rgba',
      'pad=$side:$side:(ow-iw)/2:(oh-ih)/2:color=black@0',
      'setsar=1',
      if (activeMaskAnimation ||
          animatesTransform ||
          animation.animatesOpacity)
        'setpts=PTS-STARTPTS',
      ?_maskFilter(),
      if (animatesTransform)
        ...animatedLayerTransform(
          animation,
          width: side,
          height: side,
          baseScale: item.scale,
          baseRotation: item.rotationDeg,
          minimumScale: .2,
          maximumScale: 3,
          motion: tracked,
        )
      else if (angle != 0)
        'rotate=$angle:ow=ceil(rotw($angle)/2)*2:oh=ceil(roth($angle)/2)*2:c=none',
      if (animation.animatesOpacity)
        "geq=r='r(X,Y)':g='g(X,Y)':b='b(X,Y)':a='alpha(X,Y)*(${animation.expression('opacity', 'T', item.opacity)})'"
      else
        'colorchannelmixer=aa=${item.opacity}',
      'setpts=PTS-STARTPTS+$start/TB',
    ];
    final endMode = item.videoPath == null && item.sequenceDirectory == null
        ? 'repeat:repeatlast=1'
        : 'pass:repeatlast=0';
    final overlay =
        "overlay=x='(W-w)/2+($dx)':y='(H-h)/2+($dy)':"
        "format=auto:eof_action=$endMode:enable='gte(t,$start)*lt(t,$end)'";
    final visual = '[$input:v:0]${layers.join(",")}[visual$input];';
    if (item.blendMode == 'Normal') {
      return '$visual[$previous][visual$input]$overlay[video$input]';
    }
    final duration = AudioMixTrack.seconds(timelineMs);
    final blend = blendModes[item.blendMode];
    return '${visual}color=black@0:s=${width}x$height:r=$fps:d=$duration,format=rgba[transparent$input];'
        '[transparent$input][visual$input]$overlay,format=gbrap,split[placed$input][alphaSource$input];'
        '[alphaSource$input]alphaextract[alpha$input];'
        '[placed$input]format=gbrp[blendColor$input];'
        '[$previous]format=gbrp,split[blendBase$input][mergeBase$input];'
        '[blendBase$input][blendColor$input]blend=all_mode=$blend:shortest=1[blendResult$input];'
        '[blendResult$input][alpha$input]alphamerge=shortest=1[maskedBlend$input];'
        '[mergeBase$input][maskedBlend$input]overlay=format=auto:shortest=1[video$input]';
  }
}
