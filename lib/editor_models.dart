import 'package:flutter/material.dart';
import 'transition_overlap.dart';
import 'motion_path.dart';
import 'speed_curve.dart';

/// Bump this when the saved project format changes.
/// Old files (schema 1, saved by the previous main.dart) are still readable.
const int kProjectSchemaVersion = 9;

// ---------------------------------------------------------------------------
// Safe JSON readers: never crash on missing / wrong-typed / NaN values.
// ---------------------------------------------------------------------------
double _d(Object? v, double def) {
  if (v is num && v.isFinite) return v.toDouble();
  return def;
}

int _i(Object? v, int def) {
  if (v is num && v.isFinite) return v.toInt();
  return def;
}

String _s(Object? v, String def) {
  if (v == null) return def;
  final s = v.toString();
  return s;
}

bool _b(Object? v, bool def) => v is bool ? v : def;

Map<String, dynamic> _map(Object? v) =>
    v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};

List<Map<String, dynamic>> _mapList(Object? v) {
  if (v is! List) return const [];
  return v.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
}

FontWeight _weightFrom(Object? v) {
  final value = _i(v, 700);
  for (final w in FontWeight.values) {
    if (w.value == value) return w;
  }
  return FontWeight.w700;
}

enum TimelineTool {
  edit,
  split,
  trim,
  crop,
  transform,
  speed,
  volume,
  text,
  captions,
  stickers,
  effects,
  filters,
  adjust,
  background,
  transitions,
  mask,
  keyframes,
  audio,
  exportVideo,
}

enum AspectRatioPreset {
  ratio9x16('9:16', 'Reels / Shorts / TikTok', 9 / 16),
  ratio16x9('16:9', 'YouTube / Landscape', 16 / 9),
  ratio1x1('1:1', 'Instagram Square', 1.0),
  ratio4x5('4:5', 'Portrait Feed', 4 / 5),
  ratio4x3('4:3', 'Standard Classic', 4 / 3),
  ratio21x9('21:9', 'Cinematic Ultrawide', 21 / 9);

  const AspectRatioPreset(this.label, this.subtitle, this.ratio);
  final String label;
  final String subtitle;
  final double ratio;
}

class KeyframePoint {
  const KeyframePoint({
    required this.id,
    required this.timeMs,
    required this.value,
    this.curveName = 'Ease In Out',
    this.property,
    this.easeA = .25,
    this.easeB = .75,
  });

  final String id;
  final int timeMs;
  final double value;
  final String curveName;
  final String? property;
  final double easeA;
  final double easeB;

  KeyframePoint copyWith({
    String? id,
    int? timeMs,
    double? value,
    String? curveName,
    String? property,
    double? easeA,
    double? easeB,
  }) {
    return KeyframePoint(
      id: id ?? this.id,
      timeMs: timeMs ?? this.timeMs,
      value: value ?? this.value,
      curveName: curveName ?? this.curveName,
      property: property ?? this.property,
      easeA: easeA ?? this.easeA,
      easeB: easeB ?? this.easeB,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'timeMs': timeMs,
    'value': value,
    'curveName': curveName,
    if (property != null) 'property': property,
    if (curveName == 'Custom') 'easeA': easeA,
    if (curveName == 'Custom') 'easeB': easeB,
  };

  factory KeyframePoint.fromJson(Map<String, dynamic> m) => KeyframePoint(
    id: _s(m['id'], 'kf'),
    timeMs: _i(m['timeMs'], 0),
    value: _d(m['value'], 0.0),
    curveName: _s(m['curveName'], 'Ease In Out'),
    property: m['property'] is String ? m['property'] as String : null,
    easeA: _d(m['easeA'], .25),
    easeB: _d(m['easeB'], .75),
  );
}

class VideoClipSegment {
  const VideoClipSegment({
    required this.id,
    required this.label,
    required this.sourceStartMs,
    required this.sourceEndMs,
    this.sourcePath,
    this.speed = 1.0,
    this.volume = 1.0,
    this.isMuted = false,
    this.isReversed = false,
    this.isFrozen = false,
    this.freezeSourceMs,
    this.freezeDurationMs = 2000,
    this.posX = 0.0,
    this.posY = 0.0,
    this.scale = 1.0,
    this.rotationDeg = 0.0,
    this.flipHorizontal = false,
    this.flipVertical = false,
    this.opacity = 1.0,
    this.cropLeft = 0.0,
    this.cropTop = 0.0,
    this.cropRight = 0.0,
    this.cropBottom = 0.0,
    this.transitionIn = 'None',
    this.transitionDurationMs = 400,
    this.keyframes = const <KeyframePoint>[],
    this.smartReframe = const [],
    this.speedPoints = const [],
  });

  final String id;
  final String label;
  final int sourceStartMs;
  final int sourceEndMs;
  final String? sourcePath;
  final double speed;
  final double volume;
  final bool isMuted;
  final bool isReversed;
  final bool isFrozen;
  final int? freezeSourceMs;
  final int freezeDurationMs;
  final double posX;
  final double posY;
  final double scale;
  final double rotationDeg;
  final bool flipHorizontal;
  final bool flipVertical;
  final double opacity;
  final double cropLeft;
  final double cropTop;
  final double cropRight;
  final double cropBottom;
  final String transitionIn;
  final int transitionDurationMs;
  final List<KeyframePoint> keyframes;
  final List<MotionPoint> smartReframe;
  final List<SpeedPoint> speedPoints;
  SpeedCurve get speedCurve => SpeedCurve(speedPoints);

  int get rawDurationMs =>
      (sourceEndMs - sourceStartMs).clamp(1, 1 << 30);

  int get effectiveDurationMs {
    if (isFrozen) return freezeDurationMs.clamp(250, 15000);
    final curve = speedCurve;
    final duration = speedPoints.isEmpty || !curve.valid
        ? rawDurationMs / speed.clamp(.25, 4)
        : rawDurationMs * curve.mappedFraction(1);
    return duration.round().clamp(1, 1 << 30);
  }

  /// A source slip or replacement keeps the clip's timeline window.
  VideoClipSegment withSourceWindow({
    required String path,
    required String name,
    required int startMs,
    required int sourceDurationMs,
    bool resetTracking = false,
  }) {
    final endMs = startMs + rawDurationMs;
    if (path.isEmpty || rawDurationMs <= 0 || startMs < 0 ||
        endMs > sourceDurationMs) {
      throw const FormatException('The selected source cannot fill this clip.');
    }
    final freeze = freezeSourceMs;
    return copyWith(
      sourcePath: path,
      label: name,
      sourceStartMs: startMs,
      sourceEndMs: endMs,
      freezeSourceMs: freeze == null
          ? null : startMs + (freeze - sourceStartMs).clamp(0, rawDurationMs - 1),
      speedPoints: speedPoints,
      smartReframe: resetTracking ? const [] : smartReframe,
    );
  }

  VideoClipSegment copyWith({
    String? id,
    String? label,
    int? sourceStartMs,
    int? sourceEndMs,
    String? sourcePath,
    double? speed,
    double? volume,
    bool? isMuted,
    bool? isReversed,
    bool? isFrozen,
    int? freezeSourceMs,
    int? freezeDurationMs,
    double? posX,
    double? posY,
    double? scale,
    double? rotationDeg,
    bool? flipHorizontal,
    bool? flipVertical,
    double? opacity,
    double? cropLeft,
    double? cropTop,
    double? cropRight,
    double? cropBottom,
    String? transitionIn,
    int? transitionDurationMs,
    List<KeyframePoint>? keyframes,
    List<MotionPoint>? smartReframe,
    List<SpeedPoint>? speedPoints,
  }) {
    final newStart = sourceStartMs ?? this.sourceStartMs;
    final newEnd = sourceEndMs ?? this.sourceEndMs;
    final begin = isReversed ?? this.isReversed;
    final from = this.isReversed ? this.sourceEndMs - newEnd : newStart - this.sourceStartMs;
    final to = this.isReversed ? this.sourceEndMs - newStart : newEnd - this.sourceStartMs;
    final points = speedPoints ?? speedCurve.slice(from / rawDurationMs, to / rawDurationMs);
    return VideoClipSegment(
      id: id ?? this.id,
      label: label ?? this.label,
      sourceStartMs: sourceStartMs ?? this.sourceStartMs,
      sourceEndMs: sourceEndMs ?? this.sourceEndMs,
      sourcePath: sourcePath ?? this.sourcePath,
      speed: speed ?? this.speed,
      volume: volume ?? this.volume,
      isMuted: isMuted ?? this.isMuted,
      isReversed: isReversed ?? this.isReversed,
      isFrozen: isFrozen ?? this.isFrozen,
      freezeSourceMs: freezeSourceMs ?? this.freezeSourceMs,
      freezeDurationMs: freezeDurationMs ?? this.freezeDurationMs,
      posX: posX ?? this.posX,
      posY: posY ?? this.posY,
      scale: scale ?? this.scale,
      rotationDeg: rotationDeg ?? this.rotationDeg,
      flipHorizontal: flipHorizontal ?? this.flipHorizontal,
      flipVertical: flipVertical ?? this.flipVertical,
      opacity: opacity ?? this.opacity,
      cropLeft: cropLeft ?? this.cropLeft,
      cropTop: cropTop ?? this.cropTop,
      cropRight: cropRight ?? this.cropRight,
      cropBottom: cropBottom ?? this.cropBottom,
      transitionIn: transitionIn ?? this.transitionIn,
      transitionDurationMs: transitionDurationMs ?? this.transitionDurationMs,
      keyframes: keyframes ?? this.keyframes,
      smartReframe: smartReframe ?? this.smartReframe,
      speedPoints: begin == this.isReversed || speedPoints != null ? points :
          [for (final point in points.reversed) SpeedPoint(1 - point.progress, point.rate)],
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'label': label,
    'sourceStartMs': sourceStartMs,
    'sourceEndMs': sourceEndMs,
    if (sourcePath != null) 'sourcePath': sourcePath,
    'speed': speed,
    'volume': volume,
    'isMuted': isMuted,
    'isReversed': isReversed,
    'isFrozen': isFrozen,
    if (freezeSourceMs != null) 'freezeSourceMs': freezeSourceMs,
    'freezeDurationMs': freezeDurationMs,
    'posX': posX,
    'posY': posY,
    'scale': scale,
    'rotationDeg': rotationDeg,
    'flipHorizontal': flipHorizontal,
    'flipVertical': flipVertical,
    'opacity': opacity,
    'cropLeft': cropLeft,
    'cropTop': cropTop,
    'cropRight': cropRight,
    'cropBottom': cropBottom,
    'transitionIn': transitionIn,
    'transitionDurationMs': transitionDurationMs,
    'keyframes': keyframes.map((k) => k.toJson()).toList(),
    if (smartReframe.isNotEmpty) 'smartReframe': smartReframe.map((p) => p.toJson()).toList(),
    if (speedPoints.isNotEmpty) 'speedPoints': speedPoints.map((p) => p.toJson()).toList(),
  };

  factory VideoClipSegment.fromJson(Map<String, dynamic> m) {
    final start = _i(m['sourceStartMs'], 0).clamp(0, 1 << 30);
    var end = _i(m['sourceEndMs'], 15000);
    if (end <= start) end = start + 200; // never allow an empty/negative clip
    return VideoClipSegment(
      id: _s(m['id'], 'clip'),
      label: _s(m['label'], 'Clip'),
      sourceStartMs: start,
      sourceEndMs: end,
      sourcePath: m['sourcePath'] is String ? m['sourcePath'] as String : null,
      speed: _d(m['speed'], 1.0).clamp(0.25, 4.0).toDouble(),
      volume: _d(m['volume'], 1.0).clamp(0.0, 2.0).toDouble(),
      isMuted: _b(m['isMuted'], false),
      isReversed: _b(m['isReversed'], false),
      isFrozen: _b(m['isFrozen'], false),
      freezeSourceMs: m['freezeSourceMs'] is num ? _i(m['freezeSourceMs'], start) : null,
      freezeDurationMs: _i(m['freezeDurationMs'], 2000).clamp(250, 15000),
      posX: _d(m['posX'], 0.0),
      posY: _d(m['posY'], 0.0),
      scale: _d(m['scale'], 1.0),
      rotationDeg: _d(m['rotationDeg'], 0.0),
      flipHorizontal: _b(m['flipHorizontal'], false),
      flipVertical: _b(m['flipVertical'], false),
      opacity: _d(m['opacity'], 1.0).clamp(0.0, 1.0).toDouble(),
      cropLeft: _d(m['cropLeft'], 0.0),
      cropTop: _d(m['cropTop'], 0.0),
      cropRight: _d(m['cropRight'], 0.0),
      cropBottom: _d(m['cropBottom'], 0.0),
      transitionIn: _s(m['transitionIn'], 'None'),
      transitionDurationMs: _i(m['transitionDurationMs'], 400),
      keyframes: _mapList(m['keyframes']).map(KeyframePoint.fromJson).toList(),
      smartReframe: _mapList(m['smartReframe']).map(MotionPoint.fromJson).toList(),
      speedPoints: _mapList(m['speedPoints']).map(SpeedPoint.fromJson).toList(),
    );
  }
}

class TextLayerItem {
  const TextLayerItem({
    required this.id,
    required this.text,
    required this.startMs,
    required this.endMs,
    this.isCaption = false,
    this.x = 0.0,
    this.y = 0.72,
    this.fontFamily = 'sans-serif',
    this.customFontPath = '',
    this.fontSize = 22.0,
    this.fontWeight = FontWeight.w700,
    this.isItalic = false,
    this.letterSpacing = 0.5,
    this.lineHeight = 1.2,
    this.paragraphAlign = 'Center',
    this.writingDirection = 'Auto',
    this.textColor = Colors.white,
    this.strokeColor = Colors.black,
    this.strokeWidth = 1.5,
    this.backgroundColor = const Color(0x88000000),
    this.animationType = 'Pop Up',
    this.highlightedWord = -1,
    this.highlightColor = const Color(0x6600C9DE),
    this.captionBatch,
    this.rotationDeg = 0.0,
    this.scale = 1.0,
    this.objectMotion = const [],
    this.keyframes = const [],
  });

  final String id;
  final String text;
  final int startMs;
  final int endMs;
  final bool isCaption;
  final double x;
  final double y;
  final String fontFamily;
  final String customFontPath;
  final double fontSize;
  final FontWeight fontWeight;
  final bool isItalic;
  final double letterSpacing;
  final double lineHeight;
  final String paragraphAlign, writingDirection;
  final Color textColor;
  final Color strokeColor;
  final double strokeWidth;
  final Color backgroundColor;
  final String animationType;
  final int highlightedWord;
  final Color highlightColor;
  final String? captionBatch;

  String? get generatedCaptionBatch {
    if (!isCaption) return null;
    return captionBatch ?? RegExp(r'^asr_(\d+)_\d+$').firstMatch(id)?.group(1);
  }
  final double rotationDeg;
  final double scale;
  final List<MotionPoint> objectMotion;
  final List<KeyframePoint> keyframes;

  TextLayerItem copyWith({
    String? id,
    String? text,
    int? startMs,
    int? endMs,
    bool? isCaption,
    double? x,
    double? y,
    String? fontFamily,
    String? customFontPath,
    double? fontSize,
    FontWeight? fontWeight,
    bool? isItalic,
    double? letterSpacing,
    double? lineHeight,
    String? paragraphAlign,
    String? writingDirection,
    Color? textColor,
    Color? strokeColor,
    double? strokeWidth,
    Color? backgroundColor,
    String? animationType,
    int? highlightedWord,
    Color? highlightColor,
    String? captionBatch,
    double? rotationDeg,
    double? scale,
    List<MotionPoint>? objectMotion,
    List<KeyframePoint>? keyframes,
  }) {
    return TextLayerItem(
      id: id ?? this.id,
      text: text ?? this.text,
      startMs: startMs ?? this.startMs,
      endMs: endMs ?? this.endMs,
      isCaption: isCaption ?? this.isCaption,
      x: x ?? this.x,
      y: y ?? this.y,
      fontFamily: fontFamily ?? this.fontFamily,
      customFontPath: customFontPath ?? this.customFontPath,
      fontSize: fontSize ?? this.fontSize,
      fontWeight: fontWeight ?? this.fontWeight,
      isItalic: isItalic ?? this.isItalic,
      letterSpacing: letterSpacing ?? this.letterSpacing,
      lineHeight: lineHeight ?? this.lineHeight,
      paragraphAlign: paragraphAlign ?? this.paragraphAlign,
      writingDirection: writingDirection ?? this.writingDirection,
      textColor: textColor ?? this.textColor,
      strokeColor: strokeColor ?? this.strokeColor,
      strokeWidth: strokeWidth ?? this.strokeWidth,
      backgroundColor: backgroundColor ?? this.backgroundColor,
      animationType: animationType ?? this.animationType,
      highlightColor: highlightColor ?? this.highlightColor,
      captionBatch: captionBatch ?? this.captionBatch,
      highlightedWord: highlightedWord ?? (text == null || text == this.text ? this.highlightedWord : -1),
      rotationDeg: rotationDeg ?? this.rotationDeg,
      scale: scale ?? this.scale,
      objectMotion: objectMotion ?? this.objectMotion,
      keyframes: keyframes ?? this.keyframes,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'text': text,
    'startMs': startMs,
    'endMs': endMs,
    'isCaption': isCaption,
    'x': x,
    'y': y,
    'fontFamily': fontFamily,
    'customFontPath': customFontPath,
    'fontSize': fontSize,
    'fontWeight': fontWeight.value,
    'isItalic': isItalic,
    'letterSpacing': letterSpacing,
    'lineHeight': lineHeight,
    'paragraphAlign': paragraphAlign,
    'writingDirection': writingDirection,
    'textColor': textColor.toARGB32(),
    'strokeColor': strokeColor.toARGB32(),
    'strokeWidth': strokeWidth,
    'backgroundColor': backgroundColor.toARGB32(),
    'animationType': animationType,
    if (highlightedWord >= 0) 'highlightedWord': highlightedWord,
    'highlightColor': highlightColor.toARGB32(),
    if (captionBatch != null) 'captionBatch': captionBatch,
    if (objectMotion.isNotEmpty) 'objectMotion': objectMotion.map((point) => point.toJson()).toList(),
    if (keyframes.isNotEmpty) 'keyframes': keyframes.map((point) => point.toJson()).toList(),
    'rotationDeg': rotationDeg,
    'scale': scale,
  };

  factory TextLayerItem.fromJson(Map<String, dynamic> m) {
    final start = _i(m['startMs'], 0).clamp(0, 1 << 30);
    var end = _i(m['endMs'], 3000);
    if (end <= start) end = start + 500;
    return TextLayerItem(
      id: _s(m['id'], 'txt'),
      text: _s(m['text'], ''),
      startMs: start,
      endMs: end,
      isCaption: _b(m['isCaption'], false),
      x: _d(m['x'], 0.0),
      y: _d(m['y'], 0.72),
      fontFamily: _s(m['fontFamily'], 'sans-serif'),
      customFontPath: _s(m['customFontPath'], ''),
      fontSize: _d(m['fontSize'], 22.0),
      fontWeight: _weightFrom(m['fontWeight']),
      isItalic: _b(m['isItalic'], false),
      letterSpacing: _d(m['letterSpacing'], 0.5),
      lineHeight: _d(m['lineHeight'], 1.2),
      paragraphAlign: _s(m['paragraphAlign'], 'Center'),
      writingDirection: _s(m['writingDirection'], 'Auto'),
      textColor: Color(_i(m['textColor'], 0xFFFFFFFF)),
      strokeColor: Color(_i(m['strokeColor'], 0xFF000000)),
      strokeWidth: _d(m['strokeWidth'], 1.5),
      backgroundColor: Color(_i(m['backgroundColor'], 0x88000000)),
      animationType: _s(m['animationType'], 'Pop Up'),
      highlightedWord: _i(m['highlightedWord'], -1),
      highlightColor: Color(_i(m['highlightColor'], 0x6600C9DE)),
      captionBatch: m['captionBatch'] as String?,
      objectMotion: _mapList(m['objectMotion']).map(MotionPoint.fromJson).toList(),
      keyframes: _mapList(m['keyframes']).map(KeyframePoint.fromJson).toList(),
      rotationDeg: _d(m['rotationDeg'], 0.0),
      scale: _d(m['scale'], 1.0),
    );
  }
}

class OverlayLayerItem {
  const OverlayLayerItem({
    required this.id,
    required this.label,
    required this.startMs,
    required this.endMs,
    this.emojiOrIcon,
    this.imagePath,
    this.videoPath,
    this.sequenceDirectory,
    this.sequenceFrames = 0,
    this.sequenceFps = 6,
    this.personMotion = const [],
    this.blendMode = 'Normal',
    this.keyframes = const [],
    this.circleMask = false,
    this.maskShape = '',
    this.feather = 0,
    this.chromaSimilarity = 0,
    this.x = 0.0,
    this.y = -0.35,
    this.scale = 1.0,
    this.rotationDeg = 0.0,
    this.opacity = 1.0,
  });

  final String id;
  final String label;
  final int startMs;
  final int endMs;
  final String? emojiOrIcon;
  final String? imagePath;
  final String? videoPath;
  final String? sequenceDirectory;
  final int sequenceFrames;
  final int sequenceFps;
  final List<MotionPoint> personMotion;
  final String blendMode;
  final List<KeyframePoint> keyframes;
  final bool circleMask;
  final String maskShape;
  final double feather;
  final double chromaSimilarity;
  final double x;
  final double y;
  final double scale;
  final double rotationDeg;
  final double opacity;

  OverlayLayerItem copyWith({
    String? id,
    String? label,
    int? startMs,
    int? endMs,
    String? emojiOrIcon,
    String? imagePath,
    String? videoPath,
    String? sequenceDirectory,
    int? sequenceFrames,
    int? sequenceFps,
    List<MotionPoint>? personMotion,
    String? blendMode,
    List<KeyframePoint>? keyframes,
    bool? circleMask,
    String? maskShape,
    double? feather,
    double? chromaSimilarity,
    double? x,
    double? y,
    double? scale,
    double? rotationDeg,
    double? opacity,
  }) {
    return OverlayLayerItem(
      id: id ?? this.id,
      label: label ?? this.label,
      startMs: startMs ?? this.startMs,
      endMs: endMs ?? this.endMs,
      emojiOrIcon: emojiOrIcon ?? this.emojiOrIcon,
      imagePath: imagePath ?? this.imagePath,
      videoPath: videoPath ?? this.videoPath,
      sequenceDirectory: sequenceDirectory ?? this.sequenceDirectory,
      sequenceFrames: sequenceFrames ?? this.sequenceFrames,
      sequenceFps: sequenceFps ?? this.sequenceFps,
      personMotion: personMotion ?? this.personMotion,
      blendMode: blendMode ?? this.blendMode,
      keyframes: keyframes ?? this.keyframes,
      circleMask: circleMask ?? this.circleMask,
      maskShape: maskShape ?? this.maskShape,
      feather: feather ?? this.feather,
      chromaSimilarity: chromaSimilarity ?? this.chromaSimilarity,
      x: x ?? this.x,
      y: y ?? this.y,
      scale: scale ?? this.scale,
      rotationDeg: rotationDeg ?? this.rotationDeg,
      opacity: opacity ?? this.opacity,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'label': label,
    'startMs': startMs,
    'endMs': endMs,
    'emojiOrIcon': emojiOrIcon,
    'imagePath': imagePath,
    if (videoPath != null) 'videoPath': videoPath,
    if (sequenceDirectory != null) 'sequenceDirectory': sequenceDirectory,
    if (sequenceFrames != 0) 'sequenceFrames': sequenceFrames,
    if (sequenceDirectory != null) 'sequenceFps': sequenceFps,
    if (personMotion.isNotEmpty) 'personMotion': personMotion.map((p) => p.toJson()).toList(),
    if (blendMode != 'Normal') 'blendMode': blendMode,
    if (keyframes.isNotEmpty) 'keyframes': keyframes.map((point) => point.toJson()).toList(),
    'circleMask': circleMask,
    'maskShape': maskShape,
    'feather': feather,
    'chromaSimilarity': chromaSimilarity,
    'x': x,
    'y': y,
    'scale': scale,
    'rotationDeg': rotationDeg,
    'opacity': opacity,
  };

  factory OverlayLayerItem.fromJson(Map<String, dynamic> m) {
    final start = _i(m['startMs'], 0).clamp(0, 1 << 30);
    var end = _i(m['endMs'], 3000);
    if (end <= start) end = start + 500;
    return OverlayLayerItem(
      id: _s(m['id'], 'ovl'),
      label: _s(m['label'], 'Sticker'),
      startMs: start,
      endMs: end,
      emojiOrIcon: m['emojiOrIcon'] as String?,
      imagePath: m['imagePath'] as String?,
      videoPath: m['videoPath'] is String ? m['videoPath'] as String : null,
      sequenceDirectory: m['sequenceDirectory'] is String ? m['sequenceDirectory'] as String : null,
      sequenceFrames: _i(m['sequenceFrames'], 0),
      sequenceFps: _i(m['sequenceFps'], 6),
      personMotion: _mapList(m['personMotion']).map(MotionPoint.fromJson).toList(),
      blendMode: _s(m['blendMode'], 'Normal'),
      keyframes: _mapList(m['keyframes']).map(KeyframePoint.fromJson).toList(),
      circleMask: _b(m['circleMask'], false),
      maskShape: _s(m['maskShape'], ''),
      feather: _d(m['feather'], 0),
      chromaSimilarity: _d(m['chromaSimilarity'], 0),
      x: _d(m['x'], 0.0),
      y: _d(m['y'], -0.35),
      scale: _d(m['scale'], 1.0),
      rotationDeg: _d(m['rotationDeg'], 0.0),
      opacity: _d(m['opacity'], 1.0).clamp(0.0, 1.0).toDouble(),
    );
  }
}

class AudioTrackItem {
  const AudioTrackItem({
    required this.id,
    required this.title,
    required this.filePath,
    required this.startMs,
    required this.durationMs,
    this.volume = 0.8,
    this.isMuted = false,
    this.fadeInMs = 500,
    this.fadeOutMs = 500,
    this.bassDb = 0,
    this.trebleDb = 0,
    this.compression = 0,
    this.noiseReduction = 0,
    this.neuralDenoise = 0,
    this.volumeKeyframes = const [],
    this.automation = const [],
    this.duckUnderSource = false,
    this.isExtracted = false,
    this.sourceStartMs,
    this.speed = 1.0,
  });

  final String id;
  final String title;
  final String filePath;
  final int startMs;
  final int durationMs;
  final double volume;
  final bool isMuted;
  final int fadeInMs;
  final int fadeOutMs;
  final double bassDb;
  final double trebleDb;
  final double compression;
  final double noiseReduction;
  final double neuralDenoise;
  final List<MotionPoint> volumeKeyframes;
  final List<KeyframePoint> automation;
  final bool duckUnderSource;
  final bool isExtracted;
  final int? sourceStartMs;
  final double speed;

  AudioTrackItem copyWith({
    String? id,
    String? title,
    String? filePath,
    int? startMs,
    int? durationMs,
    double? volume,
    bool? isMuted,
    int? fadeInMs,
    int? fadeOutMs,
    double? bassDb,
    double? trebleDb,
    double? compression,
    double? noiseReduction,
    double? neuralDenoise,
    List<MotionPoint>? volumeKeyframes,
    List<KeyframePoint>? automation,
    bool? duckUnderSource,
    bool? isExtracted,
    int? sourceStartMs,
    double? speed,
  }) {
    return AudioTrackItem(
      id: id ?? this.id,
      title: title ?? this.title,
      filePath: filePath ?? this.filePath,
      startMs: startMs ?? this.startMs,
      durationMs: durationMs ?? this.durationMs,
      volume: volume ?? this.volume,
      isMuted: isMuted ?? this.isMuted,
      fadeInMs: fadeInMs ?? this.fadeInMs,
      fadeOutMs: fadeOutMs ?? this.fadeOutMs,
      bassDb: bassDb ?? this.bassDb,
      trebleDb: trebleDb ?? this.trebleDb,
      compression: compression ?? this.compression,
      noiseReduction: noiseReduction ?? this.noiseReduction,
      neuralDenoise: neuralDenoise ?? this.neuralDenoise,
      volumeKeyframes: volumeKeyframes ?? this.volumeKeyframes,
      automation: automation ?? this.automation,
      duckUnderSource: duckUnderSource ?? this.duckUnderSource,
      isExtracted: isExtracted ?? this.isExtracted,
      sourceStartMs: sourceStartMs ?? this.sourceStartMs,
      speed: speed ?? this.speed,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'filePath': filePath,
    'startMs': startMs,
    'durationMs': durationMs,
    'volume': volume,
    'isMuted': isMuted,
    'fadeInMs': fadeInMs,
    'fadeOutMs': fadeOutMs,
    'bassDb': bassDb,
    'trebleDb': trebleDb,
    'compression': compression,
    'noiseReduction': noiseReduction,
    if (neuralDenoise != 0) 'neuralDenoise': neuralDenoise,
    if (volumeKeyframes.isNotEmpty) 'volumeKeyframes': volumeKeyframes.map((p) => p.toJson()).toList(),
    if (automation.isNotEmpty) 'automation': automation.map((point) => point.toJson()).toList(),
    'duckUnderSource': duckUnderSource,
    'isExtracted': isExtracted,
    if (sourceStartMs != null) 'sourceStartMs': sourceStartMs,
    'speed': speed,
  };

  factory AudioTrackItem.fromJson(Map<String, dynamic> m) => AudioTrackItem(
    id: _s(m['id'], 'aud'),
    title: _s(m['title'], 'Audio'),
    filePath: _s(m['filePath'], ''),
    startMs: _i(m['startMs'], 0).clamp(0, 1 << 30),
    durationMs: _i(m['durationMs'], 1000).clamp(0, 1 << 30),
    volume: _d(m['volume'], 0.8).clamp(0.0, 2.0).toDouble(),
    isMuted: _b(m['isMuted'], false),
    fadeInMs: _i(m['fadeInMs'], 500),
    fadeOutMs: _i(m['fadeOutMs'], 500),
    bassDb: _d(m['bassDb'], 0),
    trebleDb: _d(m['trebleDb'], 0),
    compression: _d(m['compression'], 0),
    noiseReduction: _d(m['noiseReduction'], 0),
    neuralDenoise: _d(m['neuralDenoise'], 0),
    volumeKeyframes: _mapList(m['volumeKeyframes']).map(MotionPoint.fromJson).toList(),
    automation: _mapList(m['automation']).map(KeyframePoint.fromJson).toList(),
    duckUnderSource: _b(m['duckUnderSource'], false),
    isExtracted: _b(m['isExtracted'], false),
    sourceStartMs: m['sourceStartMs'] is num ? _i(m['sourceStartMs'], 0) : null,
    speed: _d(m['speed'], 1.0),
  );
}

class ColorAdjustments {
  const ColorAdjustments({
    this.brightness = 0.0,
    this.contrast = 1.0,
    this.saturation = 1.0,
    this.exposure = 0.0,
    this.vignette = 0.0,
    this.blurSigma = 0.0,
    this.hue = 0.0,
    this.lightness = 0.0,
    this.redMid = 0.5,
    this.greenMid = 0.5,
    this.blueMid = 0.5,
    this.masterMid = 0.5,
    this.effectIntensity = 0.5,
    this.lutPath = '',
  });

  final double brightness;
  final double contrast;
  final double saturation;
  final double exposure;
  final double vignette;
  final double blurSigma;
  final double hue;
  final double lightness;
  final double redMid;
  final double greenMid;
  final double blueMid;
  final double masterMid;
  final double effectIntensity;
  final String lutPath;

  ColorAdjustments copyWith({
    double? brightness,
    double? contrast,
    double? saturation,
    double? exposure,
    double? vignette,
    double? blurSigma,
    double? hue,
    double? lightness,
    double? redMid,
    double? greenMid,
    double? blueMid,
    double? masterMid,
    double? effectIntensity,
    String? lutPath,
  }) {
    return ColorAdjustments(
      brightness: brightness ?? this.brightness,
      contrast: contrast ?? this.contrast,
      saturation: saturation ?? this.saturation,
      exposure: exposure ?? this.exposure,
      vignette: vignette ?? this.vignette,
      blurSigma: blurSigma ?? this.blurSigma,
      hue: hue ?? this.hue,
      lightness: lightness ?? this.lightness,
      redMid: redMid ?? this.redMid,
      greenMid: greenMid ?? this.greenMid,
      blueMid: blueMid ?? this.blueMid,
      masterMid: masterMid ?? this.masterMid,
      effectIntensity: effectIntensity ?? this.effectIntensity,
      lutPath: lutPath ?? this.lutPath,
    );
  }

  Map<String, dynamic> toJson() => {
    'brightness': brightness,
    'contrast': contrast,
    'saturation': saturation,
    'exposure': exposure,
    'vignette': vignette,
    'blurSigma': blurSigma,
    'hue': hue,
    'lightness': lightness,
    'redMid': redMid,
    'greenMid': greenMid,
    'blueMid': blueMid,
    'masterMid': masterMid,
    'effectIntensity': effectIntensity,
    'lutPath': lutPath,
  };

  factory ColorAdjustments.fromJson(Map<String, dynamic> m) => ColorAdjustments(
    brightness: _d(m['brightness'], 0.0),
    contrast: _d(m['contrast'], 1.0),
    saturation: _d(m['saturation'], 1.0),
    exposure: _d(m['exposure'], 0.0),
    vignette: _d(m['vignette'], 0.0),
    blurSigma: _d(m['blurSigma'], 0.0),
    hue: _d(m['hue'], 0.0),
    lightness: _d(m['lightness'], 0.0),
    redMid: _d(m['redMid'], 0.5),
    greenMid: _d(m['greenMid'], 0.5),
    blueMid: _d(m['blueMid'], 0.5),
    masterMid: _d(m['masterMid'], 0.5),
    effectIntensity: _d(m['effectIntensity'], 0.5),
    lutPath: _s(m['lutPath'], ''),
  );
}

enum EditorTrack { video, layers, text, audio }

enum TimedLookKind { effect, filter, adjustment }

class TimedLookItem {
  const TimedLookItem({
    required this.id,
    required this.kind,
    required this.preset,
    required this.startMs,
    required this.endMs,
    this.intensity = 1,
    this.hidden = false,
    this.locked = false,
    this.solo = false,
  });

  final String id, preset;
  final TimedLookKind kind;
  final int startMs, endMs;
  final double intensity;
  final bool hidden, locked, solo;

  TimedLookItem copyWith({
    String? id, String? preset, int? startMs, int? endMs,
    double? intensity, bool? hidden, bool? locked, bool? solo,
  }) => TimedLookItem(
    id: id ?? this.id,
    kind: kind,
    preset: preset ?? this.preset,
    startMs: startMs ?? this.startMs,
    endMs: endMs ?? this.endMs,
    intensity: intensity ?? this.intensity,
    hidden: hidden ?? this.hidden,
    locked: locked ?? this.locked,
    solo: solo ?? this.solo,
  );

  Map<String, dynamic> toJson() => {
    'id': id, 'kind': kind.name, 'preset': preset,
    'startMs': startMs, 'endMs': endMs, 'intensity': intensity,
    'hidden': hidden, 'locked': locked, 'solo': solo,
  };

  factory TimedLookItem.fromJson(Map<String, dynamic> data) => TimedLookItem(
    id: _s(data['id'], ''),
    kind: TimedLookKind.values.firstWhere(
      (kind) => kind.name == data['kind'],
      orElse: () => TimedLookKind.effect,
    ),
    preset: _s(data['preset'], ''),
    startMs: _i(data['startMs'], 0),
    endMs: _i(data['endMs'], 0),
    intensity: _d(data['intensity'], 1),
    hidden: _b(data['hidden'], false),
    locked: _b(data['locked'], false),
    solo: _b(data['solo'], false),
  );
}

class EditorProjectState {
  const EditorProjectState({
    required this.id,
    required this.title,
    required this.videoPath,
    required this.rawVideoDurationMs,
    this.aspectRatioLabel = '9:16',
    this.filterPreset = 'None',
    this.effectPreset = 'None',
    this.resolution = '1080p',
    this.fps = 60,
    this.interpolateFrames = false,
    this.exportBitrateKbps = 0,
    this.exportFormat = 'MP4',
    this.backgroundColor = const Color(0xFF0A0A0C),
    this.backgroundBlur = 0.0,
    this.savedGalleryPath,
    this.showSafeGuides = true,
    this.snapToEdges = true,
    this.lockedTracks = 0,
    this.hiddenTracks = 0,
    this.clips = const <VideoClipSegment>[],
    this.textLayers = const <TextLayerItem>[],
    this.overlays = const <OverlayLayerItem>[],
    this.audioTracks = const <AudioTrackItem>[],
    this.timedLooks = const <TimedLookItem>[],
    this.adjustments = const ColorAdjustments(),
    this.lastModified,
    this.createdAt,
  });

  final String id;
  final String title;
  final String videoPath;
  final int rawVideoDurationMs;
  final String aspectRatioLabel;
  final String filterPreset;
  final String effectPreset;
  final String resolution;
  final int fps;
  final bool interpolateFrames;
  final int exportBitrateKbps;
  final String exportFormat;
  final Color backgroundColor;
  final double backgroundBlur;
  final String? savedGalleryPath;
  final bool showSafeGuides;
  final bool snapToEdges;
  final int lockedTracks;
  final int hiddenTracks;

  bool trackLocked(EditorTrack track) => lockedTracks & (1 << track.index) != 0;
  bool trackHidden(EditorTrack track) => hiddenTracks & (1 << track.index) != 0;
  final List<VideoClipSegment> clips;
  final List<TextLayerItem> textLayers;
  final List<OverlayLayerItem> overlays;
  final List<AudioTrackItem> audioTracks;
  final List<TimedLookItem> timedLooks;

  List<TimedLookItem> get activeTimedLooks {
    final visible = timedLooks.where((item) => !item.hidden);
    final soloKinds =
        visible.where((item) => item.solo).map((item) => item.kind).toSet();
    return visible
        .where((item) => item.solo || !soloKinds.contains(item.kind))
        .toList();
  }

  final ColorAdjustments adjustments;
  final DateTime? lastModified;
  final DateTime? createdAt;

  int overlapAt(int incomingIndex) {
    if (incomingIndex <= 0 || incomingIndex >= clips.length) return 0;
    final incoming = clips[incomingIndex];
    return TransitionOverlap.durationMs(incoming.transitionIn, incoming.transitionDurationMs,
      clips[incomingIndex - 1].effectiveDurationMs, incoming.effectiveDurationMs, fps);
  }

  int get totalTimelineMs {
    if (clips.isEmpty) return rawVideoDurationMs;
    var total = 0;
    for (var i = 0; i < clips.length; i++) {
      total += clips[i].effectiveDurationMs - overlapAt(i);
    }
    return total;
  }

  double get aspectRatioValue {
    switch (aspectRatioLabel) {
      case '16:9':
        return 16 / 9;
      case '1:1':
        return 1.0;
      case '4:5':
        return 4 / 5;
      case '4:3':
        return 4 / 3;
      case '21:9':
        return 21 / 9;
      case '9:16':
      default:
        return 9 / 16;
    }
  }

  EditorProjectState copyWith({
    String? id,
    String? title,
    String? videoPath,
    int? rawVideoDurationMs,
    String? aspectRatioLabel,
    String? filterPreset,
    String? effectPreset,
    String? resolution,
    int? fps,
    bool? interpolateFrames,
    int? exportBitrateKbps,
    String? exportFormat,
    Color? backgroundColor,
    double? backgroundBlur,
    String? savedGalleryPath,
    bool clearSavedGalleryPath = false,
    bool? showSafeGuides,
    bool? snapToEdges,
    int? lockedTracks,
    int? hiddenTracks,
    List<VideoClipSegment>? clips,
    List<TextLayerItem>? textLayers,
    List<OverlayLayerItem>? overlays,
    List<AudioTrackItem>? audioTracks,
    List<TimedLookItem>? timedLooks,
    ColorAdjustments? adjustments,
    DateTime? lastModified,
    DateTime? createdAt,
  }) {
    return EditorProjectState(
      id: id ?? this.id,
      title: title ?? this.title,
      videoPath: videoPath ?? this.videoPath,
      rawVideoDurationMs: rawVideoDurationMs ?? this.rawVideoDurationMs,
      aspectRatioLabel: aspectRatioLabel ?? this.aspectRatioLabel,
      filterPreset: filterPreset ?? this.filterPreset,
      effectPreset: effectPreset ?? this.effectPreset,
      resolution: resolution ?? this.resolution,
      fps: fps ?? this.fps,
      interpolateFrames: interpolateFrames ?? this.interpolateFrames,
      exportBitrateKbps: exportBitrateKbps ?? this.exportBitrateKbps,
      exportFormat: exportFormat ?? this.exportFormat,
      backgroundColor: backgroundColor ?? this.backgroundColor,
      backgroundBlur: backgroundBlur ?? this.backgroundBlur,
      savedGalleryPath: clearSavedGalleryPath
          ? null
          : (savedGalleryPath ?? this.savedGalleryPath),
      showSafeGuides: showSafeGuides ?? this.showSafeGuides,
      snapToEdges: snapToEdges ?? this.snapToEdges,
      lockedTracks: lockedTracks ?? this.lockedTracks,
      hiddenTracks: hiddenTracks ?? this.hiddenTracks,
      clips: clips ?? this.clips,
      textLayers: textLayers ?? this.textLayers,
      overlays: overlays ?? this.overlays,
      audioTracks: audioTracks ?? this.audioTracks,
      timedLooks: timedLooks ?? this.timedLooks,
      adjustments: adjustments ?? this.adjustments,
      lastModified: lastModified ?? this.lastModified,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  /// Full, lossless serialization: every field of the project is saved.
  Map<String, dynamic> toJson() => {
    'schemaVersion': kProjectSchemaVersion,
    'id': id,
    'title': title,
    'videoPath': videoPath,
    'rawVideoDurationMs': rawVideoDurationMs,
    'aspectRatioLabel': aspectRatioLabel,
    'filterPreset': filterPreset,
    'effectPreset': effectPreset,
    'resolution': resolution,
    'fps': fps,
    'interpolateFrames': interpolateFrames,
    'exportBitrateKbps': exportBitrateKbps,
    'exportFormat': exportFormat,
    'backgroundColor': backgroundColor.toARGB32(),
    'backgroundBlur': backgroundBlur,
    'savedGalleryPath': savedGalleryPath,
    'showSafeGuides': showSafeGuides,
    'snapToEdges': snapToEdges,
    'lockedTracks': lockedTracks,
    'hiddenTracks': hiddenTracks,
    'clips': clips.map((c) => c.toJson()).toList(),
    'textLayers': textLayers.map((t) => t.toJson()).toList(),
    'overlays': overlays.map((o) => o.toJson()).toList(),
    'audioTracks': audioTracks.map((a) => a.toJson()).toList(),
    'timedLooks': timedLooks.map((item) => item.toJson()).toList(),
    'adjustments': adjustments.toJson(),
    'lastModified': lastModified?.toIso8601String(),
    'createdAt': createdAt?.toIso8601String(),
  };

  /// Reads current projects and older project files.
  /// Missing or invalid values fall back to safe defaults instead of crashing.
  factory EditorProjectState.fromJson(Map<String, dynamic> m) {
    final rawDuration = _i(m['rawVideoDurationMs'], 15000);
    final clips = _mapList(m['clips']).map(VideoClipSegment.fromJson).toList();
    return EditorProjectState(
      id: _s(m['id'], 'proj_saved'),
      title: _s(m['title'], 'Untitled Project'),
      videoPath: _s(m['videoPath'], ''),
      rawVideoDurationMs: rawDuration > 0 ? rawDuration : 15000,
      aspectRatioLabel: _s(m['aspectRatioLabel'], '9:16'),
      filterPreset: _s(m['filterPreset'], 'None'),
      effectPreset: _s(m['effectPreset'], 'None'),
      resolution: _s(m['resolution'], '1080p'),
      fps: _i(m['fps'], 60).clamp(1, 240),
      interpolateFrames: m['interpolateFrames'] == true,
      exportBitrateKbps: _i(m['exportBitrateKbps'], 0).clamp(0, 100000),
      exportFormat: _s(m['exportFormat'], 'MP4'),
      // 'bgColor' is the key used by the old (schema 1) format.
      backgroundColor: Color(
        _i(m['backgroundColor'], _i(m['bgColor'], 0xFF0A0A0C)),
      ),
      backgroundBlur: _d(m['backgroundBlur'], 0.0),
      savedGalleryPath: m['savedGalleryPath'] as String?,
      showSafeGuides: _b(m['showSafeGuides'], true),
      snapToEdges: _b(m['snapToEdges'], true),
      lockedTracks: _i(m['lockedTracks'], 0) & 15,
      hiddenTracks: _i(m['hiddenTracks'], 0) & 14,
      clips: clips,
      textLayers:
      _mapList(m['textLayers']).map(TextLayerItem.fromJson).toList(),
      overlays:
      _mapList(m['overlays']).map(OverlayLayerItem.fromJson).toList(),
      audioTracks:
      _mapList(m['audioTracks']).map(AudioTrackItem.fromJson).toList(),
      timedLooks: _mapList(m['timedLooks']).map(TimedLookItem.fromJson).toList(),
      adjustments: ColorAdjustments.fromJson(_map(m['adjustments'])),
      lastModified: DateTime.tryParse(_s(m['lastModified'], '')),
      createdAt: DateTime.tryParse(_s(m['createdAt'], '')),
    );
  }
}
