import 'dart:io';
import 'dart:math' as math;
import 'package:ffmpeg_kit_flutter_new/ffmpeg_kit.dart';
import 'package:ffmpeg_kit_flutter_new/ffprobe_kit.dart';
import 'package:ffmpeg_kit_flutter_new/return_code.dart';
import 'package:gal/gal.dart';
import 'package:path_provider/path_provider.dart';
import 'editor_models.dart';
import 'text_overlay_renderer.dart';

class GalleryExportResult {
  const GalleryExportResult({required this.savedToGallery,
    required this.filePath, this.message});
  final bool savedToGallery;
  final String filePath;
  final String? message;
}

class GalleryExportService {
  static List<double> colorMatrix(EditorProjectState project) {
    final adj = project.adjustments;
    List<double> matrix;

    switch (project.filterPreset) {
      case 'Vivid':
        matrix = [
          1.22, 0, 0, 0, 10,
          0, 1.22, 0, 0, 10,
          0, 0, 1.22, 0, 12,
          0, 0, 0, 1, 0,
        ];
        break;
      case 'Warm':
        matrix = [
          1.18, 0.05, 0, 0, 14,
          0, 1.04, 0, 0, 4,
          0, 0, 0.86, 0, -8,
          0, 0, 0, 1, 0,
        ];
        break;
      case 'Cool':
        matrix = [
          0.90, 0, 0, 0, -4,
          0, 1.02, 0.04, 0, 4,
          0, 0.04, 1.20, 0, 14,
          0, 0, 0, 1, 0,
        ];
        break;
      case 'B&W':
        matrix = [
          0.33, 0.59, 0.11, 0, 0,
          0.33, 0.59, 0.11, 0, 0,
          0.33, 0.59, 0.11, 0, 0,
          0, 0, 0, 1, 0,
        ];
        break;
      case 'Vintage':
        matrix = [
          1.12, 0.08, 0.04, 0, 8,
          0.04, 0.98, 0.02, 0, 2,
          -0.05, 0.02, 0.82, 0, 10,
          0, 0, 0, 1, 0,
        ];
        break;
      default:
        matrix = [
          1, 0, 0, 0, 0,
          0, 1, 0, 0, 0,
          0, 0, 1, 0, 0,
          0, 0, 0, 1, 0,
        ];
    }

    // Apply saturation to the preset matrix, using the same RGB weights
    // in preview and FFmpeg. Keep the alpha channel unchanged.
    final sat = adj.saturation.clamp(0.0, 2.0).toDouble();
    final source = List<double>.of(matrix);
    for (var col = 0; col < 5; col++) {
      final luminance = 0.2126 * source[col] +
          0.7152 * source[5 + col] + 0.0722 * source[10 + col];
      for (var row = 0; row < 3; row++) {
        matrix[row * 5 + col] = sat * source[row * 5 + col] +
            (1 - sat) * luminance;
      }
    }
    final brightnessOffset = (adj.brightness + adj.exposure) * 80;
    final contrastFactor = adj.contrast.clamp(0.4, 2.0);
    final scaled = List<double>.of(matrix);
    for (var i = 0; i < 15; i++) { scaled[i] *= contrastFactor; }
    scaled[4] += brightnessOffset;
    scaled[9] += brightnessOffset;
    scaled[14] += brightnessOffset;

    return scaled;
  }

  static String? _colorFilter(EditorProjectState project) {
    if (project.filterPreset == 'None' && project.adjustments.brightness == 0 &&
        project.adjustments.contrast == 1 && project.adjustments.exposure == 0 &&
        project.adjustments.saturation == 1) {
      return null;
    }
    final m = colorMatrix(project);
    String channel(int row) {
      final i = row * 5;
      return 'clip(${m[i]}*r(X,Y)+${m[i+1]}*g(X,Y)+${m[i+2]}*b(X,Y)+${m[i+4]},0,255)';
    }
    return "format=gbrp,geq=r='${channel(0)}':g='${channel(1)}':b='${channel(2)}'";
  }

  static String _seconds(int ms) => (ms / 1000).toStringAsFixed(6);
  static GalleryExportResult _failure(String message) =>
      GalleryExportResult(savedToGallery: false, filePath: '', message: message);

  static Future<GalleryExportResult> exportVideoToGallery({
    required EditorProjectState project,
  }) async {
    File? output;
    Directory? work;
    try {
      if (!await File(project.videoPath).exists() || project.clips.isEmpty) {
        return _failure('Import a valid video first.');
      }
      final a = project.adjustments;
      if (project.exportFormat.toUpperCase() != 'MP4' ||
          project.overlays.isNotEmpty ||
          project.audioTracks.isNotEmpty ||
          !const ['None','Vivid','Warm','Cool','B&W','Vintage'].contains(project.filterPreset) ||
          project.effectPreset != 'None' || project.backgroundBlur != 0 ||
          ![a.brightness,a.contrast,a.exposure,a.saturation].every((v) => v.isFinite) ||
          a.saturation < 0 || a.saturation > 2 || a.vignette != 0 || a.blurSigma != 0 ||
          project.clips.any((c) => c.isFrozen || c.isReversed ||
            c.cropLeft != 0 ||
            c.cropRight != 0 || c.cropTop != 0 || c.cropBottom != 0 ||
            c.transitionIn != 'None' || c.keyframes.isNotEmpty)) {
        return _failure('This renderer does not yet support all active edits. '
          'Remove unsupported edits before exporting. No original copy was saved.');
      }
      if (project.textLayers.any((t) => !TextOverlayLayout.supported(t) ||
          t.startMs < 0 || t.endMs <= t.startMs || t.startMs >= project.totalTimelineMs)) {
        return _failure('Invalid or unsupported text layer.');
      }
      final probe = await FFprobeKit.getMediaInformation(project.videoPath);
      final info = probe.getMediaInformation();
      if (info == null) return _failure('Cannot read source media.');
      final audio = info.getStreams().any((s) => s.getType() == 'audio');
      final ratio = project.aspectRatioValue;
      final size = <String,int>{'360p':360,'480p':480,'720p':720,
        '1080p':1080,'1440p':1440,'2160p':2160,'4K':2160}[project.resolution];
      if (size == null || project.fps < 1 || project.fps > 120) {
        return _failure('Unsupported resolution or frame rate.');
      }
      final w = ratio >= 1 ? (size * ratio / 2).round() * 2 : size;
      final h = ratio >= 1 ? size : (size / ratio / 2).round() * 2;
      final bg = (project.backgroundColor.toARGB32() & 0xffffff)
          .toRadixString(16).padLeft(6, '0');
      final dir = await getApplicationDocumentsDirectory();
      final exports = await Directory('${dir.path}/CutPro_Exports').create(recursive:true);
      work = await exports.createTemp('render_');
      final names = <String>[];
      final colorFilter = _colorFilter(project);
      for (var i = 0; i < project.clips.length; i++) {
        final c = project.clips[i];
        if (c.sourceStartMs < 0 || c.sourceEndMs <= c.sourceStartMs ||
            c.sourceEndMs > project.rawVideoDurationMs ||
            !c.speed.isFinite || c.speed < .25 || c.speed > 4) {
          return _failure('Invalid clip timing or speed.');
        }
        final length = c.sourceEndMs - c.sourceStartMs;
        final duration = length / c.speed / 1000;
        if (![c.posX, c.posY, c.scale, c.rotationDeg, c.opacity]
            .every((v) => v.isFinite) || c.scale < 0.4 || c.scale > 2.5 ||
            c.opacity < 0.05 || c.opacity > 1 ||
            c.posX.abs() > 0.85 || c.posY.abs() > 0.85) {
          return _failure('Invalid transform values.');
        }
        final sw = math.max(2, (w * c.scale / 2).round() * 2);
        final sh = math.max(2, (h * c.scale / 2).round() * 2);
        final radians = (c.rotationDeg % 360) * math.pi / 180;
        final dx = c.posX * w * 0.45;
        final dy = c.posY * h * 0.45;
        final vf = ['setpts=(PTS-STARTPTS)/${c.speed}',
          'scale=$w:$h:force_original_aspect_ratio=decrease:force_divisible_by=2',
          'pad=$w:$h:(ow-iw)/2:(oh-ih)/2:color=0x$bg',
          'setsar=1', if(colorFilter != null) colorFilter, 'scale=$sw:$sh', 'format=rgba',
          if(c.flipHorizontal) 'hflip', if(c.flipVertical) 'vflip',
          if(radians != 0) 'rotate=$radians:ow=ceil(rotw($radians)/2)*2:oh=ceil(roth($radians)/2)*2:c=none',
          'colorchannelmixer=aa=${c.opacity}', 'fps=${project.fps}'].join(',');
        final graph = 'color=c=0x$bg:s=${w}x$h:r=${project.fps}:d=$duration[base];'
            '[0:v:0]$vf[layer];[base][layer]overlay=x=(W-w)/2+$dx:y=(H-h)/2+$dy:'
            'shortest=1:format=auto,format=yuv420p[v]';
        var speed = c.speed;
        final tempo = <String>[];
        while(speed > 2) { tempo.add('atempo=2'); speed /= 2; }
        while(speed < .5) { tempo.add('atempo=0.5'); speed *= 2; }
        tempo.add('atempo=$speed');
        final volume = c.isMuted ? 0.0 : c.volume.clamp(0.0,1.0);
        final name = 'segment_$i.mp4';
        final args = <String>['-y','-ss',_seconds(c.sourceStartMs),
          '-t',_seconds(length),'-i',project.videoPath,
          if(!audio) ...['-f','lavfi','-i','anullsrc=r=48000:cl=stereo'],
          '-filter_complex_threads','1','-filter_complex',graph,
          '-map','[v]','-map',audio?'0:a:0':'1:a:0',
          '-af',audio ? '${tempo.join(',')},volume=$volume,apad' : 'anull',
          '-t',duration.toStringAsFixed(6),'-c:v','libx264','-preset','veryfast',
          '-crf','20','-c:a','aac','-ar','48000','-ac','2',
          '-movflags','+faststart','${work.path}/$name'];
        final session = await FFmpegKit.executeWithArguments(args);
        if (!ReturnCode.isSuccess(await session.getReturnCode())) {
          return _failure('Rendering failed for clip ${i+1}.');
        }
        names.add(name);
      }
      final manifest = File('${work.path}/concat.txt');
      await manifest.writeAsString(names.map((n) => "file '$n'").join('\n'));
      output = File('${exports.path}/CutPro_${DateTime.now().microsecondsSinceEpoch}.mp4');
      final assembled = project.textLayers.isEmpty ? output : File('${work.path}/assembled.mp4');
      final result = await FFmpegKit.executeWithArguments(['-y','-f','concat',
        '-safe','1','-i',manifest.path,'-c','copy','-movflags','+faststart',assembled.path]);
      if (!ReturnCode.isSuccess(await result.getReturnCode())) {
        return _failure('Could not assemble rendered clips.');
      }
      if (project.textLayers.isNotEmpty) {
        final args = <String>['-y','-i',assembled.path];
        final filters = <String>[];
        var previous = '0:v:0';
        for (var i=0; i<project.textLayers.length; i++) {
          final text = project.textLayers[i];
          final png = File('${work.path}/text_$i.png');
          await png.writeAsBytes(await TextOverlayLayout.png(text,w,h));
          args.addAll(['-i',png.path]);
          final end = math.min(text.endMs,project.totalTimelineMs);
          final next = 'textout$i';
          filters.add("[$previous][${i+1}:v:0]overlay=0:0:eof_action=repeat:repeatlast=1:enable='gte(t,${_seconds(text.startMs)})*lt(t,${_seconds(end)})'[$next]");
          previous = next;
        }
        args.addAll(['-filter_complex_threads','1','-filter_complex',filters.join(';'),
          '-map','[$previous]','-map','0:a:0','-c:v','libx264','-preset','veryfast',
          '-crf','20','-pix_fmt','yuv420p','-c:a','copy','-movflags','+faststart',output.path]);
        final overlay = await FFmpegKit.executeWithArguments(args);
        if (!ReturnCode.isSuccess(await overlay.getReturnCode())) {
          if (await output.exists()) await output.delete();
          return _failure('Text overlay rendering failed.');
        }
      }
      if (!ReturnCode.isSuccess(await result.getReturnCode()) ||
          !await output.exists() || await output.length() == 0) {
        if(await output.exists()) await output.delete();
        return _failure('Could not assemble rendered clips.');
      }
      final renderedProbe = await FFprobeKit.getMediaInformation(output.path);
      final renderedInfo = renderedProbe.getMediaInformation();
      final renderedDuration = double.tryParse(renderedInfo?.getDuration() ?? '');
      if (renderedInfo == null ||
          !renderedInfo.getStreams().any((stream) => stream.getType() == 'video') ||
          renderedDuration == null || !renderedDuration.isFinite || renderedDuration <= 0 ||
          (renderedDuration - project.totalTimelineMs / 1000).abs() >
              (0.25 + project.clips.length / project.fps)) {
        await output.delete();
        return _failure('Rendered video failed duration or stream verification.');
      }
      try {
        if (!await Gal.hasAccess(toAlbum:true)) await Gal.requestAccess(toAlbum:true);
        if (!await Gal.hasAccess(toAlbum:true)) {
          return GalleryExportResult(savedToGallery:false,filePath:output.path,
            message:'Gallery permission denied. Rendered file retained in app storage.');
        }
        await Gal.putVideo(output.path, album:'CutPro');
        return GalleryExportResult(savedToGallery:true,filePath:output.path,message:'Edited video rendered and saved.');
      } catch (_) {
        return GalleryExportResult(savedToGallery:false,filePath:output.path,message:'Rendered video saved in app storage; gallery access failed.');
      }
    } catch (_) {
      if(output != null && await output.exists()) await output.delete();
      return _failure('Video rendering failed. Check media format and available storage.');
    } finally {
      if(work != null) { try { await work.delete(recursive:true); } catch (_) {} }
    }
  }
}
