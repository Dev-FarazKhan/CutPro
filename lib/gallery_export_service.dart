import 'dart:io';
import 'dart:math' as math;
import 'package:ffmpeg_kit_flutter_new/ffprobe_kit.dart';
import 'package:ffmpeg_kit_flutter_new/return_code.dart';
import 'package:gal/gal.dart';
import 'package:path_provider/path_provider.dart';
import 'audio_mix.dart';
import 'editor_models.dart';
import 'export_frame_rate.dart';
import 'rendered_video_verifier.dart';
import 'video_timeline.dart';
import 'clip_render_filters.dart';
import 'transition_overlap.dart';
import 'render_job.dart';
import 'person_sequence.dart';
import 'motion_path.dart';
import 'keyframe_curve.dart';
import 'layer_transform_filters.dart';
import 'neural_denoise.dart';
import 'long_reverse.dart';
import 'render_look.dart';
import 'visual_layer.dart';
import 'text_overlay_renderer.dart';

class GalleryExportResult {
  const GalleryExportResult({required this.savedToGallery,
    required this.filePath, this.message});
  final bool savedToGallery;
  final String filePath;
  final String? message;
}

class GalleryExportService {
  static const filterPresets = ['None', 'Vivid', 'Warm', 'Cool', 'B&W', 'Vintage', 'Matte', 'Copper'];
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
      case 'Matte':
        matrix = [.80, .04, .03, 0, 17, .04, .82, .02, 0, 17, .03, .06, .81, 0, 22, 0, 0, 0, 1, 0];
        break;
      case 'Copper':
        matrix = [1.12, .09, .03, 0, 8, .05, .97, .01, 0, 2, .03, .02, .82, 0, 1, 0, 0, 0, 1, 0];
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

  static const timedAdjustments = [
    'Exposure up', 'Exposure down', 'Contrast', 'Saturation',
  ];

  /// Applies independently timed visual looks to the encoded video stream.
  static String timedLookGraph(List<TimedLookItem> looks, {
    required String input,
    required String output,
  }) {
    final parts = <String>[];
    var current = input;
    for (final (index, item) in looks.indexed) {
      final next = 'timed_out_$index';
      final gate =
          ":enable='gte(t,${_seconds(item.startMs)})*lt(t,${_seconds(item.endMs)})'";
      if (item.kind == TimedLookKind.filter) {
        final matrix = _colorFilter(EditorProjectState(
          id: '', title: '', videoPath: '', rawVideoDurationMs: 0,
          filterPreset: item.preset,
        ), intensity: item.intensity);
        if (matrix == null) continue;
        final clean = 'timed_clean_$index';
        final source = 'timed_source_$index';
        final colored = 'timed_color_$index';
        parts.add('[$current]split[$clean][$source]');
        parts.add('[$source]$matrix,format=yuv420p[$colored]');
        parts.add('[$clean][$colored]overlay=format=yuv420$gate[$next]');
      } else {
        final amount = item.intensity;
        final filters = item.kind == TimedLookKind.effect
            ? RenderLook(ColorAdjustments(effectIntensity: amount), item.preset).filters()
            : [
                switch (item.preset) {
                  'Exposure up' => 'eq=brightness=${amount * .18}',
                  'Exposure down' => 'eq=brightness=${-amount * .18}',
                  'Contrast' => 'eq=contrast=${1 + amount * .6}',
                  'Saturation' => 'eq=saturation=${1 + amount}',
                  _ => throw const FormatException('Unsupported timed adjustment.'),
                },
              ];
        if (filters.isEmpty) continue;
        parts.add('[$current]${filters.map((filter) => '$filter$gate').join(',')}[$next]');
      }
      current = next;
    }
    parts.add('[$current]format=yuv420p[$output]');
    return parts.join(';');
  }

  static String? _colorFilter(EditorProjectState project, {double intensity = 1}) {
    if (project.filterPreset == 'None' && project.adjustments.brightness == 0 &&
        project.adjustments.contrast == 1 && project.adjustments.exposure == 0 &&
        project.adjustments.saturation == 1) {
      return null;
    }
    final target = colorMatrix(project);
    final m = [
      for (var i = 0; i < target.length; i++)
        (i % 6 == 0 ? 1.0 : 0.0) * (1 - intensity) +
            target[i] * intensity,
    ];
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
    required RenderJob job,
  }) => _render(project, publish: true, job: job);

  static Future<GalleryExportResult> renderPreview(EditorProjectState project, RenderJob job) =>
      _render(project.copyWith(resolution: '480p', fps: math.min(project.fps, 60), interpolateFrames: false, exportBitrateKbps: 0), publish: false, job: job);

  static List<String> _videoRate(int kbps) =>
      kbps == 0 ? ['-crf', '20'] : ['-b:v', '${kbps}k'];

  static Future<bool> _encodeAssemblyPart(
    RenderJob job, List<String> inputs, String filter, int durationMs, String destination,
    int bitrate, double progressStart, double progressEnd,
  ) async {
    final session = await job.encode([
      '-y', for (final path in inputs) ...['-i', path],
      '-filter_complex_threads', '1', '-filter_complex', filter,
      '-map', '[v]', '-map', '[a]', '-t', _seconds(durationMs),
      '-c:v', 'libx264', '-preset', 'veryfast', ..._videoRate(bitrate),
      '-c:a', 'aac', '-ar', '48000', '-ac', '2', destination,
    ], 'Assembling transitions', progressStart, progressEnd, durationMs);
    return ReturnCode.isSuccess(await session.getReturnCode());
  }

  static Future<GalleryExportResult> _render(EditorProjectState sourceProject, {
    required bool publish, required RenderJob job,
  }) async {
    final project = sourceProject.copyWith(
      textLayers: sourceProject.trackHidden(EditorTrack.text) ? [] : sourceProject.textLayers,
      overlays: sourceProject.trackHidden(EditorTrack.layers) ? [] : sourceProject.overlays,
      audioTracks: sourceProject.trackHidden(EditorTrack.audio) ? [] : sourceProject.audioTracks,
    );
    File? output;
    Directory? work;
    bool retainOutput = false;
    try {
      job.check();
      final timeline = VideoTimeline(project);
      if (timeline.spans.isEmpty) {
        return _failure('Import a valid video first.');
      }
      final timedLooks = project.activeTimedLooks
          .where((item) => item.intensity != 0 && item.preset != 'None')
          .toList();
      final invalidLook = timedLooks.any((item) {
        final presets = switch (item.kind) {
          TimedLookKind.effect => RenderLook.effects,
          TimedLookKind.filter => filterPresets,
          TimedLookKind.adjustment => timedAdjustments,
        };
        return item.startMs < 0 || item.endMs <= item.startMs ||
            !item.intensity.isFinite || item.intensity < 0 ||
            item.intensity > 1 || !presets.contains(item.preset);
      });
      if (invalidLook) {
        return _failure('A timed visual layer has invalid settings.');
      }
      final a = project.adjustments;
      final look = RenderLook(a, project.effectPreset);
      final unsupported = [
        if (project.exportFormat.toUpperCase() != 'MP4') 'container format',
        if (!filterPresets.contains(project.filterPreset)) 'filter preset',
        if (!look.valid) 'effect or grading settings',
        if (project.backgroundBlur != 0) 'background-only blur',
        if (![a.brightness,a.contrast,a.exposure,a.saturation].every((v) => v.isFinite) ||
            a.saturation < 0 || a.saturation > 2) 'color adjustments',
        if (project.clips.any((clip) => !clip.isFrozen && clip.isReversed &&
            clip.rawDurationMs > LongReverse.maximumSourceMs)) 'reverse clips over two minutes',
        if (project.clips.any((clip) => clip.transitionIn != 'None' &&
            !TransitionOverlap.presets.containsKey(clip.transitionIn) &&
            ClipRenderFilters.transitionColor(clip.transitionIn) == null)) 'unknown transition preset',
      ];
      if (unsupported.isNotEmpty) {
        return _failure('Export is unavailable with these active edits: ${unsupported.join(", ")}.');
      }
      if (project.textLayers.any((t) => !TextOverlayLayout.supported(t) ||
          t.startMs < 0 || t.endMs <= t.startMs || t.startMs >= project.totalTimelineMs)) {
        return _failure('Invalid or unsupported text layer.');
      }
      final media = <String, ({bool hasAudio, int durationMs})>{};
      final sourceRates = <double>[];
      for (final path in timeline.spans.map((span) => span.path).toSet()) {
        job.check();
        if (path.isEmpty || !await File(path).exists()) {
          return _failure('A timeline video is missing.');
        }
        final probe = await FFprobeKit.getMediaInformation(path);
        final info = probe.getMediaInformation();
        final duration = double.tryParse(info?.getDuration() ?? '');
        if (info == null || duration == null || !duration.isFinite ||
            duration <= 0 || !info.getStreams().any((s) => s.getType() == 'video')) {
          return _failure('Cannot read a timeline video.');
        }
        final videoProperties = info.getStreams()
            .firstWhere((stream) => stream.getType() == 'video')
            .getAllProperties();
        sourceRates.add(ExportFrameRate.parseRate(videoProperties?['avg_frame_rate']));
        media[path] = (
          hasAudio: info.getStreams().any((s) => s.getType() == 'audio'),
          durationMs: (duration * 1000).ceil(),
        );
      }
      final audioTracks = project.audioTracks.map(AudioMixTrack.new)
          .where((track) => track.hasSignal).toList();
      for (final track in audioTracks) {
        job.check();
        final item = track.item;
        if (!track.valid || item.startMs >= timeline.durationMs ||
            !await File(item.filePath).exists()) {
          return _failure('An audio track is missing or has unsupported timing.');
        }
        final info = (await FFprobeKit.getMediaInformation(item.filePath))
            .getMediaInformation();
        final duration = double.tryParse(info?.getDuration() ?? '');
        if (info == null || duration == null || !duration.isFinite ||
            !info.getStreams().any((stream) => stream.getType() == 'audio') ||
            track.sourceStartMs + math.min(item.durationMs, timeline.durationMs - item.startMs)
                * item.speed > duration * 1000 + 50) {
          return _failure('Cannot read a timeline audio track.');
        }
      }
      for (final item in project.overlays) {
        job.check();
        final layer = VisualLayer(item);
        final path = item.videoPath ?? item.imagePath;
        if (!layer.valid || item.startMs >= timeline.durationMs ||
            (path != null && !await File(path).exists())) {
          return _failure('A visual layer is missing or has unsupported settings.');
        }
        if (item.sequenceDirectory case final String directory) {
          for (var frame = 1; frame <= item.sequenceFrames; frame++) {
            if (!await File('$directory/${PersonSequence.filename(frame)}').exists()) {
              return _failure('A generated video cutout is missing frames.');
            }
          }
        }
        if (item.videoPath != null) {
          final info = (await FFprobeKit.getMediaInformation(path!)).getMediaInformation();
          final seconds = double.tryParse(info?.getDuration() ?? '');
          if (info == null || seconds == null || !seconds.isFinite ||
              !info.getStreams().any((stream) => stream.getType() == 'video') ||
              (item.endMs - item.startMs) > (seconds * 1000).ceil() + 1) {
            return _failure('A video layer is unreadable or shorter than its timeline range.');
          }
        }
      }
      final ratio = project.aspectRatioValue;
      final size = <String,int>{'360p':360,'480p':480,'720p':720,
        '1080p':1080,'1440p':1440,'2160p':2160,'4K':2160}[project.resolution];
      if (size == null || project.fps < 1 || project.fps > 120 ||
          (project.exportBitrateKbps != 0 && project.exportBitrateKbps < 250)) {
        return _failure('Unsupported resolution, frame rate or target bitrate.');
      }
      final targetFps = project.fps;
      final interpolate = project.interpolateFrames;
      if ((targetFps > 60 && !ExportFrameRate.options(project.resolution).contains(targetFps)) ||
          (interpolate && !ExportFrameRate.supportsInterpolation(project.resolution, targetFps))) {
        return _failure('This resolution and frame-rate combination is unavailable.');
      }
      final baseFps = ExportFrameRate.interpolationBase(sourceRates);
      final generateFrames = interpolate && baseFps < targetFps;
      if (generateFrames) project = project.copyWith(fps: baseFps);
      final w = ratio >= 1 ? (size * ratio / 2).round() * 2 : size;
      final h = ratio >= 1 ? size : (size / ratio / 2).round() * 2;
      final bg = (project.backgroundColor.toARGB32() & 0xffffff)
          .toRadixString(16).padLeft(6, '0');
      final dir = publish ? await getApplicationDocumentsDirectory() : await getTemporaryDirectory();
      final exports = await Directory('${dir.path}/${publish ? "CutPro_Exports" : "CutPro_Preview"}')
          .create(recursive: true);
      final rate = project.exportBitrateKbps > 0 ? project.exportBitrateKbps : size * 6;
      await job.requireStorage(RenderJob.reservation(timeline.durationMs, rate));
      work = await exports.createTemp('render_');
      final names = <String>[];
      final colorFilter = _colorFilter(project);
      String? stagedLut;
      if (a.lutPath.isNotEmpty) {
        final lut = File(a.lutPath);
        if (!await lut.exists() || await lut.length() > 16 * 1024 * 1024 ||
            !RenderLook.validCube(await lut.readAsLines())) {
          return _failure('The imported 3D LUT is missing or invalid.');
        }
        stagedLut = (await lut.copy('${work.path}/grade.cube')).path;
      }
      final finishingFilters = look.filters(stagedLut: stagedLut);
      for (var i = 0; i < timeline.spans.length; i++) {
        final span = timeline.spans[i];
        final c = span.clip;
        final source = media[span.path]!;
        final audio = source.hasAudio;
        if (c.sourceStartMs < 0 || c.sourceEndMs <= c.sourceStartMs ||
            c.sourceEndMs > source.durationMs + 1 ||
            !c.speed.isFinite || c.speed < .25 || c.speed > 4 || !c.speedCurve.valid) {
          return _failure('Invalid clip timing or speed.');
        }
        final plan = ClipRenderFilters.forTimeline(project, timeline, i);
        if (c.transitionIn != 'None' && (i == 0 ||
            (plan.incoming == null && project.overlapAt(i) == 0))) {
          return _failure('A transition needs two clips and a longer duration.');
        }
        if (!plan.validCrop || !plan.animation.valid || !MotionPath(c.smartReframe).valid ||
            ![c.posX, c.posY, c.scale, c.rotationDeg, c.opacity]
                .every((value) => value.isFinite) ||
            c.scale < .4 || c.scale > 2.5 || c.opacity < .05 || c.opacity > 1 ||
            c.posX.abs() > .85 || c.posY.abs() > .85) {
          return _failure('Invalid crop, transform or keyframe settings on clip ${i+1}.');
        }
        final hasSound = audio && !c.isFrozen;
        final begin = .03 + .54 * i / timeline.spans.length;
        final end = .03 + .54 * (i + 1) / timeline.spans.length;
        var clipInput = ['-i', span.path];
        ReverseInput? reverse;
        var inputSeek = c.isFrozen ? span.frozenFrame : c.sourceStartMs;
        var segment = plan;
        var renderStart = begin;
        if (c.isReversed && !c.isFrozen && LongReverse.needsStaging(c.rawDurationMs, w, h, project.fps)) {
          renderStart = begin + (end - begin) * .5;
          reverse = await LongReverse.prepare(
            work: work, source: span.path, from: c.sourceStartMs, to: c.sourceEndMs,
            fps: project.fps, video: true, audio: hasSound,
            progressStart: begin, progressEnd: renderStart,
            reframe: c.smartReframe.isEmpty ? null :
                (sourceMs) => MotionPath(c.smartReframe).reframeFilter(w / h, sourceMs),
            encode: (args, stage, from, to, length) async {
              final result = await job.encode(args, stage, from, to, length);
              if (!ReturnCode.isSuccess(await result.getReturnCode())) {
                throw FormatException('Could not reverse clip ${i + 1}.');
              }
            },
          );
          inputSeek = 0;
          clipInput = reverse.arguments;
          final stagedClip = c.copyWith(sourceStartMs: 0, sourceEndMs: c.rawDurationMs,
            isReversed: false, smartReframe: const [], speedPoints: c.speedPoints);
          segment = ClipRenderFilters(VideoTimelineSpan(stagedClip, span.path, span.startMs),
            incoming: plan.incoming, outgoing: plan.outgoing);
        }
        final duration = _seconds(segment.durationMs);
        final name = 'segment_$i.mp4';
        final args = <String>[
          '-y', '-ss', _seconds(inputSeek),
          if (!c.isFrozen) ...['-t', _seconds(c.rawDurationMs)],
          ...clipInput,
          if (!hasSound) ...['-f','lavfi','-i','anullsrc=r=48000:cl=stereo'],
          '-filter_complex_threads','1','-filter_complex',
          segment.graph(w: w, h: h, fps: project.fps, background: bg,
            colorFilter: colorFilter, finishingFilters: finishingFilters),
          '-map','[v]','-map',hasSound?'0:a:0':'1:a:0',
          '-af',segment.audioFilter(hasAudio: hasSound),
          '-t',duration,'-c:v','libx264','-preset',
          if (project.textLayers.isNotEmpty || project.overlays.isNotEmpty)
            'superfast'
          else
            'veryfast',
          ..._videoRate(project.exportBitrateKbps),
          '-c:a','aac','-ar','48000','-ac','2','-movflags','+faststart','${work.path}/$name',
        ];
        final session = await job.encode(args, 'Rendering clip ${i+1} of ${timeline.spans.length}',
          renderStart, end, segment.durationMs);
        if (!ReturnCode.isSuccess(await session.getReturnCode())) {
          return _failure('Rendering failed for clip ${i+1}.');
        }
        if (reverse != null) await reverse.directory.delete(recursive: true);
        names.add(name);
      }
      final assembly = <String>[];
      for (var i = 0; i < names.length; i++) {
        final incoming = project.overlapAt(i);
        final outgoing = project.overlapAt(i + 1);
        final length = project.clips[i].effectiveDurationMs;
        final body = length - incoming - outgoing;
        final path = '${work.path}/${names[i]}';
        final progress = .57 + .15 * i / names.length;
        final progressHalf = .57 + .15 * (i + .5) / names.length;
        final progressEnd = .57 + .15 * (i + 1) / names.length;
        if (incoming == 0 && outgoing == 0) {
          assembly.add(names[i]);
        } else if (body * project.fps >= 500) {
          final name = 'body_$i.mp4';
          final ok = await _encodeAssemblyPart(
            job, [path], TransitionOverlap.bodyFilter(incoming, body, project.fps),
            body, '${work.path}/$name', project.exportBitrateKbps, progress, progressHalf,
          );
          if (!ok) return _failure('Could not assemble the video around transition ${i+1}.');
          assembly.add(name);
        }
        if (outgoing > 0) {
          final name = 'transition_$i.mp4';
          final ok = await _encodeAssemblyPart(
            job, [path, '${work.path}/${names[i+1]}'],
            TransitionOverlap.joinFilter(project.clips[i+1].transitionIn, length - outgoing, outgoing, project.fps),
            outgoing, '${work.path}/$name', project.exportBitrateKbps, progressHalf, progressEnd,
          );
          if (!ok) return _failure('Could not render transition ${i+1}.');
          assembly.add(name);
        }
      }
      final manifest = File('${work.path}/concat.txt');
      await manifest.writeAsString(assembly.map((n) => "file '$n'").join('\n'));
      output = File('${exports.path}/CutPro_${DateTime.now().microsecondsSinceEpoch}.mp4');
      final composition = generateFrames
          ? File('${work.path}/before_interpolation.mp4') : output;
      final needsLayers = project.textLayers.isNotEmpty || project.overlays.isNotEmpty || timedLooks.any((item) => item.startMs < timeline.durationMs);
      final assembled = needsLayers || audioTracks.isNotEmpty
          ? File('${work.path}/assembled.mp4') : composition;
      final layered = audioTracks.isEmpty ? composition
          : File('${work.path}/layered.mp4');
      final result = await job.encode(['-y','-f','concat',
        '-safe','1','-i',manifest.path,'-c','copy','-movflags','+faststart',assembled.path],
        'Joining timeline', .72, .76, timeline.durationMs);
      if (!ReturnCode.isSuccess(await result.getReturnCode())) {
        return _failure('Could not assemble rendered clips.');
      }
      const batchSize = 36;
      if (needsLayers) {
        final batchCount = math.max(1, (project.textLayers.length + batchSize - 1) ~/ batchSize);
        var visualInput = assembled.path;
        for (var batch = 0; batch < batchCount; batch++) {
        final args = <String>['-y','-i',visualInput];
        final captionTiles = <File>[];
        final filters = <String>[];
        var previous = '0:v:0';
        if (batch == 0) {
          final visible = timedLooks
              .where((item) => item.startMs < timeline.durationMs)
              .toList();
          if (visible.isNotEmpty) {
            filters.add(timedLookGraph(
              visible, input: '0:v:0', output: 'timedlooks',
            ));
            previous = 'timedlooks';
          }
        }
        var input = 1;
        for (final item in batch == 0 ? project.overlays : const <OverlayLayerItem>[]) {
          job.check();
          final layer = VisualLayer(item);
          if (item.sequenceDirectory != null) {
            args.addAll(PersonSequence.ffmpegInput(item));
          } else {
            var path = item.videoPath ?? item.imagePath;
            if (path == null) {
              final png = File('${work.path}/sticker_$input.png');
              await png.writeAsBytes(await layer.stickerPng(math.min(w, h)));
              path = png.path;
            }
            if (item.videoPath == null && (layer.animation.animatesOpacity || layer.animation.animatesMask || layer.animatesTransform)) {
              args.addAll(['-loop', '1', '-framerate', '${project.fps}', '-t', _seconds(item.endMs - item.startMs)]);
            }
            args.addAll(['-i', path]);
          }
          filters.add(layer.filter(input: input, previous: previous,
            width: w, height: h, timelineMs: timeline.durationMs, fps: project.fps));
          previous = 'video$input';
          input++;
        }
        for (final text in project.textLayers.skip(batch * batchSize).take(batchSize)) {
          job.check();
          final png = File('${work.path}/text_${batch}_$input.png');
          final animation = KeyframeCurve(text.keyframes);
          final track = MotionPath(text.objectMotion);
          final transforms = animation.animatesTransform || track.hasPose;
          final rasterText = transforms ? text.copyWith(rotationDeg: 0) : text;
          final tile = await TextOverlayLayout.pngTile(rasterText, w, h);
          await png.writeAsBytes(tile.bytes);
          captionTiles.add(png);
          final end = math.min(text.endMs, timeline.durationMs);
          final duration = end - text.startMs;
          final fade = TextOverlayLayout.fadeMs(text, timeline.durationMs);
          final fadesIn = const ['Fade', 'Fade in'].contains(text.animationType) && fade > 0;
          final fadesOut = const ['Fade', 'Fade out'].contains(text.animationType) && fade > 0;
          final pulses = text.animationType == 'Soft pulse';
          final animated = fadesIn || fadesOut || pulses || animation.animatesOpacity || transforms;
          args.addAll([
            if (animated) ...['-loop', '1', '-framerate', '${project.fps}', '-t', _seconds(duration)],
            '-i', png.path,
          ]);
          var source = '$input:v:0';
          if (animated) {
            final alpha = [
              'format=rgba',
              if (transforms)
                ...animatedLayerTransform(animation, width: tile.width, height: tile.height,
                  baseScale: text.scale, baseRotation: text.rotationDeg, motion: track),
              if (animation.animatesOpacity || pulses)
                "geq=r='r(X,Y)':g='g(X,Y)':b='b(X,Y)':a='alpha(X,Y)*(${animation.expression('opacity', 'T', 1)})${pulses ? '*(.84+.16*cos(2*PI*T))' : ''}'",
              if (fadesIn) "fade=t=in:d=${_seconds(fade)}:alpha=1",
              if (fadesOut) "fade=t=out:st=${_seconds(duration - fade)}:d=${_seconds(fade)}:alpha=1",
              "setpts=PTS-STARTPTS+${_seconds(text.startMs)}/TB",
            ];
            filters.add("[$source]${alpha.join(',')}[caption$input]");
            source = 'caption$input';
          }
          final next = 'textout$input';
          final clock = '(t-${_seconds(text.startMs)})';
          String step(int size, double start, {required bool x}) {
            if (text.objectMotion.isEmpty && text.keyframes.isEmpty) return '0';
            final offset = track.expression(clock, horizontal: x);
            final coordinate = animation.expression(x ? 'x' : 'y', clock, start);
            return '$size*(clip(($coordinate)+($offset),-1,1)-($start))/2';
          }
          final direction = TextOverlayLayout.slideDirection(text.animationType);
          final slide = direction.distanceSquared > 0 && fade > 0
            ? '${math.min(w, h) * .16}*pow(1-clip($clock/${_seconds(fade)},0,1),2)' : '0';
          final centerX = transforms ? '(${tile.width}-w)/2' : '0';
          final centerY = transforms ? '(${tile.height}-h)/2' : '0';
          final x = "x='${tile.left}+$centerX+${step(w, text.x, x: true)}+(${direction.dx})*$slide'";
          final y = "y='${tile.top}+$centerY+${step(h, text.y, x: false)}+(${direction.dy})*$slide'";
          filters.add("[$previous][$source]overlay=$x:$y:eof_action=repeat:repeatlast=1:enable='gte(t,${_seconds(text.startMs)})*lt(t,${_seconds(end)})'[$next]");
          previous = next;
          input++;
        }
        final visualOutput = batch + 1 == batchCount ? layered.path : '${work.path}/visual_$batch.mp4';
        args.addAll(['-filter_complex_threads','1','-filter_complex',filters.join(';'),
          '-map','[$previous]','-map','0:a:0','-c:v','libx264','-preset','veryfast',
          ..._videoRate(project.exportBitrateKbps),'-pix_fmt','yuv420p','-c:a','copy','-movflags','+faststart',visualOutput]);
        final overlay = await job.encode(args, 'Compositing layers and text',
          .76 + .16 * batch / batchCount, .76 + .16 * (batch + 1) / batchCount, timeline.durationMs);
        if (!ReturnCode.isSuccess(await overlay.getReturnCode())) {
          if (await output.exists()) await output.delete();
          return _failure('Visual layer rendering failed.');
        }
        for (final tile in captionTiles) {
          try { await tile.delete(); } on FileSystemException { /* render cleanup also reclaims this file */ }
        }
        if (visualInput != assembled.path) await File(visualInput).delete();
        visualInput = visualOutput;
        }
      }
      if (audioTracks.isNotEmpty) {
        final args = <String>['-y', '-i', (needsLayers ? layered : assembled).path];
        for (final track in audioTracks) {
          args.addAll(['-ss', _seconds(track.sourceStartMs), '-i', track.item.filePath]);
        }
        final neuralModel = audioTracks.any((track) => track.item.neuralDenoise > 0)
            ? await NeuralDenoise.stage(work) : null;
        final filters = AudioMixTrack.filterGraph(audioTracks, timeline.durationMs, neuralModel: neuralModel);
        args.addAll(['-filter_complex_threads', '1', '-filter_complex', filters.join(';'),
          '-map', '0:v:0', '-map', '[mix]', '-c:v', 'copy', '-c:a', 'aac',
          '-ar', '48000', '-ac', '2', '-movflags', '+faststart', composition.path]);
        final mix = await job.encode(args, 'Mixing audio', .92, .96, timeline.durationMs);
        if (!ReturnCode.isSuccess(await mix.getReturnCode())) {
          if (await output.exists()) await output.delete();
          return _failure('Could not mix the timeline audio.');
        }
      }
      if (generateFrames) {
        job.check();
        final generated = await job.encode([
          '-y', '-i', composition.path, '-filter_threads', '2',
          '-vf', ExportFrameRate.motionFilter(targetFps, timeline.durationMs),
          '-map', '0:v:0', '-map', '0:a:0',
          '-c:v', 'libx264', '-preset', 'veryfast',
          ..._videoRate(project.exportBitrateKbps), '-pix_fmt', 'yuv420p',
          '-c:a', 'copy', '-movflags', '+faststart', output.path,
        ], 'Generating intermediate frames', .96, .97, timeline.durationMs);
        if (!ReturnCode.isSuccess(await generated.getReturnCode())) {
          return _failure('Motion interpolation failed. Try standard conversion or a lower resolution.');
        }
      }
      if (!await output.exists() || await output.length() == 0) {
        if(await output.exists()) await output.delete();
        return _failure('Could not assemble rendered clips.');
      }
      job.check();
      job.report('Verifying encoded video', .97);
      final renderedProbe = await FFprobeKit.getMediaInformation(output.path);
      job.check();
      if (!RenderedVideoVerifier.matches(
        renderedProbe.getMediaInformation()?.getAllProperties(),
        width: w,
        height: h,
        fps: targetFps,
        timelineMs: project.totalTimelineMs,
        clipCount: project.clips.length,
      )) {
        await output.delete();
        return _failure('The rendered file did not match the export settings.');
      }
      retainOutput = true;
      if (!publish) {
        job.report('Preview ready', 1, cancellable: false);
        return GalleryExportResult(savedToGallery: false, filePath: output.path);
      }
      job.report('Saving to the CutPro album', .99, cancellable: false);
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
    } on RenderCancelled {
      return _failure('Render cancelled.');
    } on FormatException catch (error) {
      return _failure(error.message);
    } catch (_) {
      if(output != null && await output.exists()) await output.delete();
      return _failure('Video rendering failed. Check media format and available storage.');
    } finally {
      if (!retainOutput && output != null) {
        try { if (await output.exists()) await output.delete(); } on FileSystemException {
          // Cleanup can be retried when the app can write to storage.
        }
      }
      if(work != null) { try { await work.delete(recursive:true); } catch (_) {} }
    }
  }
}
