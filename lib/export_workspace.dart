import 'dart:io';

import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import 'editor_models.dart';
import 'export_frame_rate.dart';
import 'gallery_export_service.dart';
import 'theme.dart';

class ExportSettingsScreen extends StatefulWidget {
  const ExportSettingsScreen({super.key, required this.project});
  final EditorProjectState project;

  @override
  State<ExportSettingsScreen> createState() => _ExportSettingsScreenState();
}

class _ExportSettingsScreenState extends State<ExportSettingsScreen> {
  late String _resolution = widget.project.resolution;
  late int _fps = widget.project.fps;
  late bool _interpolate = widget.project.interpolateFrames;
  late int _bitrate = widget.project.exportBitrateKbps;

  @override
  Widget build(BuildContext context) {
    final resolutions = <String>{
      '360p',
      '480p',
      '720p',
      '1080p',
      '1440p',
      '2160p',
      _resolution,
    };
    final rates = ExportFrameRate.options(_resolution);
    final selectedRate = rates.contains(_fps) ? _fps : 30;
    final canInterpolate = ExportFrameRate.supportsInterpolation(_resolution, selectedRate);
    final bitrates = <int>{0, 2000, 4000, 8000, 12000, 20000, 35000, _bitrate};
    return Scaffold(
      appBar: AppBar(title: const Text('Export')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 580),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(
                  widget.project.title,
                  style: Theme.of(context).textTheme.headlineSmall
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                Text(
                  'MP4 · H.264 · ${widget.project.aspectRatioLabel} · ${(widget.project.totalTimelineMs / 1000).toStringAsFixed(1)} s',
                  style: const TextStyle(color: CP.textMed),
                ),
                const SizedBox(height: 24),
                DropdownButtonFormField<String>(
                  key: ValueKey('resolution-$_resolution'),
                  initialValue: _resolution,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Resolution',
                    prefixIcon: Icon(Icons.high_quality_outlined),
                  ),
                  items: [
                    for (final value in resolutions)
                      DropdownMenuItem(value: value, child: Text(value)),
                  ],
                  onChanged: (value) {
                    if (value != null) setState(() => _resolution = value);
                  },
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<int>(
                  key: ValueKey('fps-$_resolution'),
                  initialValue: selectedRate,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Frame rate',
                    prefixIcon: Icon(Icons.speed_outlined),
                  ),
                  items: [
                    for (final value in ExportFrameRate.options('1080p'))
                      DropdownMenuItem(
                        value: value,
                        enabled: rates.contains(value),
                        child: Text(rates.contains(value)
                            ? '$value fps'
                            : '$value fps · requires 1080p or lower'),
                      ),
                  ],
                  onChanged: (value) {
                    if (value != null) setState(() => _fps = value);
                  },
                ),
                if (!rates.contains(120))
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('120 fps requires 1080p or lower'),
                    trailing: TextButton(
                      onPressed: () => setState(() {
                        _resolution = '1080p';
                        _fps = 120;
                      }),
                      child: const Text('Use 1080p'),
                    ),
                  ),
                if (canInterpolate)
                  DropdownButtonFormField<bool>(
                    initialValue: _interpolate,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Frame conversion'),
                    items: const [
                      DropdownMenuItem(value: false, child: Text('Standard')),
                      DropdownMenuItem(value: true, child: Text('Motion interpolation')),
                    ],
                    onChanged: (value) => setState(() => _interpolate = value ?? false),
                  ),
                if (selectedRate >= 90)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(canInterpolate && _interpolate
                        ? 'Estimates intermediate frames on the CPU. This may take much longer.'
                        : 'Repeats or drops frames to match the selected cadence.'),
                  ),
                const SizedBox(height: 14),
                DropdownButtonFormField<int>(
                  initialValue: _bitrate,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Video bitrate',
                    prefixIcon: Icon(Icons.data_usage),
                  ),
                  items: [
                    for (final value in bitrates)
                      DropdownMenuItem(
                        value: value,
                        child: Text(
                          value == 0
                              ? 'Automatic quality'
                              : '${(value / 1000).toStringAsFixed(1)} Mb/s',
                        ),
                      ),
                  ],
                  onChanged: (value) {
                    if (value != null) setState(() => _bitrate = value);
                  },
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(
                    _bitrate > 0
                        ? 'Estimated video size: ${(_bitrate * widget.project.totalTimelineMs / 8000000).toStringAsFixed(1)} MB (video only; excludes audio and container overhead).'
                        : 'Automatic quality: final file size depends on the rendered content.',
                    style: const TextStyle(color: CP.textMed),
                  ),
                ),
                if (_resolution == '2160p' || _fps >= 60)
                  const Padding(
                    padding: EdgeInsets.only(top: 10),
                    child: Text(
                      'Higher resolutions and frame rates can increase render time and storage use.',
                      style: TextStyle(color: CP.textMed),
                    ),
                  ),
                const SizedBox(height: 24),
                BrandButton(
                  onPressed: () => Navigator.pop(
                    context,
                    widget.project.copyWith(
                      resolution: _resolution,
                      fps: selectedRate,
                      interpolateFrames: canInterpolate && _interpolate,
                      exportBitrateKbps: _bitrate,
                    ),
                  ),
                  icon: Icons.download,
                  child: const Text('Render and save to Gallery'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class ExportReceiptScreen extends StatefulWidget {
  const ExportReceiptScreen({super.key, required this.result});
  final GalleryExportResult result;

  @override
  State<ExportReceiptScreen> createState() => _ExportReceiptScreenState();
}

class _ExportReceiptScreenState extends State<ExportReceiptScreen> {
  late final _player = VideoPlayerController.file(File(widget.result.filePath));
  late final Future<void> _ready = _player.initialize();

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(
        widget.result.savedToGallery ? 'Saved to Gallery' : 'Video rendered',
      ),
    ),
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                widget.result.savedToGallery ? 'CutPro album' : 'App storage',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 6),
              if (widget.result.message case final message?)
                Text(message, style: const TextStyle(color: CP.textMed)),
              const SizedBox(height: 18),
              FutureBuilder<void>(
                future: _ready,
                builder: (context, state) {
                  if (state.hasError) {
                    return const Text('Could not play the saved file here.');
                  }
                  if (state.connectionState != ConnectionState.done) {
                    return const LinearProgressIndicator();
                  }
                  return ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: MediaQuery.sizeOf(context).height * .52,
                    ),
                    child: Center(
                      child: AspectRatio(
                        aspectRatio: _player.value.aspectRatio,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(CP.radiusL),
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              VideoPlayer(_player),
                              Center(
                                child: ValueListenableBuilder<VideoPlayerValue>(
                                  valueListenable: _player,
                                  builder: (context, value, _) =>
                                      IconButton.filledTonal(
                                        tooltip: value.isPlaying
                                            ? 'Pause export'
                                            : 'Play export',
                                        icon: Icon(
                                          value.isPlaying
                                              ? Icons.pause
                                              : Icons.play_arrow,
                                        ),
                                        onPressed: () async {
                                          if (value.isPlaying) {
                                            await _player.pause();
                                          } else {
                                            if (value.position >=
                                                value.duration) {
                                              await _player.seekTo(
                                                Duration.zero,
                                              );
                                            }
                                            await _player.play();
                                          }
                                        },
                                      ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Done'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Back to editor'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
