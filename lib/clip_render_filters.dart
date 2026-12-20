import 'dart:math' as math;

import 'audio_mix.dart';
import 'clip_animation.dart';
import 'editor_models.dart';
import 'motion_path.dart';
import 'video_timeline.dart';
import 'transition_overlap.dart';

typedef ClipDip = ({int durationMs, String color});

class ClipRenderFilters {
  const ClipRenderFilters(this.span, {this.incoming, this.outgoing});

  factory ClipRenderFilters.forTimeline(
    EditorProjectState project,
    VideoTimeline timeline,
    int index,
  ) {
    final spans = timeline.spans;
    final current = spans[index];
    return ClipRenderFilters(
      current,
      incoming: index == 0
          ? null
          : atCut(spans[index - 1].clip, current.clip, project.fps),
      outgoing: index + 1 == spans.length
          ? null
          : atCut(current.clip, spans[index + 1].clip, project.fps),
    );
  }

  static List<String> get transitionNames => [
    'None',
    ...TransitionOverlap.presets.keys,
    'Dip to black',
    'Dip to white',
  ];
  final VideoTimelineSpan span;
  final ClipDip? incoming;
  final ClipDip? outgoing;
  VideoClipSegment get clip => span.clip;
  int get durationMs => span.endMs - span.startMs;
  ClipAnimation get animation => ClipAnimation(clip, span.startMs);

  static String? transitionColor(String name) => switch (name) {
    'Fade' || 'Dip to black' => 'black',
    'Dip to white' => 'white',
    _ => null,
  };

  static ClipDip? atCut(
    VideoClipSegment before,
    VideoClipSegment after,
    int fps,
  ) {
    final color = transitionColor(after.transitionIn);
    if (color == null || fps <= 0) return null;
    final durationMs = math.min(
      after.transitionDurationMs ~/ 2,
      math.min(before.effectiveDurationMs ~/ 2, after.effectiveDurationMs ~/ 2),
    );
    return durationMs >= (1000 / fps).ceil()
        ? (durationMs: durationMs, color: color)
        : null;
  }

  bool get hasCrop => [
    clip.cropLeft,
    clip.cropTop,
    clip.cropRight,
    clip.cropBottom,
  ].any((edge) => edge != 0);

  bool get validCrop {
    final edges = [
      clip.cropLeft,
      clip.cropTop,
      clip.cropRight,
      clip.cropBottom,
    ];
    return edges.every((edge) => edge.isFinite && edge >= 0 && edge < 1) &&
        clip.cropLeft + clip.cropRight <= .8 &&
        clip.cropTop + clip.cropBottom <= .8;
  }

  String graph({
    required int w,
    required int h,
    required int fps,
    required String background,
    String? colorFilter,
    List<String> finishingFilters = const [],
  }) {
    final c = clip;
    final seconds = durationMs / 1000;
    final animated = c.keyframes.any(
      (point) => const [
        null,
        'x',
        'y',
        'scale',
        'rotation',
        'opacity',
      ].contains(point.property),
    );
    // The common template zoom needs only a separable resize. Rotation or
    // animated position and opacity still use the full affine compositor.
    final scaledByFrame = animated && c.rotationDeg == 0 &&
        c.keyframes.every((point) => point.property == 'scale');
    // Imported from the latest project ZIP: static Gaussian blur commutes
    // with frame-cadence conversion, so avoid re-blurring duplicated frames.
    // Preserve the original order when animation or additional filters matter.
    final blurBeforeCadence = colorFilter == null &&
        !animation.has('saturation') && !animation.has('hue') &&
        !animation.has('lightness') && !animation.has('contrast') &&
        !animation.has('vignette') && finishingFilters.length == 1 &&
        finishingFilters.single.startsWith('gblur=');
    final filters = [
      if (c.smartReframe.isNotEmpty) ...[
        'setpts=PTS-STARTPTS',
        MotionPath(
          c.smartReframe,
        ).reframeFilter(w / h, c.isFrozen ? span.frozenFrame : c.sourceStartMs),
      ],
      if (hasCrop)
        "crop=w='max(2,trunc(iw*${1 - c.cropLeft - c.cropRight}/2)*2)':"
            "h='max(2,trunc(ih*${1 - c.cropTop - c.cropBottom}/2)*2)':"
            "x='trunc(iw*${c.cropLeft}/2)*2':y='trunc(ih*${c.cropTop}/2)*2'",
      'scale=$w:$h:force_original_aspect_ratio=decrease:force_divisible_by=2',
      'pad=$w:$h:(ow-iw)/2:(oh-ih)/2:color=0x$background',
      'setsar=1',
      if (c.isFrozen) ...[
        'trim=end_frame=1',
        'setpts=PTS-STARTPTS',
        'tpad=stop_mode=clone:stop_duration=$seconds',
      ] else ...[
        if (c.isReversed) 'reverse',
        c.speedPoints.isEmpty
            ? 'setpts=(PTS-STARTPTS)/${c.speed}'
            : c.speedCurve.videoFilter(c.rawDurationMs),
      ],
      if (blurBeforeCadence) finishingFilters.single,
      'fps=$fps',
      if (animation.has('saturation') || animation.has('hue'))
        "hue=s='${animation.expression('saturation', 't')}':h='${animation.expression('hue', 't')}'",
      if (animation.has('lightness') || animation.has('contrast'))
        "eq=brightness='${animation.expression('lightness', 't')}':contrast='${animation.expression('contrast', 't')}':eval=frame",
      if (animation.has('vignette'))
        "vignette=angle='${animation.expression('vignette', 't')}':eval=frame:dither=0",
      ?colorFilter,
      if (!blurBeforeCadence) ...finishingFilters,
      if (!animated)
        'scale=${math.max(2, (w * c.scale / 2).round() * 2)}:${math.max(2, (h * c.scale / 2).round() * 2)}',
      'format=rgba',
      if (c.flipHorizontal) 'hflip',
      if (c.flipVertical) 'vflip',
    ];
    final affine = animated && !scaledByFrame;
    if (affine) {
      filters.add(_animatedTransform());
    } else {
      final angle = (c.rotationDeg % 360) * math.pi / 180;
      if (angle != 0) {
        filters.add(
          'rotate=$angle:ow=ceil(rotw($angle)/2)*2:oh=ceil(roth($angle)/2)*2:c=none',
        );
      }
      filters.add('colorchannelmixer=aa=${c.opacity}');
      if (scaledByFrame) filters.add(_scaleByFrame());
    }
    final dx = affine ? 0 : c.posX * w * .45;
    final dy = affine ? 0 : c.posY * h * .45;
    final after = [
      'format=yuv420p',
      if (incoming case final dip?)
        'fade=t=in:d=${dip.durationMs / 1000}:color=${dip.color}',
      if (outgoing case final dip?)
        'fade=t=out:st=${(durationMs - dip.durationMs) / 1000}:d=${dip.durationMs / 1000}:color=${dip.color}',
    ];
    return 'color=c=0x$background:s=${w}x$h:r=$fps:d=$seconds[base];'
        '[0:v:0]${filters.join(',')}[layer];'
        '[base][layer]overlay=x=(W-w)/2+($dx):y=(H-h)/2+($dy):shortest=1:format=auto,${after.join(',')}[v]';
  }

  String _scaleByFrame() {
    final scale = animation.expression('scale', 't');
    return "scale=w='max(2,trunc(iw*($scale)/2)*2)':"
        "h='max(2,trunc(ih*($scale)/2)*2)':flags=bilinear:eval=frame";
  }

  String _animatedTransform() {
    final x = animation.expression('x', 'T');
    final y = animation.expression('y', 'T');
    final scale = animation.expression('scale', 'T');
    final angle = '(${animation.expression('rotation', 'T')})*PI/180';
    final opacity = animation.expression('opacity', 'T');
    final setup =
        'st(0,X-(W-1)/2-W*0.45*($x));'
        'st(1,Y-(H-1)/2-H*0.45*($y));st(2,$angle);st(3,$scale);'
        'st(4,(cos(ld(2))*ld(0)+sin(ld(2))*ld(1))/ld(3)+(W-1)/2);'
        'st(5,(-sin(ld(2))*ld(0)+cos(ld(2))*ld(1))/ld(3)+(H-1)/2);';
    String rgb(String name) => "$name='$setup$name(ld(4),ld(5))'";
    return "geq=${rgb('r')}:${rgb('g')}:${rgb('b')}:"
        "a='${setup}if(between(ld(4),-0.01,W-0.99)*between(ld(5),-0.01,H-0.99),alpha(ld(4),ld(5))*($opacity),0)'";
  }

  String audioFilter({required bool hasAudio}) {
    final c = clip;
    return [
      if (hasAudio && !c.isFrozen) ...[
        if (c.isReversed) 'areverse',
        c.speedPoints.isEmpty
            ? AudioMixTrack.tempo(c.speed)
            : c.speedCurve.audioFilter(c.rawDurationMs),
        if (!c.isMuted && animation.has('volume'))
          "volume='${animation.expression('volume', 't')}':eval=frame"
        else
          'volume=${c.isMuted ? 0.0 : c.volume.clamp(0.0, 1.0)}',
        'apad=whole_dur=${AudioMixTrack.seconds(durationMs)}',
      ] else
        'anull',
      if (incoming case final dip?) 'afade=t=in:d=${dip.durationMs / 1000}',
      if (outgoing case final dip?)
        'afade=t=out:st=${(durationMs - dip.durationMs) / 1000}:d=${dip.durationMs / 1000}',
    ].join(',');
  }
}
