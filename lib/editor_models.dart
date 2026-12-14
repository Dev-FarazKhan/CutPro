import 'package:flutter/material.dart';

/// Bump this when the saved project format changes.
/// Old files (schema 1, saved by the previous main.dart) are still readable.
const int kProjectSchemaVersion = 2;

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
  });

  final String id;
  final int timeMs;
  final double value;
  final String curveName;

  KeyframePoint copyWith({
    String? id,
    int? timeMs,
    double? value,
    String? curveName,
  }) {
    return KeyframePoint(
      id: id ?? this.id,
      timeMs: timeMs ?? this.timeMs,
      value: value ?? this.value,
      curveName: curveName ?? this.curveName,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'timeMs': timeMs,
    'value': value,
    'curveName': curveName,
  };

  factory KeyframePoint.fromJson(Map<String, dynamic> m) => KeyframePoint(
    id: _s(m['id'], 'kf'),
    timeMs: _i(m['timeMs'], 0),
    value: _d(m['value'], 0.0),
    curveName: _s(m['curveName'], 'Ease In Out'),
  );
}

class VideoClipSegment {
  const VideoClipSegment({
    required this.id,
    required this.label,
    required this.sourceStartMs,
    required this.sourceEndMs,
    this.speed = 1.0,
    this.volume = 1.0,
    this.isMuted = false,
    this.isReversed = false,
    this.isFrozen = false,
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
  });

  final String id;
  final String label;
  final int sourceStartMs;
  final int sourceEndMs;
  final double speed;
  final double volume;
  final bool isMuted;
  final bool isReversed;
  final bool isFrozen;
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

  int get rawDurationMs =>
      (sourceEndMs - sourceStartMs).clamp(200, 1 << 30);

  int get effectiveDurationMs =>
      isFrozen ? 2000 : (rawDurationMs / speed.clamp(0.25, 4.0)).round();

  VideoClipSegment copyWith({
    String? id,
    String? label,
    int? sourceStartMs,
    int? sourceEndMs,
    double? speed,
    double? volume,
    bool? isMuted,
    bool? isReversed,
    bool? isFrozen,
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
  }) {
    return VideoClipSegment(
      id: id ?? this.id,
      label: label ?? this.label,
      sourceStartMs: sourceStartMs ?? this.sourceStartMs,
      sourceEndMs: sourceEndMs ?? this.sourceEndMs,
      speed: speed ?? this.speed,
      volume: volume ?? this.volume,
      isMuted: isMuted ?? this.isMuted,
      isReversed: isReversed ?? this.isReversed,
      isFrozen: isFrozen ?? this.isFrozen,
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
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'label': label,
    'sourceStartMs': sourceStartMs,
    'sourceEndMs': sourceEndMs,
    'speed': speed,
    'volume': volume,
    'isMuted': isMuted,
    'isReversed': isReversed,
    'isFrozen': isFrozen,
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
      speed: _d(m['speed'], 1.0).clamp(0.25, 4.0).toDouble(),
      volume: _d(m['volume'], 1.0).clamp(0.0, 2.0).toDouble(),
      isMuted: _b(m['isMuted'], false),
      isReversed: _b(m['isReversed'], false),
      isFrozen: _b(m['isFrozen'], false),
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
    this.fontSize = 22.0,
    this.fontWeight = FontWeight.w700,
    this.isItalic = false,
    this.letterSpacing = 0.5,
    this.textColor = Colors.white,
    this.strokeColor = Colors.black,
    this.strokeWidth = 1.5,
    this.backgroundColor = const Color(0x88000000),
    this.animationType = 'Pop Up',
    this.rotationDeg = 0.0,
    this.scale = 1.0,
  });

  final String id;
  final String text;
  final int startMs;
  final int endMs;
  final bool isCaption;
  final double x;
  final double y;
  final String fontFamily;
  final double fontSize;
  final FontWeight fontWeight;
  final bool isItalic;
  final double letterSpacing;
  final Color textColor;
  final Color strokeColor;
  final double strokeWidth;
  final Color backgroundColor;
  final String animationType;
  final double rotationDeg;
  final double scale;

  TextLayerItem copyWith({
    String? id,
    String? text,
    int? startMs,
    int? endMs,
    bool? isCaption,
    double? x,
    double? y,
    String? fontFamily,
    double? fontSize,
    FontWeight? fontWeight,
    bool? isItalic,
    double? letterSpacing,
    Color? textColor,
    Color? strokeColor,
    double? strokeWidth,
    Color? backgroundColor,
    String? animationType,
    double? rotationDeg,
    double? scale,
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
      fontSize: fontSize ?? this.fontSize,
      fontWeight: fontWeight ?? this.fontWeight,
      isItalic: isItalic ?? this.isItalic,
      letterSpacing: letterSpacing ?? this.letterSpacing,
      textColor: textColor ?? this.textColor,
      strokeColor: strokeColor ?? this.strokeColor,
      strokeWidth: strokeWidth ?? this.strokeWidth,
      backgroundColor: backgroundColor ?? this.backgroundColor,
      animationType: animationType ?? this.animationType,
      rotationDeg: rotationDeg ?? this.rotationDeg,
      scale: scale ?? this.scale,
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
    'fontSize': fontSize,
    'fontWeight': fontWeight.value,
    'isItalic': isItalic,
    'letterSpacing': letterSpacing,
    'textColor': textColor.toARGB32(),
    'strokeColor': strokeColor.toARGB32(),
    'strokeWidth': strokeWidth,
    'backgroundColor': backgroundColor.toARGB32(),
    'animationType': animationType,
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
      fontSize: _d(m['fontSize'], 22.0),
      fontWeight: _weightFrom(m['fontWeight']),
      isItalic: _b(m['isItalic'], false),
      letterSpacing: _d(m['letterSpacing'], 0.5),
      textColor: Color(_i(m['textColor'], 0xFFFFFFFF)),
      strokeColor: Color(_i(m['strokeColor'], 0xFF000000)),
      strokeWidth: _d(m['strokeWidth'], 1.5),
      backgroundColor: Color(_i(m['backgroundColor'], 0x88000000)),
      animationType: _s(m['animationType'], 'Pop Up'),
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
    this.isExtracted = false,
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
  final bool isExtracted;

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
    bool? isExtracted,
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
      isExtracted: isExtracted ?? this.isExtracted,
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
    'isExtracted': isExtracted,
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
    isExtracted: _b(m['isExtracted'], false),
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
  });

  final double brightness;
  final double contrast;
  final double saturation;
  final double exposure;
  final double vignette;
  final double blurSigma;

  ColorAdjustments copyWith({
    double? brightness,
    double? contrast,
    double? saturation,
    double? exposure,
    double? vignette,
    double? blurSigma,
  }) {
    return ColorAdjustments(
      brightness: brightness ?? this.brightness,
      contrast: contrast ?? this.contrast,
      saturation: saturation ?? this.saturation,
      exposure: exposure ?? this.exposure,
      vignette: vignette ?? this.vignette,
      blurSigma: blurSigma ?? this.blurSigma,
    );
  }

  Map<String, dynamic> toJson() => {
    'brightness': brightness,
    'contrast': contrast,
    'saturation': saturation,
    'exposure': exposure,
    'vignette': vignette,
    'blurSigma': blurSigma,
  };

  factory ColorAdjustments.fromJson(Map<String, dynamic> m) => ColorAdjustments(
    brightness: _d(m['brightness'], 0.0),
    contrast: _d(m['contrast'], 1.0),
    saturation: _d(m['saturation'], 1.0),
    exposure: _d(m['exposure'], 0.0),
    vignette: _d(m['vignette'], 0.0),
    blurSigma: _d(m['blurSigma'], 0.0),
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
    this.exportFormat = 'MP4',
    this.backgroundColor = const Color(0xFF0A0A0C),
    this.backgroundBlur = 0.0,
    this.savedGalleryPath,
    this.showSafeGuides = true,
    this.snapToEdges = true,
    this.clips = const <VideoClipSegment>[],
    this.textLayers = const <TextLayerItem>[],
    this.overlays = const <OverlayLayerItem>[],
    this.audioTracks = const <AudioTrackItem>[],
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
  final String exportFormat;
  final Color backgroundColor;
  final double backgroundBlur;
  final String? savedGalleryPath;
  final bool showSafeGuides;
  final bool snapToEdges;
  final List<VideoClipSegment> clips;
  final List<TextLayerItem> textLayers;
  final List<OverlayLayerItem> overlays;
  final List<AudioTrackItem> audioTracks;
  final ColorAdjustments adjustments;
  final DateTime? lastModified;
  final DateTime? createdAt;

  int get totalTimelineMs {
    if (clips.isEmpty) return rawVideoDurationMs;
    return clips.fold<int>(0, (sum, c) => sum + c.effectiveDurationMs);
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
    String? exportFormat,
    Color? backgroundColor,
    double? backgroundBlur,
    String? savedGalleryPath,
    bool clearSavedGalleryPath = false,
    bool? showSafeGuides,
    bool? snapToEdges,
    List<VideoClipSegment>? clips,
    List<TextLayerItem>? textLayers,
    List<OverlayLayerItem>? overlays,
    List<AudioTrackItem>? audioTracks,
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
      exportFormat: exportFormat ?? this.exportFormat,
      backgroundColor: backgroundColor ?? this.backgroundColor,
      backgroundBlur: backgroundBlur ?? this.backgroundBlur,
      savedGalleryPath: clearSavedGalleryPath
          ? null
          : (savedGalleryPath ?? this.savedGalleryPath),
      showSafeGuides: showSafeGuides ?? this.showSafeGuides,
      snapToEdges: snapToEdges ?? this.snapToEdges,
      clips: clips ?? this.clips,
      textLayers: textLayers ?? this.textLayers,
      overlays: overlays ?? this.overlays,
      audioTracks: audioTracks ?? this.audioTracks,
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
    'exportFormat': exportFormat,
    'backgroundColor': backgroundColor.toARGB32(),
    'backgroundBlur': backgroundBlur,
    'savedGalleryPath': savedGalleryPath,
    'showSafeGuides': showSafeGuides,
    'snapToEdges': snapToEdges,
    'clips': clips.map((c) => c.toJson()).toList(),
    'textLayers': textLayers.map((t) => t.toJson()).toList(),
    'overlays': overlays.map((o) => o.toJson()).toList(),
    'audioTracks': audioTracks.map((a) => a.toJson()).toList(),
    'adjustments': adjustments.toJson(),
    'lastModified': lastModified?.toIso8601String(),
    'createdAt': createdAt?.toIso8601String(),
  };

  /// Reads both the new format (schema 2) and the old one (schema 1).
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
      exportFormat: _s(m['exportFormat'], 'MP4'),
      // 'bgColor' is the key used by the old (schema 1) format.
      backgroundColor: Color(
        _i(m['backgroundColor'], _i(m['bgColor'], 0xFF0A0A0C)),
      ),
      backgroundBlur: _d(m['backgroundBlur'], 0.0),
      savedGalleryPath: m['savedGalleryPath'] as String?,
      showSafeGuides: _b(m['showSafeGuides'], true),
      snapToEdges: _b(m['snapToEdges'], true),
      clips: clips,
      textLayers:
      _mapList(m['textLayers']).map(TextLayerItem.fromJson).toList(),
      overlays:
      _mapList(m['overlays']).map(OverlayLayerItem.fromJson).toList(),
      audioTracks:
      _mapList(m['audioTracks']).map(AudioTrackItem.fromJson).toList(),
      adjustments: ColorAdjustments.fromJson(_map(m['adjustments'])),
      lastModified: DateTime.tryParse(_s(m['lastModified'], '')),
      createdAt: DateTime.tryParse(_s(m['createdAt'], '')),
    );
  }
}
