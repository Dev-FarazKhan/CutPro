import 'dart:io';
import 'dart:typed_data';

import 'package:ffmpeg_kit_flutter_new/ffprobe_kit.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

import 'editor_models.dart';
import 'theme.dart';
import 'timeline_media.dart';
import 'video_timeline.dart';

typedef ImportedClip = ({String path, String name, int durationMs});

typedef MediaSlot = ({ImportedClip clip, int sourceStartMs});

Future<List<ImportedClip>?> pickCutProClips(BuildContext context) async {
  final result = await _pickMedia(context);
  return result?.map((item) => item.clip).toList();
}

Future<List<MediaSlot>?> pickCutProSlots(BuildContext context, {
  required int count, required int durationMs,
}) => _pickMedia(context, requiredCount: count, slotDurationMs: durationMs);

Future<List<MediaSlot>?> _pickMedia(BuildContext context, {
  int? requiredCount, int? slotDurationMs,
}) => Navigator.of(context).push<List<MediaSlot>>(
      MaterialPageRoute(builder: (_) => MediaImportScreen(
        requiredCount: requiredCount, slotDurationMs: slotDurationMs,
      )),
    );

class MediaImportScreen extends StatefulWidget {
  const MediaImportScreen({super.key, this.requiredCount, this.slotDurationMs});
  final int? requiredCount;
  final int? slotDurationMs;

  @override
  State<MediaImportScreen> createState() => _MediaImportScreenState();
}

class _MediaImportScreenState extends State<MediaImportScreen> {
  final _media = TimelineMedia();
  final _clips = <ImportedClip>[];
  final _sourceStarts = <String, int>{};
  final _posterStarts = <String, int>{};
  bool get _ready => _clips.isNotEmpty &&
      (widget.requiredCount == null || _clips.length == widget.requiredCount);
  bool _busy = false;
  String? _message;
  double? _progress;

  @override
  void dispose() {
    _media.dispose();
    super.dispose();
  }

  Future<void> _browse({bool files = false}) async {
    setState(() {
      _busy = true;
      _message = null;
      _progress = null;
    });
    var unreadable = 0;
    var tooShort = 0;
    var overflow = 0;
    try {
      final selection = await FilePicker.pickFiles(
        type: files ? FileType.custom : FileType.video,
        allowedExtensions: files ? const ['mp4', 'mov', 'mkv', 'webm', 'm4v', 'avi', '3gp'] : null,
      );
      for (final item in selection) {
        if (!mounted) return;
        final path = item.path;
        if (path == null || !await File(path).exists()) {
          unreadable++;
          continue;
        }
        if (_clips.any((clip) => clip.path == path)) continue;
        if (_clips.length == widget.requiredCount) {
          overflow++;
          continue;
        }
        final info = (await FFprobeKit.getMediaInformation(path))
            .getMediaInformation();
        final duration = double.tryParse(info?.getDuration() ?? '');
        if (duration == null ||
            !duration.isFinite ||
            duration <= 0 ||
            !info!.getStreams().any((stream) => stream.getType() == 'video')) {
          unreadable++;
          continue;
        }
        if ((duration * 1000).floor() < (widget.slotDurationMs ?? 1)) {
          tooShort++;
          continue;
        }
        if (mounted) {
          setState(
            () => _clips.add((
              path: path,
              name: item.name,
              durationMs: widget.slotDurationMs == null
                  ? (duration * 1000).ceil()
                  : (duration * 1000).floor(),
            )),
          );
        }
      }
      if (mounted) {
        final messages = [
          if (unreadable > 0) '$unreadable video file(s) could not be read.',
          if (tooShort > 0)
            '$tooShort video(s) are shorter than ${((widget.slotDurationMs ?? 1) / 1000).toStringAsFixed(2)} s.',
          if (overflow > 0) 'Only ${widget.requiredCount} slots are available.',
        ];
        if (messages.isNotEmpty) setState(() => _message = messages.join(' '));
      }
    } catch (_) {
      if (mounted) {
        setState(() => _message = 'Could not open these video files.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _import() async {
    if (!_ready) return;
    setState(() {
      _busy = true;
      _progress = 0;
      _message = null;
    });
    Directory? storage;
    var retained = false;
    try {
      final documents = await getApplicationDocumentsDirectory();
      final root = await Directory('${documents.path}/CutPro_Media')
          .create(recursive: true);
      storage = await root.createTemp('import_');
      final result = <MediaSlot>[];
      for (final (index, source) in _clips.indexed) {
        if (!mounted) return;
        final extension =
            RegExp(r'\.[a-zA-Z0-9]{1,8}$').firstMatch(source.name)?.group(0) ??
            '.mp4';
        final destination = '${storage.path}/clip_$index$extension';
        final copied = await File(source.path).copy(destination);
        result.add((
          clip: (path: copied.path, name: source.name,
            durationMs: source.durationMs),
          sourceStartMs: _sourceStarts[source.path] ?? 0,
        ));
        if (mounted) setState(() => _progress = (index + 1) / _clips.length);
      }
      if (!mounted) return;
      retained = true;
      Navigator.of(context).pop(result);
    } catch (_) {
      if (mounted) {
        setState(
          () => _message =
              'Import could not finish. Check available storage and retry.',
        );
      }
    } finally {
      if (!retained && storage != null) {
        try {
          await storage.delete(recursive: true);
        } on FileSystemException {
          /* cache can reclaim it */
        }
      }
      if (mounted && !retained) setState(() => _busy = false);
    }
  }

  Widget _thumbnail(ImportedClip clip) => FutureBuilder<Uint8List?>(
    future: _media.thumbnail(
      VideoTimelineSpan(
        VideoClipSegment(
          id: clip.path,
          label: clip.name,
          sourceStartMs: 0,
          sourceEndMs: clip.durationMs,
        ),
        clip.path,
        0,
      ),
      timelineMs: _posterStarts[clip.path] ?? 0,
    ),
    builder: (context, state) => ClipRRect(
      borderRadius: BorderRadius.circular(CP.radiusS),
      child: SizedBox(
        width: 76,
        height: 48,
        child: state.data == null
            ? const ColoredBox(
                color: CP.surfaceHigh,
                child: Icon(Icons.movie_outlined, color: CP.textMed),
              )
            : Image.memory(
                state.data!,
                fit: BoxFit.cover,
                gaplessPlayback: true,
              ),
      ),
    ),
  );

  Widget _sourceWindow(ImportedClip clip, int duration) {
    final maxStart = clip.durationMs - duration;
    final start = _sourceStarts[clip.path] ?? 0;
    String seconds(int ms) => (ms / 1000).toStringAsFixed(3);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 9),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Source ${seconds(start)}–${seconds(start + duration)} s'),
          if (maxStart > 0)
            Slider(
              value: start.toDouble(),
              max: maxStart.toDouble(),
              label: seconds(start),
              onChanged: _busy ? null : (value) =>
                setState(() => _sourceStarts[clip.path] = value.round()),
              onChangeEnd: _busy ? null : (value) =>
                setState(() => _posterStarts[clip.path] = value.round()),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_busy,
    child: Scaffold(
      appBar: AppBar(title: const Text('Import Media')),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 10),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _clips.isEmpty ? 'Choose video files' : 'Clip order',
                      style: Theme.of(context).textTheme.titleLarge
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                  if (_clips.isNotEmpty && _clips.length != widget.requiredCount)
                    OutlinedButton.icon(
                      onPressed: _busy ? null : _browse,
                      icon: const Icon(Icons.add),
                      label: const Text('Browse'),
                    ),
                ],
              ),
            ),
            if (widget.requiredCount != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                child: Text(
                  '${_clips.length} of ${widget.requiredCount} videos selected',
                ),
              ),
            if (_busy) LinearProgressIndicator(value: _progress),
            if (_message != null)
              Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  _message!,
                  style: const TextStyle(color: CP.warning),
                ),
              ),
            Expanded(
              child: _clips.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          BrandButton(
                            onPressed: _busy ? null : _browse,
                            icon: Icons.video_library_outlined,
                            child: const Text('Browse videos'),
                          ),
                          const SizedBox(height: 8),
                          OutlinedButton.icon(
                            onPressed: _busy ? null : () => _browse(files: true),
                            icon: const Icon(Icons.folder_open_outlined),
                            label: const Text('Browse files'),
                          ),
                        ],
                      ),
                    )
                  : ReorderableListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      buildDefaultDragHandles: false,
                      itemCount: _clips.length,
                      onReorderItem: (oldIndex, newIndex) {
                        if (_busy) return;
                        setState(
                          () => _clips.insert(
                            newIndex,
                            _clips.removeAt(oldIndex),
                          ),
                        );
                      },
                      itemBuilder: (context, index) {
                        final clip = _clips[index];
                        return Card(
                          key: ValueKey(clip.path),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                            ListTile(
                            leading: _thumbnail(clip),
                            title: Text(
                              clip.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: Text(
                              widget.slotDurationMs == null
                                  ? '${(clip.durationMs / 1000).toStringAsFixed(1)} s'
                                  : 'Slot ${index + 1} · ${(widget.slotDurationMs! / 1000).toStringAsFixed(2)} s',
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  tooltip: 'Remove from import',
                                  icon: const Icon(Icons.close),
                                  onPressed: _busy
                                      ? null
                                      : () => setState(
                                          () => _clips.removeAt(index),
                                        ),
                                ),
                                if (!_busy)
                                  ReorderableDragStartListener(
                                    index: index,
                                    child: const Padding(
                                      padding: EdgeInsets.all(8),
                                      child: Icon(Icons.drag_handle),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          if (widget.slotDurationMs case final duration?)
                            _sourceWindow(clip, duration),
                          ]),
                        );
                      },
                    ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                width: double.infinity,
                child: BrandButton(
                  onPressed: _busy || !_ready ? null : _import,
                  icon: Icons.playlist_add,
                  child: Text(
                    _clips.length == 1
                        ? 'Import 1 clip'
                        : 'Import ${_clips.length} clips',
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
