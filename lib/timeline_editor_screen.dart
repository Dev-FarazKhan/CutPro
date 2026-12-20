import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:ffmpeg_kit_flutter_new/ffprobe_kit.dart';
import 'package:ffmpeg_kit_flutter_new/ffmpeg_kit.dart';
import 'package:ffmpeg_kit_flutter_new/return_code.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:video_player/video_player.dart';
import 'audio_mix.dart';
import 'srt_captions.dart';
import 'scene_detection.dart';
import 'auto_caption_review_screen.dart';
import 'caption_template.dart';
import 'motion_path.dart';
import 'object_tracking_dialog.dart';
import 'keyframe_curve.dart';
import 'keyframe_easing_editor.dart';
import 'media_import_screen.dart';
import 'theme.dart';
import 'long_reverse.dart';
import 'offline_caption_dialog.dart';
import 'offline_caption_data.dart';
import 'offline_image_dialog.dart';
import 'person_sequence.dart';
import 'offline_video_cutout_dialog.dart';
import 'silence_ranges.dart';
import 'speed_steps.dart';
import 'speed_curve.dart';
import 'speed_curve_editor.dart';
import 'editor_models.dart';
import 'editor_library.dart';
import 'export_workspace.dart';
import 'gallery_export_service.dart';
import 'text_overlay_renderer.dart';
import 'video_timeline.dart';
import 'clip_animation.dart';
import 'cutpro_fonts.dart';
import 'clip_render_filters.dart';
import 'render_progress_dialog.dart';
import 'render_job.dart';
import 'edited_playback_screen.dart';
import 'crop_workspace.dart';
import 'timeline_media.dart';
import 'timeline_range_edit.dart';
import 'render_look.dart';
import 'visual_layer.dart';
import 'canvas_item_gesture.dart';
import 'overlay_video_preview.dart';
import 'package:path_provider/path_provider.dart';

class TimelineEditorScreen extends StatefulWidget {
  const TimelineEditorScreen({
    super.key,
    required this.initialState,
    this.initialTool = TimelineTool.edit,
    this.onAutoSave,
  });

  final EditorProjectState initialState;
  final TimelineTool initialTool;

  /// CHANGE: called (debounced) after every edit and when the app goes to the
  /// background, so work is never lost if the app is closed or crashes.
  final ValueChanged<EditorProjectState>? onAutoSave;

  @override
  State<TimelineEditorScreen> createState() => _TimelineEditorScreenState();
}

class _TimelineEditorScreenState extends State<TimelineEditorScreen>
    with WidgetsBindingObserver {
  static const Color _bgDark = CP.bg;
  static const Color _surfaceCard = CP.panel;
  static const Color _surfaceElevated = CP.surfaceHigh;
  static const Color _accent = CP.primary;
  static const Color _accentLilac = CP.secondary;

  late EditorProjectState _state;
  late TimelineTool _activeTool;

  VideoPlayerController? _videoController;
  String? _previewPath;
  late VideoTimeline _videoTimeline;
  int _previewIndex = -1;
  int _previewRevision = 0;
  bool _previewBusy = false;
  Future<void> _previewQueue = Future<void>.value();
  bool _isVideoReady = false;
  bool _isPlaying = false;
  int _playheadMs = 0;
  int _selectedClipIndex = 0;
  String? _selectedTextId;
  String? _selectedOverlayId;
  String? _selectedAudioId;
  String? _selectedLookId;
  double _timelineZoom = 1.0;
  final _timelineTouches = <int, Offset>{};
  double? _pinchSpan;
  double _pinchStartZoom = 1;
  final _timelineScroll = ScrollController();
  final _timelineViewport = GlobalKey();
  final _rangeFeedback = ValueNotifier<({String lane, TimelineRange range, String label})?>(null);
  Timer? _rangeScrollTimer;
  void Function()? _cancelRangeDrag;
  void Function(double)? _moveRangeDrag;
  void Function()? _commitRangeDrag;
  final _timelineMedia = TimelineMedia();
  bool _timelineDragging = false;
  bool _timelineFollowing = false;
  double _timelineContentWidth = 0;
  Timer? _scrubTimer;
  int _pendingScrubMs = 0;
  bool _isExporting = false;
  bool _renderingPreview = false;
  RenderJob? _editedPreviewJob;
  File? _editedPreviewFile;
  EditorProjectState? _editedPreviewState;
  bool _detectingScenes = false;
  static const _mediaChannel = MethodChannel('cutpro/editor_media');
  String? _recordingPath;
  int _recordingStartMs = 0;
  bool _recordingBusy = false;
  bool _sentAudio = false;

  final stt.SpeechToText _speech = stt.SpeechToText();
  bool _speechAvailable = false;
  bool _isListeningCaptions = false;
  bool _captionFlowOpen = false;
  String _liveTranscript = '';

  final List<EditorProjectState> _undoStack = [];
  final List<EditorProjectState> _redoStack = [];

  final List<({bool isUser, String text})> _guideMessages = [
    (
    isUser: false,
    text:
    'Hi! I am the CutPro Feature Guide. Ask me how any tool works, such as dragging text, captions, splitting clips, speed, audio, effects, adjustments, transitions, keyframes, or saving to gallery.'
    ),
  ];

  static const _filters = GalleryExportService.filterPresets;

  static const _effects = RenderLook.effects;

  static final _transitions = ClipRenderFilters.transitionNames;

  static const List<String> _stickers = [
    '🔥',
    '⚡',
    '🎬',
    '🎯',
    '💥',
    '✨',
    '🚀',
    '🎤',
  ];

  static const List<Color> _bgColors = [
    Color(0xFF0A0C12),
    Color(0xFF161B2E),
    Color(0xFF241538),
    Color(0xFF0E2926),
    Color(0xFF2B1715),
    Colors.white,
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _state = widget.initialState;
    _activeTool = widget.initialTool;
    _videoTimeline = VideoTimeline(_state);
    unawaited(_seekToMs(0));
    _initSpeech();
    unawaited(_loadSavedFonts());
  }

  Future<void> _initSpeech() async {
    try {
      _speechAvailable = await _speech.initialize(
        onStatus: (status) {
          if (status == 'done' || status == 'notListening') {
            if (mounted) setState(() => _isListeningCaptions = false);
          }
        },
        onError: (_) {
          if (mounted) setState(() => _isListeningCaptions = false);
        },
      );
      if (mounted) setState(() {});
    } catch (_) {
      _speechAvailable = false;
    }
  }

  void _onVideoTick() {
    final player = _videoController;
    if (!mounted || player == null || !_isPlaying || _previewBusy ||
        _previewIndex < 0 || _previewIndex >= _videoTimeline.spans.length) {
      return;
    }
    final span = _videoTimeline.spans[_previewIndex];
    final sourceMs = player.value.position.inMilliseconds;
    final nextIndex = _previewIndex + 1;
    final nextStart = nextIndex == _videoTimeline.spans.length
        ? span.endMs : _videoTimeline.spans[nextIndex].startMs;
    final time = span.timelineAt(sourceMs);
    if (time >= nextStart || sourceMs >= span.clip.sourceEndMs ||
        player.value.isCompleted) {
      if (nextIndex == _videoTimeline.spans.length) {
        _isPlaying = false;
        unawaited(_seekToMs(_videoTimeline.durationMs));
      } else {
        unawaited(_seekToMs(_videoTimeline.spans[nextIndex].startMs));
      }
      return;
    }
    if (_playheadMs != time) {
      setState(() => _playheadMs = time);
      _followTimeline();
      _syncAudioPreview();
    }
  }

  void _refreshTimeline() {
    final previous = _videoTimeline;
    _videoTimeline = previous.forProject(_state);
    if (identical(previous, _videoTimeline)) return;
    final index = _videoTimeline.indexAt(_playheadMs);
    final oldIndex = previous.indexAt(_playheadMs);
    if (index < 0 || oldIndex < 0 || index != oldIndex || _previewBusy ||
        _playheadMs > _videoTimeline.durationMs) {
      unawaited(_seekToMs(_playheadMs));
      return;
    }
    final old = previous.spans[oldIndex];
    final next = _videoTimeline.spans[index];
    if (old.path != next.path || old.startMs != next.startMs ||
        old.clip.sourceStartMs != next.clip.sourceStartMs ||
        old.clip.sourceEndMs != next.clip.sourceEndMs ||
        old.clip.speed != next.clip.speed || !identical(old.clip.speedPoints, next.clip.speedPoints) ||
        old.clip.isReversed != next.clip.isReversed || old.clip.isFrozen != next.clip.isFrozen ||
        old.clip.freezeSourceMs != next.clip.freezeSourceMs || old.clip.volume != next.clip.volume ||
        old.clip.isMuted != next.clip.isMuted) {
      unawaited(_seekToMs(_playheadMs));
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _gestureTimer?.cancel();
    _autosaveTimer?.cancel();
    _scrubTimer?.cancel();
    _rangeScrollTimer?.cancel();
    _rangeFeedback.dispose();
    _timelineScroll.dispose();
    _timelineMedia.dispose();
    _invalidateEditedPreview();
    _flushGesture(notify: false); // never call setState inside dispose
    widget.onAutoSave?.call(_state); // final save
    _speech.stop();
    _videoController?.removeListener(_onVideoTick);
    _videoController?.dispose();
    if (Platform.isAndroid) unawaited(_stopNativeMedia());
    super.dispose();
  }

  // ---------------------------------------------------------------------
  // Undo / redo + autosave
  //
  // CHANGE: fixes the old bug where undoing a drag or a slider change did
  // nothing. Continuous edits (dragging, sliders) call _commitState with
  // recordUndo:false many times; we now remember the state from BEFORE the
  // first change (_gestureBase) and push that single snapshot to the undo
  // stack when the gesture ends (500 ms without a new change, or the next
  // normal edit, or an undo/redo press).
  // ---------------------------------------------------------------------
  static const int _maxUndoSteps = 100;

  EditorProjectState? _gestureBase;
  Timer? _gestureTimer;
  Timer? _autosaveTimer;

  void _pushUndo(EditorProjectState previous) {
    _undoStack.add(previous);
    if (_undoStack.length > _maxUndoSteps) _undoStack.removeAt(0);
    _redoStack.clear();
  }

  /// Finishes a running drag/slider gesture and records ONE undo step for it.
  void _flushGesture({bool notify = true}) {
    _gestureTimer?.cancel();
    _gestureTimer = null;
    final base = _gestureBase;
    if (base == null) return;
    _gestureBase = null;
    if (identical(base, _state)) return;
    if (notify && mounted) {
      setState(() => _pushUndo(base)); // refresh the undo/redo buttons
    } else {
      _pushUndo(base);
    }
  }

  void _scheduleAutosave() {
    _autosaveTimer?.cancel();
    _autosaveTimer = Timer(const Duration(milliseconds: 1200), () {
      widget.onAutoSave?.call(_state);
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState lifecycle) {
    // Save immediately when the app is minimised or about to be closed.
    if (lifecycle == AppLifecycleState.paused ||
        lifecycle == AppLifecycleState.inactive ||
        lifecycle == AppLifecycleState.detached) {
      _autosaveTimer?.cancel();
      if (_isPlaying) {
        _isPlaying = false;
        unawaited(_seekToMs(_playheadMs));
      }
      if (_recordingPath != null) unawaited(_toggleVoiceover());
      _flushGesture();
      widget.onAutoSave?.call(_state);
    }
  }

  void _commitState(EditorProjectState nextState, {bool recordUndo = true}) {
    final edits = <EditorTrack, bool>{
      EditorTrack.video: !identical(nextState.clips, _state.clips),
      EditorTrack.layers: !identical(nextState.overlays, _state.overlays),
      EditorTrack.text: !identical(nextState.textLayers, _state.textLayers),
      EditorTrack.audio: !identical(nextState.audioTracks, _state.audioTracks),
    };
    if (edits.entries.any((entry) => entry.value && _state.trackLocked(entry.key))) {
      _showToast('Unlock the track to edit its contents.');
      return;
    }
    if (recordUndo) {
      // A discrete command must not absorb a preceding slider gesture.
      _flushGesture(notify: false);
      if (!identical(_state, nextState)) _pushUndo(_state);
    } else {
      _gestureBase ??= _state;
      _gestureTimer?.cancel();
      _gestureTimer =
          Timer(const Duration(milliseconds: 500), () => _flushGesture());
    }
    final wasPlaying = _isPlaying;
    if (!identical(_state, nextState)) _invalidateEditedPreview();
    setState(() {
      _state = nextState;
      if (_requiresRenderedPreview) _isPlaying = false;
    });
    _refreshTimeline();
    if (wasPlaying && !_isPlaying && !_previewBusy) unawaited(_seekToMs(_playheadMs));
    _syncAudioPreview();
    _scheduleAutosave();
  }

  void _undo() {
    _flushGesture();
    if (_undoStack.isEmpty) return;
    _invalidateEditedPreview();
    final prev = _undoStack.removeLast();
    _redoStack.add(_state);
    setState(() {
      _state = prev;
      if (_selectedClipIndex >= _state.clips.length) {
        _selectedClipIndex = math.max(0, _state.clips.length - 1);
      }
    });
    _refreshTimeline();
    _syncAudioPreview();
    _scheduleAutosave();
  }

  void _redo() {
    _flushGesture();
    if (_redoStack.isEmpty) return;
    _invalidateEditedPreview();
    final next = _redoStack.removeLast();
    _undoStack.add(_state);
    setState(() {
      _state = next;
      if (_selectedClipIndex >= _state.clips.length) {
        _selectedClipIndex = math.max(0, _state.clips.length - 1);
      }
    });
    _refreshTimeline();
    _syncAudioPreview();
    _scheduleAutosave();
  }

  VideoClipSegment? get _selectedClip {
    if (_state.clips.isEmpty) return null;
    final safeIdx = _selectedClipIndex.clamp(0, _state.clips.length - 1);
    return _state.clips[safeIdx];
  }

  TextLayerItem? get _selectedText {
    if (_selectedTextId == null) return null;
    for (final item in _state.textLayers) {
      if (item.id == _selectedTextId) return item;
    }
    return null;
  }

  Future<void> _togglePlay() async {
    if (_videoTimeline.spans.isEmpty || _renderingPreview || _isExporting) return;
    if (!_isPlaying && _needsRenderedPlayback) {
      await _openRenderedPreview();
      return;
    }
    _isPlaying = !_isPlaying;
    await _seekToMs(
      _isPlaying && _playheadMs >= _videoTimeline.durationMs ? 0 : _playheadMs,
    );
  }

  Future<void> _seekToMs(int ms) {
    if (!mounted) return Future<void>.value();
    final time = ms.clamp(0, _videoTimeline.durationMs);
    final index = _videoTimeline.indexAt(time);
    final revision = ++_previewRevision;
    _previewBusy = true;
    _syncAudioPreview();
    setState(() => _playheadMs = time);
    _followTimeline();
    _previewQueue = _previewQueue.then((_) async {
      if (!mounted || revision != _previewRevision) return;
      VideoPlayerController? opening;
      var ready = false;
      try {
        await _videoController?.pause();
        if (index < 0 || !mounted || revision != _previewRevision) return;
        final span = _videoTimeline.spans[index];
        final clip = span.clip;
        if (_previewPath != span.path || _videoController == null ||
            _videoController!.value.hasError) {
          final next = VideoPlayerController.file(
            File(span.path), videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
          );
          opening = next;
          await next.initialize();
          if (!mounted || revision != _previewRevision) return;
          final old = _videoController;
          old?.removeListener(_onVideoTick);
          setState(() {
            _videoController = next;
            _previewPath = span.path;
            _isVideoReady = false;
          });
          opening = null;
          next.addListener(_onVideoTick);
          try {
            await old?.dispose();
          } catch (_) {
            // A retired player must not invalidate the replacement.
          }
        }
        if (!mounted || revision != _previewRevision) return;
        final player = _videoController!;
        _previewIndex = index;
        await player.seekTo(Duration(milliseconds: span.sourceAt(time)));
        if (!mounted || revision != _previewRevision) return;
        await player.setVolume(clip.isMuted ? 0.0 : clip.volume.clamp(0.0, 1.0));
        await player.setPlaybackSpeed(clip.speed.clamp(.25, 4.0));
        if (mounted && revision == _previewRevision && _isPlaying &&
            time < _videoTimeline.durationMs) {
          await player.play();
        }
        ready = !player.value.hasError;
      } catch (_) {
        if (mounted && revision == _previewRevision) {
          setState(() {
            _isPlaying = false;
            _isVideoReady = false;
          });
          _showToast('Could not open or play this clip.');
        }
      } finally {
        try {
          await opening?.dispose();
        } catch (_) {
          // Cleanup failures cannot poison the serial seek queue.
        }
        if (mounted && revision == _previewRevision) {
          setState(() {
            _previewBusy = false;
            _isVideoReady = ready && _videoController?.value.isInitialized == true &&
                _previewPath == (_videoTimeline.indexAt(_playheadMs) < 0
                    ? null
                    : _videoTimeline.spans[_videoTimeline.indexAt(_playheadMs)].path);
          });
          _syncAudioPreview();
        }
      }
    });
    return _previewQueue;
  }

  Future<void> _replaceSelectedVideo() async {
    final clip = _selectedClip;
    if (clip == null || _state.trackLocked(EditorTrack.video)) return;
    final original = _state;
    final index = _selectedClipIndex;
    final result = await pickCutProSlots(context, count: 1, durationMs: clip.rawDurationMs);
    if (!mounted || result == null || result.isEmpty ||
        !identical(original, _state) || index != _selectedClipIndex) {
      return;
    }
    final slot = result.single;
    final replacement = clip.withSourceWindow(
      path: slot.clip.path, name: slot.clip.name,
      startMs: slot.sourceStartMs, sourceDurationMs: slot.clip.durationMs,
      resetTracking: true,
    );
    _updateSelectedClip(replacement);
    await _seekToMs(_videoTimeline.spans[index].startMs);
  }

  Future<void> _appendVideo() async {
    if (_state.trackLocked(EditorTrack.video)) {
      _showToast('Unlock the video track before importing a clip.');
      return;
    }
    final result = await pickCutProClips(context);
    if (!mounted || result == null || result.isEmpty) return;
    final start = _videoTimeline.durationMs;
    final batch = DateTime.now().microsecondsSinceEpoch;
    _selectedClipIndex = _state.clips.length;
    _commitState(_state.copyWith(clips: [
      ..._state.clips,
      for (final (index, item) in result.indexed)
        VideoClipSegment(id: 'video_${batch}_$index', label: item.name, sourceStartMs: 0,
          sourceEndMs: item.durationMs, sourcePath: item.path),
    ]));
    await _seekToMs(start);
  }

  Future<String> _saveImportedMedia(String sourcePath) async {
    final root = await getApplicationDocumentsDirectory();
    final directory = await Directory('${root.path}/CutPro_Media').create(recursive: true);
    final extension = RegExp(r'\.[a-zA-Z0-9]{1,8}$').firstMatch(sourcePath)?.group(0) ?? '';
    final target = '${directory.path}/${DateTime.now().microsecondsSinceEpoch}$extension';
    return (await File(sourcePath).copy(target)).path;
  }

  void _moveSelectedClip(int offset) {
    if (_state.trackLocked(EditorTrack.video)) {
      _showToast('Unlock the video track to reorder clips.');
      return;
    }
    final target = _selectedClipIndex + offset;
    if (target < 0 || target >= _state.clips.length) return;
    final clips = [..._state.clips];
    final clip = clips.removeAt(_selectedClipIndex);
    clips.insert(target, clip);
    _selectedClipIndex = target;
    _commitState(_state.copyWith(clips: clips));
    unawaited(_seekToMs(_videoTimeline.spans[target].startMs));
  }

  Future<void> _trimSelectedClip() async {
    final clip = _selectedClip;
    if (clip == null || clip.rawDurationMs <= 300) return;
    if (clip.isFrozen || clip.keyframes.isNotEmpty) {
      _showToast('Remove the freeze or keyframes before trimming this clip.');
      return;
    }
    final original = _state;
    var range = RangeValues(clip.sourceStartMs.toDouble(), clip.sourceEndMs.toDouble());
    final result = await showDialog<RangeValues>(
      context: context,
      builder: (context) => StatefulBuilder(builder: (context, update) {
        return AlertDialog(
          title: const Text('Trim clip'),
          content: RangeSlider(
            values: range,
            min: clip.sourceStartMs.toDouble(),
            max: clip.sourceEndMs.toDouble(),
            labels: RangeLabels(_formatMs(range.start.round()), _formatMs(range.end.round())),
            onChanged: (value) => update(() => range = value),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
            FilledButton(
              onPressed: range.end - range.start < 300 ? null : () => Navigator.pop(context, range),
              child: const Text('Apply trim'),
            ),
          ],
        );
      }),
    );
    if (!mounted || result == null || !identical(_state, original)) return;
    _updateSelectedClip(clip.copyWith(
      sourceStartMs: result.start.round(),
      sourceEndMs: result.end.round(),
    ));
  }

  Future<void> _reviewSilenceRemoval() async {
    final clip = _selectedClip;
    if (clip == null || _detectingScenes || _isExporting || _renderingPreview) return;
    final index = _selectedClipIndex;
    final snapshot = _state;
    if (snapshot.trackLocked(EditorTrack.video) || clip.isReversed || clip.isFrozen ||
        clip.keyframes.isNotEmpty || clip.transitionIn != 'None' ||
        (index + 1 < snapshot.clips.length && snapshot.clips[index + 1].transitionIn != 'None')) {
      _showToast('Use silence removal on an unlocked forward clip without keyframes or adjacent transitions.');
      return;
    }
    final span = _videoTimeline.spans[index];
    setState(() => _detectingScenes = true);
    try {
      final session = await FFmpegKit.executeWithArguments([
        '-hide_banner', '-loglevel', 'info', '-nostats',
        '-ss', AudioMixTrack.seconds(clip.sourceStartMs),
        '-t', AudioMixTrack.seconds(clip.rawDurationMs), '-i', span.path,
        '-map', '0:a:0', '-vn', '-af', SceneDetection.silenceFilter, '-f', 'null', '-',
      ]);
      if (!ReturnCode.isSuccess(await session.getReturnCode())) {
        _showToast('Silence analysis requires readable audio on this clip.');
        return;
      }
      final detected = SilenceRanges.parse(await session.getAllLogsAsString() ?? '',
        clip.sourceStartMs, clip.sourceEndMs);
      if (!mounted || !identical(snapshot, _state)) return;
      if (detected.isEmpty) {
        _showToast('No quiet ranges found.');
        return;
      }
      if (detected.length > 100) {
        _showToast('Trim the clip before reviewing more than 100 detected ranges.');
        return;
      }
      final enabled = List<bool>.filled(detected.length, true);
      final edited = [...detected];
      final selected = await showDialog<List<ClipRange>>(
        context: context,
        builder: (context) => StatefulBuilder(builder: (context, update) => AlertDialog(
          title: const Text('Review detected silence'),
          content: SizedBox(width: 420, child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('Choose ranges to remove. Other tracks keep their timeline positions.'),
            Flexible(child: ListView.builder(shrinkWrap: true, itemCount: edited.length,
              itemBuilder: (context, index) {
                final base = detected[index];
                final range = edited[index];
                return Column(mainAxisSize: MainAxisSize.min, children: [
                  CheckboxListTile(value: enabled[index],
                    title: Text('${_formatMs(range.start - clip.sourceStartMs)} to ${_formatMs(range.end - clip.sourceStartMs)}'),
                    onChanged: (value) => update(() => enabled[index] = value ?? false)),
                  if (enabled[index]) RangeSlider(
                    min: base.start.toDouble(), max: base.end.toDouble(),
                    values: RangeValues(range.start.toDouble(), range.end.toDouble()),
                    onChanged: (value) => update(() => edited[index] =
                      (start: value.start.round(), end: value.end.round())),
                  ),
                ]);
              })),
          ])),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(context,
              [for (final (i, range) in edited.indexed) if (enabled[i] && range.end > range.start) range]),
              child: const Text('Remove selected')),
          ],
        )),
      );
      if (!mounted || selected == null || selected.isEmpty || !identical(snapshot, _state)) return;
      final kept = SilenceRanges.retain((start: clip.sourceStartMs, end: clip.sourceEndMs), selected);
      if (kept.isEmpty || kept.any((range) => (range.end - range.start) / clip.speed < 100)) {
        _showToast('Adjust the removal ranges to keep at least 100 ms in each surviving clip.');
        return;
      }
      final batch = DateTime.now().microsecondsSinceEpoch;
      final updated = snapshot.copyWith(clips: [...snapshot.clips]..replaceRange(index, index+1, [
        for (final (i, range) in kept.indexed)
          clip.copyWith(id: 'silence_${batch}_$i', sourceStartMs: range.start, sourceEndMs: range.end),
      ]));
      final end = updated.totalTimelineMs;
      if (updated.overlays.any((item) => item.endMs > end) ||
          updated.textLayers.any((item) => item.endMs > end) ||
          updated.audioTracks.any((item) => item.startMs >= end)) {
        _showToast('Move or shorten the timed layers that would extend past the edited timeline.');
        return;
      }
      _commitState(updated);
      _showToast('Removed the selected quiet ranges. Undo restores the original clip.');
    } catch (_) {
      _showToast('Could not analyse silence in this clip.');
    } finally {
      if (mounted) setState(() => _detectingScenes = false);
    }
  }

  Future<void> _detectAndSplitScenes({bool silence = false}) async {
    final clip = _selectedClip;
    if (clip == null || _detectingScenes || _isExporting) return;
    if (_state.trackLocked(EditorTrack.video)) {
      _showToast('Unlock the video track before splitting.');
      return;
    }
    if (clip.isReversed || clip.isFrozen || clip.keyframes.isNotEmpty) {
      _showToast('Analysis splitting requires a forward clip without keyframes.');
      return;
    }
    final index = _selectedClipIndex;
    final original = _state;
    final path = _videoTimeline.spans[index].path;
    setState(() => _detectingScenes = true);
    try {
      final session = await FFmpegKit.executeWithArguments([
        '-hide_banner', '-loglevel', 'info', '-nostats',
        '-ss', AudioMixTrack.seconds(clip.sourceStartMs),
        '-t', AudioMixTrack.seconds(clip.rawDurationMs), '-i', path,
        if (silence) ...['-map', '0:a:0', '-vn', '-af', SceneDetection.silenceFilter]
        else ...['-map', '0:v:0', '-an', '-vf', SceneDetection.filter],
        '-f', 'null', '-',
      ]);
      if (!ReturnCode.isSuccess(await session.getReturnCode())) {
        throw StateError('Scene analysis failed');
      }
      final cuts = SceneDetection.cutPoints(await session.getAllLogsAsString() ?? '', clip, silence: silence);
      if (!mounted || !identical(original, _state)) return;
      if (cuts.isEmpty) {
        _showToast(silence ? 'No silence boundaries found.' : 'No scene cuts found in the selected clip.');
        return;
      }
      if (cuts.length > 200) {
        _showToast('Too many cut points. Trim the clip before scanning again.');
        return;
      }
      final boundaries = [clip.sourceStartMs, ...cuts, clip.sourceEndMs];
      final batch = DateTime.now().microsecondsSinceEpoch;
      final replacement = [
        for (var i = 0; i < boundaries.length - 1; i++)
          clip.copyWith(
            id: 'scene_${batch}_$i', label: '${clip.label} · ${i + 1}',
            sourceStartMs: boundaries[i], sourceEndMs: boundaries[i + 1],
            transitionIn: i == 0 ? clip.transitionIn : 'None',
          ),
      ];
      final clips = [..._state.clips]..replaceRange(index, index + 1, replacement);
      _commitState(_state.copyWith(clips: clips));
      _showToast(silence
        ? 'Split at ${cuts.length} silence boundaries. All audio is retained.'
        : 'Split at ${cuts.length} scene cuts. Undo restores the clip.');
    } catch (_) {
      _showToast('Could not analyse the selected clip.');
    } finally {
      if (mounted) setState(() => _detectingScenes = false);
    }
  }

  void _splitSelectedClipAtPlayhead() {
    if (_state.clips.isEmpty) return;
    final idx = _selectedClipIndex.clamp(0, _state.clips.length - 1);
    final clip = _state.clips[idx];

    if (clip.isFrozen || clip.keyframes.isNotEmpty) {
      _showToast('Remove the freeze or keyframes before splitting this clip.');
      return;
    }
    final span = _videoTimeline.spans[idx];
    final sourceSplitMs = span.sourceAt(_playheadMs);
    const minSplit = 150;
    if (_playheadMs <= span.startMs || _playheadMs >= span.endMs ||
        sourceSplitMs - clip.sourceStartMs < minSplit ||
        clip.sourceEndMs - sourceSplitMs < minSplit) {
      _showToast('Move the playhead farther inside the clip before splitting.');
      return;
    }

    final firstPart = clip.copyWith(
      id: '${clip.id}_a_${DateTime.now().millisecondsSinceEpoch}',
      label: '${clip.label} (1)',
      sourceStartMs: clip.isReversed ? sourceSplitMs : clip.sourceStartMs,
      sourceEndMs: clip.isReversed ? clip.sourceEndMs : sourceSplitMs,
    );
    final secondPart = clip.copyWith(
      id: '${clip.id}_b_${DateTime.now().millisecondsSinceEpoch}',
      label: '${clip.label} (2)',
      sourceStartMs: clip.isReversed ? clip.sourceStartMs : sourceSplitMs,
      sourceEndMs: clip.isReversed ? sourceSplitMs : clip.sourceEndMs,
      transitionIn: 'None',
    );

    final updated = List<VideoClipSegment>.from(_state.clips)
      ..replaceRange(idx, idx + 1, [firstPart, secondPart]);

    _commitState(_state.copyWith(clips: updated));
    _showToast('Clip split into two parts.');
  }

  void _deleteSelectedClip() {
    if (_state.trackLocked(EditorTrack.video)) {
      _showToast('Unlock the video track before deleting a clip.');
      return;
    }
    if (_state.clips.length <= 1) {
      _showToast('At least one clip must remain on the timeline.');
      return;
    }
    final idx = _selectedClipIndex.clamp(0, _state.clips.length - 1);
    final updated = List<VideoClipSegment>.from(_state.clips)..removeAt(idx);
    setState(() => _selectedClipIndex = math.max(0, idx - 1));
    _commitState(_state.copyWith(clips: updated));
    _showToast('Clip deleted.');
  }

  void _duplicateSelectedClip() {
    if (_state.trackLocked(EditorTrack.video)) {
      _showToast('Unlock the video track before duplicating a clip.');
      return;
    }
    final clip = _selectedClip;
    if (clip == null) return;
    final idx = _selectedClipIndex.clamp(0, _state.clips.length - 1);
    final copy = clip.copyWith(
      id: 'dup_${DateTime.now().millisecondsSinceEpoch}',
      label: '${clip.label} Copy',
    );
    final updated = List<VideoClipSegment>.from(_state.clips)
      ..insert(idx + 1, copy);
    setState(() => _selectedClipIndex = idx + 1);
    _commitState(_state.copyWith(clips: updated));
    _showToast('Clip duplicated.');
  }

  void _updateSelectedClip(
      VideoClipSegment updatedClip, {
        bool recordUndo = true,
      }) {
    if (_state.clips.isEmpty) return;
    final idx = _selectedClipIndex.clamp(0, _state.clips.length - 1);
    final list = List<VideoClipSegment>.from(_state.clips);
    list[idx] = updatedClip;
    _commitState(_state.copyWith(clips: list), recordUndo: recordUndo);
  }

  void _updateTextItem(TextLayerItem updated, {bool recordUndo = true}) {
    final list = List<TextLayerItem>.from(_state.textLayers);
    final idx = list.indexWhere((t) => t.id == updated.id);
    if (idx < 0) return;
    list[idx] = updated;
    _commitState(_state.copyWith(textLayers: list), recordUndo: recordUndo);
  }

  void _saveCaptionRange(TextLayerItem item, int start, int end) {
    if (start < 0 || end > _videoTimeline.durationMs || end <= start) {
      _showToast('Choose an end after the start within the timeline.');
      return;
    }
    final overlaps = _state.textLayers.any((other) =>
        other.id != item.id && other.isCaption &&
        other.startMs < end && other.endMs > start);
    if (overlaps) {
      _showToast('This timing overlaps another caption.');
      return;
    }
    if (start != item.startMs || end != item.endMs) {
      _updateTextItem(item.copyWith(startMs: start, endMs: end, highlightedWord: -1));
    }
  }

  Future<void> _editCaptionRange(TextLayerItem item) async {
    var start = (item.startMs / 1000).toStringAsFixed(3);
    var end = (item.endMs / 1000).toStringAsFixed(3);
    await showDialog<void>(context: context, builder: (dialog) {
        String? error;
        return StatefulBuilder(builder: (context, update) => AlertDialog(
          title: const Text('Caption timing'),
          content: SingleChildScrollView(child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(initialValue: start, onChanged: (value) => start = value,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Start in seconds')),
              TextFormField(initialValue: end, onChanged: (value) => end = value,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'End in seconds')),
              if (error != null) Text(error!, style: const TextStyle(color: CP.danger)),
            ],
          )),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialog), child: const Text('Cancel')),
            FilledButton(onPressed: () {
              int? parse(String value) {
                final seconds = double.tryParse(value.trim().replaceAll(',', '.'));
                return seconds == null || !seconds.isFinite || seconds < 0 ||
                    seconds > _videoTimeline.durationMs / 1000
                    ? null : (seconds * 1000).round();
              }
              final from = parse(start);
              final to = parse(end);
              if (from == null || to == null || to <= from) {
                update(() => error = 'Enter a valid range within the timeline.');
                return;
              }
              if (_state.textLayers.any((other) => other.id != item.id &&
                  other.isCaption && other.startMs < to && other.endMs > from)) {
                update(() => error = 'This would overlap another caption.');
                return;
              }
              _saveCaptionRange(item, from, to);
              Navigator.pop(dialog);
            }, child: const Text('Apply')),
          ],
        ));
      });
  }

  void _deleteCaptions(Set<String> ids) {
    if (_state.trackLocked(EditorTrack.text)) {
      _showToast('Unlock the text track to delete captions.');
      return;
    }
    final remaining = _state.textLayers
        .where((item) => !item.isCaption || !ids.contains(item.id)).toList();
    if (remaining.length == _state.textLayers.length) return;
    if (ids.contains(_selectedTextId)) _selectedTextId = null;
    _commitState(_state.copyWith(textLayers: remaining));
  }

  Future<bool> _confirmCaptionDeletion(BuildContext context, int count) async =>
      await showDialog<bool>(context: context, builder: (dialog) => AlertDialog(
        title: Text('Delete $count captions?'),
        content: const Text('You can restore deleted captions with Undo.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialog, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(dialog, true), child: const Text('Delete captions')),
        ],
      )) ?? false;

  Future<void> _showCaptionsList() async {
    final marked = <String>{};
    var selecting = false;
    final row = await showModalBottomSheet<({TextLayerItem item, bool edit})>(
      context: context, showDragHandle: true, useSafeArea: true, isScrollControlled: true,
      builder: (sheet) => StatefulBuilder(builder: (context, refresh) {
        final captions = _state.textLayers.where((item) => item.isCaption).toList()
          ..sort((a, b) => a.startMs.compareTo(b.startMs));
        final locked = _state.trackLocked(EditorTrack.text);
        Future<void> deleteMany(Set<String> ids) async {
          if (ids.isEmpty || !await _confirmCaptionDeletion(context, ids.length) ||
              !mounted || !context.mounted) {
            return;
          }
          _deleteCaptions(ids);
          refresh(() => marked.removeAll(ids));
        }
        return SizedBox(height: MediaQuery.sizeOf(context).height * .58, child: Column(children: [
          ListTile(title: Text(selecting ? '${marked.length} selected' : 'Caption list'),
            trailing: Row(mainAxisSize: MainAxisSize.min, children: [
              if (captions.isNotEmpty && !locked)
                TextButton(onPressed: () => refresh(() {
                  selecting = !selecting;
                  marked.clear();
                }), child: Text(selecting ? 'Done' : 'Select')),
              if (captions.isNotEmpty && !locked)
                PopupMenuButton<String>(tooltip: 'Caption layer options',
                  onSelected: (_) => deleteMany(captions.map((item) => item.id).toSet()),
                  itemBuilder: (_) => const [PopupMenuItem(value: 'remove', child: Text('Remove caption layer'))]),
            ]),
          ),
          Expanded(child: captions.isEmpty
            ? const Center(child: Text('Generate or add a caption first.'))
            : ListView.builder(itemCount: captions.length, itemBuilder: (_, index) {
                final item = captions[index];
                final batch = item.generatedCaptionBatch;
                final group = batch == null ? <String>{} : {
                  for (final cue in captions)
                    if (cue.generatedCaptionBatch == batch) cue.id,
                };
                void mark() => refresh(() {
                  if (!marked.add(item.id)) marked.remove(item.id);
                });
                return ListTile(
                  leading: selecting ? Checkbox(value: marked.contains(item.id), onChanged: (_) => mark()) : null,
                  title: Text(item.text, maxLines: 2, textDirection: TextOverlayLayout.directionFor(item)),
                  subtitle: Text('${_formatMs(item.startMs)} – ${_formatMs(item.endMs)}'),
                  trailing: selecting || locked ? null : Row(mainAxisSize: MainAxisSize.min, children: [
                    IconButton(tooltip: 'Delete this caption', icon: const Icon(Icons.delete_outline),
                      onPressed: () {
                        _deleteCaptions({item.id});
                        refresh(() {});
                      }),
                    PopupMenuButton<String>(tooltip: 'Caption options',
                      onSelected: (action) {
                        if (action == 'edit') {
                          Navigator.pop(sheet, (item: item, edit: true));
                        } else {
                          unawaited(deleteMany(group));
                        }
                      },
                      itemBuilder: (_) => [
                        const PopupMenuItem(value: 'edit', child: Text('Edit caption text')),
                        if (group.isNotEmpty)
                          const PopupMenuItem(value: 'batch', child: Text('Delete generated group')),
                      ]),
                  ]),
                  onTap: selecting ? mark : () => Navigator.pop(sheet, (item: item, edit: false)),
                );
              })),
          if (selecting)
            SafeArea(top: false, child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
              TextButton(onPressed: marked.isEmpty ? null : () async {
                final template = await CaptionTemplate.pick(context);
                if (template != null && mounted && context.mounted) {
                  _applyCaptionTemplate(template, marked);
                  refresh(() {});
                }
              }, child: const Text('Style selected')),
              TextButton(onPressed: marked.isEmpty ? null : () => deleteMany({...marked}),
                child: const Text('Delete selected')),
            ])),
        ]));
      }),
    );
    if (!mounted || row == null) return;
    setState(() => _selectedTextId = row.item.id);
    await _seekToMs(row.item.startMs);
    if (mounted && row.edit) await _addOrEditTextDialog(existing: row.item, asCaption: true);
  }

  void _splitCaption(TextLayerItem item) {
    if (_playheadMs <= item.startMs || _playheadMs >= item.endMs) {
      _showToast('Move the playhead inside this caption before splitting.');
      return;
    }
    final right = item.copyWith(
      id: 'caption_${DateTime.now().microsecondsSinceEpoch}',
      startMs: _playheadMs, captionBatch: item.generatedCaptionBatch, highlightedWord: -1);
    _commitState(_state.copyWith(textLayers: [
      for (final cue in _state.textLayers)
        if (cue.id == item.id) ...[item.copyWith(endMs: _playheadMs, highlightedWord: -1), right]
        else cue,
    ]));
  }

  void _duplicateCaption(TextLayerItem item) {
    final start = item.endMs;
    final end = start + item.endMs - item.startMs;
    if (end > _videoTimeline.durationMs || _state.textLayers.any((other) =>
        other.isCaption && other.startMs < end && other.endMs > start)) {
      _showToast('Make room after the caption before duplicating.');
      return;
    }
    final copy = item.copyWith(id: 'caption_${DateTime.now().microsecondsSinceEpoch}',
        startMs: start, endMs: end, captionBatch: item.generatedCaptionBatch, highlightedWord: -1);
    _commitState(_state.copyWith(textLayers: [..._state.textLayers, copy]));
  }

  void _mergeCaption(TextLayerItem item) {
    final upcoming = _state.textLayers.where((other) => other.isCaption &&
        other.id != item.id && other.startMs >= item.endMs).toList()
      ..sort((a, b) => a.startMs.compareTo(b.startMs));
    if (upcoming.isEmpty) {
      _showToast('There is no next caption to merge.');
      return;
    }
    final next = upcoming.first;
    final merged = item.copyWith(text: item.text == next.text
        ? item.text : '${item.text} ${next.text}', endMs: next.endMs, highlightedWord: -1);
    _commitState(_state.copyWith(textLayers: [
      for (final cue in _state.textLayers)
        if (cue.id != next.id) cue.id == item.id ? merged : cue,
    ]));
  }

  bool get _requiresRenderedPreview =>
      RenderLook(_state.adjustments, _state.effectPreset).requiresRender ||
      (!_state.trackHidden(EditorTrack.layers) && _state.overlays.any((item) => VisualLayer(item).requiresRender)) ||
      (!_state.trackHidden(EditorTrack.audio) &&
        _state.audioTracks.any((item) => !item.isMuted && AudioMixTrack(item).processed)) ||
      _state.clips.any((clip) =>
      clip.isFrozen || clip.isReversed || clip.transitionIn != 'None' || clip.speedPoints.isNotEmpty ||
      clip.keyframes.isNotEmpty || clip.smartReframe.isNotEmpty ||
      [clip.cropLeft, clip.cropTop, clip.cropRight, clip.cropBottom].any((side) => side != 0));

  // Motion and hard-cut playback use the live player. Filters that the live
  // compositor cannot reproduce still use the explicit edited render.
  bool get _needsRenderedPlayback =>
      RenderLook(_state.adjustments, _state.effectPreset).requiresRender ||
      (!_state.trackHidden(EditorTrack.layers) &&
          _state.overlays.any((item) => VisualLayer(item).requiresRender)) ||
      (!_state.trackHidden(EditorTrack.audio) && _state.audioTracks.any(
          (item) => !item.isMuted && AudioMixTrack(item).processed)) ||
      _state.clips.any((clip) => clip.isFrozen || clip.isReversed ||
          clip.speedPoints.isNotEmpty || clip.smartReframe.isNotEmpty ||
          clip.keyframes.any((point) =>
              !const {'x', 'y', 'scale', 'rotation', 'opacity'}.contains(point.property)) ||
          [clip.cropLeft, clip.cropTop, clip.cropRight, clip.cropBottom]
              .any((side) => side != 0));

  void _closeToolOrEditor() {
    if (_isExporting) return;
    if (_activeTool != TimelineTool.edit) {
      setState(() => _activeTool = TimelineTool.edit);
    } else {
      Navigator.of(context).pop(_state);
    }
  }

  void _invalidateEditedPreview() {
    final job = _editedPreviewJob;
    if (job != null) unawaited(job.cancel());
    final file = _editedPreviewFile;
    _editedPreviewFile = null;
    _editedPreviewState = null;
    if (file != null) unawaited(_removePreview(file));
  }

  Future<void> _removePreview(File file) async {
    try {
      await file.delete();
    } on FileSystemException {
      // A file already removed by cache maintenance needs no further cleanup.
    }
  }

  Future<void> _openRenderedPreview() async {
    if (_renderingPreview || _isExporting || _recordingPath != null ||
        _recordingBusy || _videoTimeline.spans.isEmpty) {
      return;
    }
    final snapshot = _state;
    _isPlaying = false;
    setState(() => _renderingPreview = true);
    VideoPlayerController? preview;
    RenderJob? job;
    try {
      unawaited(_seekToMs(_playheadMs));
      var file = _editedPreviewFile;
      if (file == null || !identical(_editedPreviewState, snapshot) ||
          !await file.exists()) {
        if (!mounted || !identical(_state, snapshot)) return;
        final nextJob = RenderJob();
        job = nextJob;
        setState(() => _editedPreviewJob = nextJob);
        final result = await GalleryExportService.renderPreview(snapshot, nextJob);
        if (result.filePath.isEmpty) {
          if (mounted && identical(snapshot, _state) &&
              result.message != 'Render cancelled.') {
            _showToast(result.message ?? 'Could not render the preview.');
          }
          return;
        }
        file = File(result.filePath);
        if (!mounted || !identical(snapshot, _state)) {
          await _removePreview(file);
          return;
        }
        _editedPreviewFile = file;
        _editedPreviewState = snapshot;
        setState(() => _editedPreviewJob = null);
      }
      if (!mounted || !identical(snapshot, _state)) return;
      final player = VideoPlayerController.file(file);
      preview = player;
      await player.initialize();
      if (!mounted || !identical(snapshot, _state)) return;
      if (_playheadMs < player.value.duration.inMilliseconds) {
        await player.seekTo(Duration(milliseconds: _playheadMs));
      }
      if (!mounted || !identical(snapshot, _state)) return;
      await player.play();
      if (!mounted || !identical(snapshot, _state)) return;
      final position = await Navigator.of(context).push<Duration>(
        MaterialPageRoute(builder: (_) => EditedPlaybackScreen(player: player)),
      );
      if (mounted && position != null && identical(snapshot, _state)) {
        await _seekToMs(position.inMilliseconds);
      }
    } catch (_) {
      if (mounted && identical(snapshot, _state)) {
        _invalidateEditedPreview();
        _showToast('Could not play the edited preview.');
      }
    } finally {
      await preview?.dispose();
      if (mounted) {
        setState(() {
          _editedPreviewJob = null;
          _renderingPreview = false;
        });
      }
      job?.dispose();
    }
  }

  void _toggleReverse() {
    final clip = _selectedClip;
    if (clip == null || clip.isFrozen) return;
    if (!clip.isReversed && clip.rawDurationMs > LongReverse.maximumSourceMs) {
      _showToast('Trim or split this clip to two minutes before reversing.');
      return;
    }
    _updateSelectedClip(clip.copyWith(isReversed: !clip.isReversed));
    unawaited(_seekToMs(_playheadMs));
  }

  Future<void> _setFreezeDuration() async {
    final clip = _selectedClip;
    if (clip == null || !clip.isFrozen) return;
    final snapshot = _state;
    var seconds = clip.freezeDurationMs / 1000;
    final result = await showDialog<double>(context: context,
      builder: (context) => StatefulBuilder(builder: (context, update) => AlertDialog(
        title: const Text('Freeze duration'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('${seconds.toStringAsFixed(2)} seconds'),
          Slider(min: .25, max: 15, divisions: 59, value: seconds.clamp(.25, 15),
            onChanged: (value) => update(() => seconds = value)),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, seconds), child: const Text('Apply')),
        ],
      )));
    if (mounted && result != null && identical(snapshot, _state)) {
      _updateSelectedClip(clip.copyWith(freezeDurationMs: (result * 1000).round()));
    }
  }

  void _toggleFreeze() {
    final clip = _selectedClip;
    if (clip == null) return;
    final span = _videoTimeline.spans[_selectedClipIndex];
    _updateSelectedClip(clip.copyWith(isFrozen: !clip.isFrozen, freezeSourceMs: span.sourceAt(_playheadMs)));
    unawaited(_seekToMs(span.startMs));
  }

  Future<void> _importLut() async {
    try {
      final files = await FilePicker.pickFiles(type: FileType.custom, allowedExtensions: ['cube']);
      if (!mounted || files.isEmpty || files.first.path == null) return;
      final source = File(files.first.path!);
      if (await source.length() > 16 * 1024 * 1024 ||
          !RenderLook.validCube(await source.readAsLines())) {
        _showToast('Choose a valid .cube 3D LUT with size 2 to 64.');
        return;
      }
      final local = await _saveImportedMedia(source.path);
      if (!mounted) return;
      _commitState(_state.copyWith(adjustments: _state.adjustments.copyWith(lutPath: local)));
    } catch (_) {
      _showToast('Could not import this LUT.');
    }
  }

  Future<void> _editCrop() async {
    final clip = _selectedClip;
    if (clip == null || _state.trackLocked(EditorTrack.video)) return;
    final snapshot = _state;
    final span = _videoTimeline.spans[_selectedClipIndex];
    final time = _playheadMs.clamp(span.startMs, math.max(span.startMs, span.endMs - 1));
    final frame = _timelineMedia.thumbnail(span, timelineMs: time.toInt(), detailed: true);
    final edited = await showModalBottomSheet<VideoClipSegment>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (_) => CropWorkspace(clip: clip, frame: frame),
    );
    if (mounted && edited != null && identical(snapshot, _state)) _updateSelectedClip(edited);
  }

  Future<void> _editKeyframe([KeyframePoint? existing]) async {
    final clip = _selectedClip;
    if (clip == null) return;
    final snapshot = _state;
    final span = _videoTimeline.spans[_selectedClipIndex];
    if (existing == null && (_playheadMs < span.startMs || _playheadMs > span.endMs)) {
      _showToast('Move the playhead into the selected clip to add a keyframe.');
      return;
    }
    final animation = ClipAnimation(clip, span.startMs);
    var property = existing?.property ?? 'scale';
    if (!ClipAnimation.properties.containsKey(property)) property = 'scale';
    var value = existing?.value ?? animation.base(property);
    var easing = existing?.curveName ?? 'Ease In Out';
    var easeA = existing?.easeA ?? .25;
    var easeB = existing?.easeB ?? .75;
    if (!ClipAnimation.easing.contains(easing)) easing = 'Linear';
    final time = existing == null
      ? (_playheadMs - span.startMs).clamp(0, clip.effectiveDurationMs) : animation.localTime(existing);
    final result = await showDialog<KeyframePoint>(
      context: context,
      builder: (context) => StatefulBuilder(builder: (context, update) {
        final limits = ClipAnimation.properties[property]!;
        return AlertDialog(
          title: Text('Keyframe · ${_formatMs(time)}'),
          content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
            DropdownButtonFormField<String>(initialValue: property,
              decoration: const InputDecoration(labelText: 'Property'),
              items: [for (final entry in ClipAnimation.properties.entries)
                DropdownMenuItem(value: entry.key, child: Text(entry.value.label))],
              onChanged: (next) {
                if (next != null) update(() { property = next; value = animation.base(next); });
              }),
            Text(value.toStringAsFixed(2)),
            Slider(value: value.clamp(limits.min, limits.max), min: limits.min, max: limits.max,
              onChanged: (next) => update(() => value = next)),
            DropdownButtonFormField<String>(initialValue: easing,
              decoration: const InputDecoration(labelText: 'Easing into this keyframe'),
              items: [for (final name in ClipAnimation.easing) DropdownMenuItem(value: name, child: Text(name))],
              onChanged: (next) { if (next != null) update(() => easing = next); }),
            if (easing == 'Custom') KeyframeEasingEditor(a: easeA, b: easeB,
              onChange: (a,b) => update(() { easeA = a; easeB = b; })),
          ])),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
            if (existing != null) TextButton(onPressed: () => Navigator.pop(context, existing), child: const Text('Remove')),
            FilledButton(onPressed: () => Navigator.pop(context, KeyframePoint(
              id: existing?.id ?? 'kf_${DateTime.now().microsecondsSinceEpoch}',
              timeMs: time, value: value.clamp(limits.min, limits.max), property: property, curveName: easing,
              easeA: easeA, easeB: easeB,
            )), child: const Text('Save')),
          ],
        );
      }),
    );
    if (!mounted || result == null || !identical(snapshot, _state)) return;
    final updated = [
      for (final point in clip.keyframes)
        if (point.id != existing?.id && ((point.property ?? 'scale') != result.property ||
            animation.localTime(point) != time)) point,
      if (!identical(result, existing)) result,
    ];
    if (updated.length > 64) {
      _showToast('This clip supports up to 64 keyframes.');
      return;
    }
    _updateSelectedClip(clip.copyWith(keyframes: updated));
  }

  Future<void> _toggleLiveSpeechCaptions() async {
    if (_isListeningCaptions) {
      await _speech.stop();
      setState(() => _isListeningCaptions = false);
      if (_liveTranscript.trim().isNotEmpty) {
        _addCaptionChunksFromText(_liveTranscript.trim());
        _liveTranscript = '';
      }
      return;
    }

    final micStatus = await Permission.microphone.request();
    if (!micStatus.isGranted) {
      _showToast('Please grant microphone permission for voice captions.');
      return;
    }

    if (!_speechAvailable) {
      await _initSpeech();
    }
    if (!_speechAvailable) {
      _showToast('Speech recognition unavailable. Use Add Caption instead.');
      return;
    }

    setState(() {
      _isListeningCaptions = true;
      _liveTranscript = '';
    });

    await _speech.listen(
      onResult: (result) {
        if (!mounted) return;
        setState(() => _liveTranscript = result.recognizedWords);
        if (result.finalResult && result.recognizedWords.trim().isNotEmpty) {
          _addCaptionChunksFromText(result.recognizedWords.trim());
          setState(() {
            _liveTranscript = '';
            _isListeningCaptions = false;
          });
        }
      },
      listenOptions: stt.SpeechListenOptions(
        partialResults: true,
        cancelOnError: false,
      ),
    );
  }

  void _addCaptionChunksFromText(String rawText) {
    final words = rawText
        .split(RegExp(r'\s+'))
        .where((w) => w.trim().isNotEmpty)
        .toList();
    if (words.isEmpty) return;

    final chunks = <String>[];
    for (int i = 0; i < words.length; i += 5) {
      chunks.add(words.sublist(i, math.min(i + 5, words.length)).join(' '));
    }

    final existing = List<TextLayerItem>.from(_state.textLayers);
    int cursorMs = _playheadMs;
    const chunkDuration = 1800;
    String? lastId;

    for (final chunk in chunks) {
      final id =
          'cap_${DateTime.now().microsecondsSinceEpoch}_${existing.length}';
      lastId = id;
      existing.add(
        TextLayerItem(
          id: id,
          text: chunk,
          startMs: cursorMs,
          endMs: cursorMs + chunkDuration,
          isCaption: true,
          x: 0.0,
          y: 0.72,
          fontSize: 20,
          textColor: Colors.amberAccent,
        ),
      );
      cursorMs += chunkDuration;
    }

    setState(() => _selectedTextId = lastId);
    _commitState(_state.copyWith(textLayers: existing));
    _showToast('Added ${chunks.length} caption line(s).');
  }

  void _applyCaptionTemplate(CaptionTemplate template, Set<String> ids) {
    if (_state.trackLocked(EditorTrack.text) || ids.isEmpty) return;
    _commitState(_state.copyWith(textLayers: [
      for (final cue in _state.textLayers)
        if (cue.isCaption && ids.contains(cue.id)) template.apply(cue) else cue,
    ]));
  }

  Future<void> _captionStyles(TextLayerItem selected) async {
    if (_state.trackLocked(EditorTrack.text)) return;
    final template = await CaptionTemplate.pick(context);
    if (!mounted || template == null) return;
    final batch = selected.generatedCaptionBatch;
    final scope = batch == null ? 'one' : await showModalBottomSheet<String>(
      context: context, showDragHandle: true, useSafeArea: true,
      builder: (sheet) => Column(mainAxisSize: MainAxisSize.min, children: [
        ListTile(title: const Text('Selected caption'), onTap: () => Navigator.pop(sheet, 'one')),
        ListTile(title: const Text('All captions in this generated group'), onTap: () => Navigator.pop(sheet, 'batch')),
        ListTile(title: const Text('All generated captions'), onTap: () => Navigator.pop(sheet, 'all')),
      ]),
    );
    if (!mounted || scope == null) return;
    _applyCaptionTemplate(template, {
      for (final cue in _state.textLayers)
        if (scope == 'one' && cue.id == selected.id ||
            scope == 'batch' && cue.generatedCaptionBatch == batch ||
            scope == 'all' && cue.generatedCaptionBatch != null) cue.id,
    });
  }

  Future<void> _offlineAutomaticCaptions() async {
    if (!Platform.isAndroid || _captionFlowOpen || _isExporting ||
        _renderingPreview || _recordingPath != null) {
      return;
    }
    if (_videoTimeline.spans.isEmpty) return;
    if (_state.trackLocked(EditorTrack.text)) {
      _showToast('Unlock the text and captions track first.');
      return;
    }
    final clip = _selectedClip;
    final snapshot = _state;
    final span = clip != null && !clip.isFrozen && !clip.isReversed &&
        clip.effectiveDurationMs <= 300000
        ? _videoTimeline.spans[_selectedClipIndex]
        : null;
    OfflineCaptionOptions? previous;
    setState(() => _captionFlowOpen = true);
    try {
      while (mounted && identical(snapshot, _state)) {
        final status = await offlineCaptionChannel.invokeMapMethod<String, Object?>('status');
        if (!mounted) return;
        if (status?['supported'] != true) {
          _showToast(status?['reason'] as String? ??
              'This device cannot run offline captions.');
          return;
        }
        final installedModels = {
          'tiny': status?['tinyInstalled'] == true,
          'base': status?['baseInstalled'] == true,
          'small': status?['smallInstalled'] == true,
        };
        var language = previous?.language ?? 'en';
        var model = previous?.model ?? 'tiny';
        var presentation = previous?.presentation ?? CaptionPresentation.phrases;
        var fullTimeline = span == null || (previous?.fullTimeline ?? true);
        var removingModel = false;
        CaptionTemplate? initialCaptionTemplate;
        final options = await showModalBottomSheet<OfflineCaptionOptions>(
          context: context,
          showDragHandle: true,
          useSafeArea: true,
          isScrollControlled: true,
          builder: (context) => StatefulBuilder(
            builder: (context, update) {
              final installed = installedModels[model] == true;
              return SafeArea(
                top: false,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('Auto Captions', style: Theme.of(context).textTheme.headlineSmall),
                      const SizedBox(height: 6),
                      Text(installed
                          ? 'The model is installed. Your audio stays on this device.'
                          : 'Download a speech model once. Your audio stays on this device.'),
                      const SizedBox(height: 16),
                      DropdownButtonFormField<String>(
                        initialValue: language,
                        decoration: const InputDecoration(labelText: 'Spoken language'),
                        items: const [
                          DropdownMenuItem(value: 'auto', child: Text('Detect language')),
                          DropdownMenuItem(value: 'en', child: Text('English')),
                          DropdownMenuItem(value: 'ur', child: Text('Urdu · اردو')),
                        ],
                        onChanged: removingModel ? null : (value) => update(() {
                          language = value ?? 'en';
                          model = language == 'ur' ? (installedModels['small'] == true && status?['smallEligible'] == true ? 'small' : 'base') : 'tiny';
                        }),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<bool>(
                        initialValue: fullTimeline,
                        decoration: const InputDecoration(labelText: 'Audio source'),
                        items: [
                          const DropdownMenuItem(value: true, child: Text('Full timeline mix')),
                          if (span != null)
                            const DropdownMenuItem(value: false, child: Text('Selected clip')),
                        ],
                        onChanged: (value) => update(() => fullTimeline = value ?? true),
                      ),
                      if (span == null)
                        const Padding(
                          padding: EdgeInsets.only(top: 6),
                          child: Text('Selected-clip mode needs a forward clip of up to five minutes.'),
                        ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        key: ValueKey(language),
                        initialValue: model,
                        isExpanded: true,
                        decoration: const InputDecoration(labelText: 'Model'),
                        items: const [
                          DropdownMenuItem(value: 'tiny', child: Text('Tiny · 32 MB')),
                          DropdownMenuItem(value: 'base', child: Text('Base · 60 MB')),
                          DropdownMenuItem(value: 'small', child: Text('Small · 190 MB')),
                        ],
                        onChanged: removingModel ? null : (value) => update(() => model = value ?? 'tiny'),
                      ),
                      if (model == 'small')
                        const Padding(
                          padding: EdgeInsets.only(top: 8),
                          child: Text('Small may recognize Urdu more accurately. It needs about 1.1 GiB of available memory.'),
                        ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<CaptionPresentation>(
                        initialValue: presentation,
                        decoration: const InputDecoration(labelText: 'Caption display'),
                        items: const [
                          DropdownMenuItem(value: CaptionPresentation.phrases, child: Text('Readable phrases')),
                          DropdownMenuItem(value: CaptionPresentation.highlight, child: Text('Highlight within phrases')),
                          DropdownMenuItem(value: CaptionPresentation.words, child: Text('Individual words')),
                        ],
                        onChanged: (value) => update(() => presentation = value ?? CaptionPresentation.phrases),
                      ),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.subtitles_outlined),
                        title: const Text('Caption template'),
                        subtitle: Text(initialCaptionTemplate?.label ?? 'Clean White'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () async {
                          final chosen = await CaptionTemplate.pick(context, current: initialCaptionTemplate);
                          if (context.mounted && chosen != null) {
                            update(() => initialCaptionTemplate = chosen);
                          }
                        },
                      ),
                      BrandButton(
                        onPressed: removingModel ? null : () => Navigator.pop(context, (
                          language: language, model: model, presentation: presentation,
                          install: !installed, fullTimeline: fullTimeline,
                        )),
                        icon: installed ? Icons.closed_caption_outlined : Icons.download,
                        child: Text(installed ? 'Generate captions' : 'Download & generate'),
                      ),
                      if (installed)
                        TextButton(
                          onPressed: removingModel ? null : () async {
                            final removing = model;
                            update(() => removingModel = true);
                            try {
                              await offlineCaptionChannel.invokeMethod<void>('remove', {'model': removing});
                              if (context.mounted) update(() => installedModels[removing] = false);
                            } on PlatformException catch (error) {
                              if (mounted) _showToast(error.message ?? 'Could not remove the model.');
                            } finally {
                              if (context.mounted) update(() => removingModel = false);
                            }
                          },
                          child: const Text('Remove downloaded model'),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        );
        if (!mounted || options == null || !identical(snapshot, _state)) return;
        previous = options;
        _isPlaying = false;
        await _seekToMs(_playheadMs);
        if (!mounted) return;
        final outcome = await showDialog<OfflineCaptionOutcome>(
          context: context, barrierDismissible: false,
          builder: (_) => OfflineCaptionDialog(span: span, project: snapshot, options: options),
        );
        if (!mounted || outcome == null || !identical(snapshot, _state)) return;
        if (outcome.cancelled) continue;
        final data = outcome.result;
        final error = outcome.message ??
            (data?.cues.isEmpty == true
                ? 'No speech was found. Check the clip has audible speech, or choose a different audio source.'
                : null);
        if (error != null) {
          final retry = await showDialog<bool>(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text('Could not generate captions'),
              content: Text(error),
              actions: [
                TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Close')),
                FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Retry')),
              ],
            ),
          );
          if (retry == true) continue;
          return;
        }
        if (data == null) return;
        final batch = DateTime.now().microsecondsSinceEpoch;
        final generated = [
          for (final (index, cue) in data.cues.indexed)
            TextLayerItem(
              id: 'asr_${batch}_$index', text: cue.text,
              startMs: cue.startMs, endMs: cue.endMs, isCaption: true, captionBatch: '$batch',
              writingDirection: options.language == 'ur' ? 'Right to left' : 'Auto',
              animationType: cue.animated ? 'Slide Up' : 'None',
              highlightedWord: cue.highlightedWord,
            ),
        ];
        final review = await Navigator.of(context).push<AutoCaptionReviewResult>(
          MaterialPageRoute(
            builder: (_) => AutoCaptionReviewScreen(
              data: data,
              initialTemplate: initialCaptionTemplate,
              layers: generated,
              existingLayers: snapshot.textLayers,
              timelineDurationMs: _videoTimeline.durationMs,
            ),
          ),
        );
        if (!mounted || review == null || review.layers.isEmpty ||
            !identical(snapshot, _state)) {
          return;
        }
        _commitState(_state.copyWith(textLayers: [
          for (final layer in _state.textLayers)
            if (!review.replacedIds.contains(layer.id)) layer,
          ...review.layers,
        ]));
        setState(() => _selectedTextId = review.layers.first.id);
        await _seekToMs(review.layers.first.startMs);
        _showToast('Applied ${review.layers.length} captions.');
        return;
      }
    } on PlatformException catch (error) {
      _showToast(error.message ?? 'Offline speech recognition was unavailable.');
    } finally {
      if (mounted) setState(() => _captionFlowOpen = false);
    }
  }

  Future<void> _importCaptions() async {
    try {
      final files = await FilePicker.pickFiles(type: FileType.custom, allowedExtensions: ['srt']);
      if (!mounted || files.isEmpty || files.first.path == null) return;
      final cues = SrtCaptions.decode(await File(files.first.path!).readAsString());
      if (!mounted) return;
      if (cues.any((cue) => cue.text.length > 4000 || cue.startMs >= _videoTimeline.durationMs)) {
        _showToast('A caption is too long or starts past the end of the timeline.');
        return;
      }
      final batch = DateTime.now().microsecondsSinceEpoch;
      _commitState(_state.copyWith(textLayers: [
        ..._state.textLayers,
        for (final (index, cue) in cues.indexed)
          TextLayerItem(id: 'srt_${batch}_$index', text: cue.text, startMs: cue.startMs,
            endMs: cue.endMs, isCaption: true, y: .72, fontSize: 20, animationType: 'None'),
      ]));
      _showToast('Imported ${cues.length} captions.');
    } on FormatException catch (error) {
      _showToast(error.message);
    } catch (_) {
      _showToast('Could not open the subtitle file.');
    }
  }

  Future<void> _exportCaptions() async {
    final duration = _videoTimeline.durationMs;
    final captions = _state.textLayers.where((item) => item.isCaption && item.startMs < duration);
    if (captions.isEmpty) {
      _showToast('Add a caption before exporting subtitles.');
      return;
    }
    try {
      final srt = SrtCaptions.encode(captions.map((item) => (
        startMs: item.startMs, endMs: math.min(item.endMs, duration), text: item.text,
      )));
      final path = await FilePicker.saveFile(
        dialogTitle: 'Export captions', fileName: 'CutPro_Captions.srt',
        bytes: Uint8List.fromList(utf8.encode(srt)),
      );
      if (path != null) _showToast('Captions exported.');
    } catch (_) {
      _showToast('Could not save the subtitles.');
    }
  }

  Future<void> _loadSavedFonts() async {
    try {
      await Future.wait(_state.textLayers.map((item) => CutProFonts.load(item.fontFamily, item.customFontPath)));
    } catch (_) {
      _showToast('A saved custom font could not be opened.');
    }
    if (mounted) setState(() {});
  }

  Future<({String family, String path})?> _chooseCustomFont() async {
    try {
      final files = await FilePicker.pickFiles(type: FileType.custom, allowedExtensions: ['ttf', 'otf']);
      if (!mounted || files.isEmpty || files.first.path == null) return null;
      final input = File(files.first.path!);
      if (await input.length() > 20 * 1024 * 1024) throw const FormatException('Font too large');
      final family = 'CutProFont_${DateTime.now().microsecondsSinceEpoch}';
      final saved = await _saveImportedMedia(input.path);
      await CutProFonts.load(family, saved);
      return (family: family, path: saved);
    } catch (_) {
      _showToast('Choose a readable TTF or OTF font under 20 MB.');
      return null;
    }
  }

  Future<void> _addOrEditTextDialog({
    TextLayerItem? existing,
    bool asCaption = false,
  }) async {
    final textCtrl = TextEditingController(text: existing?.text ?? '');
    double fontSize = (existing?.fontSize ?? (asCaption ? 20.0 : 24.0)).clamp(8.0, 100.0);
    var family = existing?.fontFamily ?? 'sans-serif';
    var customFont = existing?.customFontPath ?? '';
    const families = ['sans-serif', 'serif', 'monospace'];
    var bold = (existing?.fontWeight.value ?? FontWeight.normal.value) >= FontWeight.bold.value;
    var italic = existing?.isItalic ?? false;
    var lineHeight = (existing?.lineHeight ?? 1.2).clamp(.8, 2.0);
    var spacing = (existing?.letterSpacing ?? .5).clamp(-2.0, 10.0);
    var alignment = existing?.paragraphAlign ?? 'Center';
    var direction = existing?.writingDirection ?? 'Auto';
    const animations = TextOverlayLayout.animations;
    var animation = animations.contains(existing?.animationType) ? existing!.animationType : 'None';
    Color textColor =
        existing?.textColor ?? (asCaption ? Colors.amberAccent : Colors.white);

    final saved = await showDialog<TextLayerItem>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          backgroundColor: _surfaceCard,
          title: Text(
            existing == null
                ? (asCaption ? 'Add Caption' : 'Add Text')
                : 'Edit Text',
          ),
          content: SingleChildScrollView(child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                maxLength: 4000,
                maxLines: 3,
                controller: textCtrl,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: asCaption ? 'Caption text' : 'Text content',
                  hintText: 'Type your text...',
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Text('Size', style: TextStyle(fontSize: 12)),
                  Expanded(
                    child: Slider(
                      value: fontSize,
                      min: 8,
                      max: 100,
                      activeColor: _accent,
                      onChanged: (v) => setDlg(() => fontSize = v),
                    ),
                  ),
                  Text('${fontSize.round()}'),
                ],
              ),
              OutlinedButton.icon(
                icon: const Icon(Icons.search),
                label: Text(customFont.isEmpty ? 'Font · $family' : 'Choose built-in font'),
                onPressed: () async {
                  final value = await openEditorLibrary(ctx, title: 'Fonts', options: families, selected: family, fonts: true);
                  if (ctx.mounted && value != null) setDlg(() { family = value; customFont = ''; });
                },
              ),
              TextButton.icon(
                onPressed: () async {
                  final font = await _chooseCustomFont();
                  if (!ctx.mounted || font == null) return;
                  setDlg(() { family = font.family; customFont = font.path; });
                },
                icon: const Icon(Icons.font_download_outlined),
                label: Text(customFont.isEmpty ? 'Import TTF or OTF' : 'Replace imported font'),
              ),
              Wrap(spacing: 8, children: [
                FilterChip(label: const Text('Bold'), selected: bold,
                  onSelected: (value) => setDlg(() => bold = value)),
                FilterChip(label: const Text('Italic'), selected: italic,
                  onSelected: (value) => setDlg(() => italic = value)),
              ]),
              OutlinedButton.icon(icon: const Icon(Icons.motion_photos_on_outlined),
                label: Text(animation == 'None' ? 'Choose animation' : animation),
                onPressed: () async {
                  final motion = await openEditorLibrary(ctx, title: 'Text animations', options: animations,
                    selected: animation, icon: Icons.motion_photos_on_outlined);
                  if (ctx.mounted && motion != null) setDlg(() => animation = motion);
                }),
              ExpansionTile(title: const Text('Typography'), children: [
                DropdownButtonFormField<String>(initialValue: alignment, isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Paragraph alignment'),
                  items: [for (final value in TextOverlayLayout.alignments)
                    DropdownMenuItem(value: value, child: Text(value))],
                  onChanged: (value) => setDlg(() => alignment = value ?? alignment)),
                DropdownButtonFormField<String>(initialValue: direction, isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Writing direction'),
                  items: [for (final value in TextOverlayLayout.directions)
                    DropdownMenuItem(value: value, child: Text(value))],
                  onChanged: (value) => setDlg(() => direction = value ?? direction)),
                Text('Line height ${lineHeight.toStringAsFixed(2)}'),
                Slider(min: .8, max: 2, value: lineHeight, onChanged: (value) => setDlg(() => lineHeight = value)),
                Text('Letter spacing ${spacing.toStringAsFixed(1)}'),
                Slider(min: -2, max: 10, value: spacing, onChanged: (value) => setDlg(() => spacing = value)),
              ]),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  Colors.white,
                  Colors.amberAccent,
                  _accent,
                  _accentLilac,
                  Colors.pinkAccent,
                ].map((c) {
                  final active = textColor == c;
                  return GestureDetector(
                    onTap: () => setDlg(() => textColor = c),
                    child: CircleAvatar(
                      radius: 14,
                      backgroundColor: c,
                      child: active
                          ? const Icon(Icons.check,
                          size: 16, color: Colors.black)
                          : null,
                    ),
                  );
                }).toList(),
              ),
            ],
          )),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final clean = textCtrl.text.trim();
                if (clean.isEmpty) return;
                final start = existing?.startMs ?? _playheadMs;
                final end = existing?.endMs ??
                    math.min(_state.totalTimelineMs, start + 3000);
                Navigator.pop(
                  ctx,
                  (existing ??
                      TextLayerItem(
                        id: 'txt_${DateTime.now().microsecondsSinceEpoch}',
                        text: clean,
                        startMs: start,
                        endMs: end > start ? end : start + 2500,
                        isCaption: asCaption,
                        x: 0.0,
                        y: asCaption ? 0.72 : 0.25,
                      ))
                      .copyWith(
                    text: clean,
                    fontSize: fontSize,
                    lineHeight: lineHeight,
                    letterSpacing: spacing,
                    paragraphAlign: alignment,
                    writingDirection: direction,
                    objectMotion: existing?.objectMotion ?? const [],
                    keyframes: existing?.keyframes ?? const [],
                    fontFamily: family,
                    customFontPath: customFont,
                    fontWeight: bold ? FontWeight.bold : FontWeight.normal,
                    isItalic: italic,
                    animationType: animation,
                    textColor: textColor,
                  ),
                );
              },
              child: const Text('Done'),
            ),
          ],
        ),
      ),
    );

    if (saved == null || !mounted) return;
    final list = List<TextLayerItem>.from(_state.textLayers);
    final idx = list.indexWhere((t) => t.id == saved.id);
    if (idx >= 0) {
      list[idx] = saved;
    } else {
      list.add(saved);
    }
    setState(() => _selectedTextId = saved.id);
    _commitState(_state.copyWith(textLayers: list));
  }

  void _syncAudioPreview() {
    if (!Platform.isAndroid) return;
    final tracks = <Map<String, Object>>[];
    if (_isPlaying && !_previewBusy && !_state.trackHidden(EditorTrack.audio)) {
      for (final item in _state.audioTracks) {
        final track = AudioMixTrack(item);
        if (!track.activeAt(_playheadMs)) continue;
        tracks.add({
          'id': item.id, 'path': item.filePath, 'position': track.sourceAt(_playheadMs),
          'gain': track.gainAt(_playheadMs), 'speed': item.speed,
        });
      }
    }
    if (tracks.isEmpty && !_sentAudio) return;
    _sentAudio = tracks.isNotEmpty;
    unawaited(_sendAudioPreview(tracks));
  }

  Future<void> _sendAudioPreview(List<Map<String, Object>> tracks) async {
    try {
      await _mediaChannel.invokeMethod<void>('syncAudio', tracks);
    } on PlatformException catch (_) {
      if (mounted) _showToast('An audio track could not be previewed.');
    }
  }

  Future<void> _stopNativeMedia() async {
    try {
      await _mediaChannel.invokeMethod<void>('stopMedia');
    } on PlatformException catch (_) {
      // Activity teardown also releases native media.
    }
  }

  Future<int> _audioDuration(String path) async {
    final session = await FFprobeKit.getMediaInformation(path);
    final info = session.getMediaInformation();
    if (info == null || !info.getStreams().any((stream) => stream.getType() == 'audio')) return 0;
    final seconds = double.tryParse(info.getDuration() ?? '');
    return seconds != null && seconds.isFinite && seconds > 0 ? (seconds * 1000).round() : 0;
  }

  void _insertAudio(String path, String title, int start, int duration) {
    final track = AudioTrackItem(
      id: 'audio_${DateTime.now().microsecondsSinceEpoch}', title: title,
      filePath: path, startMs: start, durationMs: duration, fadeInMs: 0, fadeOutMs: 0,
      volume: 1,
    );
    _commitState(_state.copyWith(audioTracks: [..._state.audioTracks, track]));
  }

  Future<void> _pickAudioTrack() async {
    final res = await FilePicker.pickFiles(type: FileType.audio);
    if (!mounted || res.isEmpty) return;
    final picked = res.first;
    final path = picked.path;
    if (path == null) return;
    try {
      final duration = await _audioDuration(path);
      if (duration <= 0) throw StateError('Unreadable audio');
      final local = await _saveImportedMedia(path);
      if (!mounted) return;
      final start = math.min(_playheadMs, math.max(0, _videoTimeline.durationMs - 1));
      _insertAudio(local, picked.name, start, duration);
    } catch (_) {
      _showToast('Could not import this audio file.');
    }
  }

  Future<void> _extractAudioFromClip() async {
    final clip = _selectedClip;
    if (clip == null) return;
    if (clip.isReversed || clip.isFrozen || clip.speedPoints.isNotEmpty) {
      _showToast('Detach audio from a forward, moving clip.');
      return;
    }
    final span = _videoTimeline.spans[_selectedClipIndex];
    final original = _state;
    if (await _audioDuration(span.path) <= 0) {
      _showToast('The selected clip has no readable audio.');
      return;
    }
    if (!mounted || !identical(original, _state)) return;
    final extracted = AudioTrackItem(
      id: 'extracted_${DateTime.now().microsecondsSinceEpoch}',
      title: clip.label,
      filePath: span.path,
      startMs: span.startMs,
      durationMs: clip.effectiveDurationMs,
      sourceStartMs: clip.sourceStartMs,
      speed: clip.speed,
      volume: clip.volume.clamp(0.0, 1.0),
      isMuted: clip.isMuted,
      fadeInMs: 0,
      fadeOutMs: 0,
      isExtracted: true,
    );
    final clips = [..._state.clips];
    clips[_selectedClipIndex] = clip.copyWith(isMuted: true);
    _commitState(_state.copyWith(clips: clips, audioTracks: [..._state.audioTracks, extracted]));
  }

  Future<void> _toggleVoiceover() async {
    if (_recordingBusy || !Platform.isAndroid) return;
    setState(() => _recordingBusy = true);
    try {
      final current = _recordingPath;
      if (current != null) {
        _recordingPath = null;
        await _mediaChannel.invokeMethod<void>('stopRecording');
        final duration = await _audioDuration(current);
        if (!mounted) return;
        if (duration <= 0) throw StateError('Empty recording');
        _insertAudio(current, 'Voiceover', _recordingStartMs, duration);
        return;
      }
      if (_videoTimeline.durationMs <= 0 || _playheadMs >= _videoTimeline.durationMs) {
        _showToast('Move the playhead inside the timeline to record.');
        return;
      }
      final access = await Permission.microphone.request();
      if (!mounted || !access.isGranted) return;
      _isPlaying = false;
      await _seekToMs(_playheadMs);
      if (!mounted) return;
      final dir = await getApplicationDocumentsDirectory();
      if (!mounted) return;
      final path = '${dir.path}/voiceover_${DateTime.now().microsecondsSinceEpoch}.m4a';
      _recordingStartMs = _playheadMs;
      await _mediaChannel.invokeMethod<void>('startRecording', path);
      _recordingPath = path;
      if (!mounted) await _stopNativeMedia();
    } catch (_) {
      _showToast('Could not save the voiceover.');
    } finally {
      if (mounted) setState(() => _recordingBusy = false);
    }
  }

  Future<void> _showWaveform(AudioTrackItem item) async {
    Directory? scratch;
    try {
      final root = await getTemporaryDirectory();
      scratch = await root.createTemp('cutpro_waveform_');
      final png = File('${scratch.path}/waveform.png');
      final mix = AudioMixTrack(item);
      final length = math.min(item.durationMs, _videoTimeline.durationMs - item.startMs);
      if (!mix.valid || length <= 0) {
        _showToast('This audio track has no active timeline range.');
        return;
      }
      final result = await FFmpegKit.executeWithArguments([
        '-y', '-ss', AudioMixTrack.seconds(mix.sourceStartMs),
        '-t', AudioMixTrack.seconds((length * item.speed).round()), '-i', item.filePath,
        '-filter_complex',
        '[0:a:0]${AudioMixTrack.tempo(item.speed)},showwavespic=s=640x160:split_channels=1:colors=0x22D3EE[v]',
        '-map', '[v]', '-frames:v', '1', png.path,
      ]);
      if (!ReturnCode.isSuccess(await result.getReturnCode()) || !await png.exists()) {
        throw StateError('Waveform rendering failed');
      }
      final pixels = await png.readAsBytes();
      if (!mounted) return;
      await showDialog<void>(context: context, builder: (context) => AlertDialog(
        title: Text('Waveform · ${item.title}'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Image.memory(pixels),
          Text('Source signal · ${_formatMs(item.startMs)} to ${_formatMs(item.startMs + length)}'),
        ]),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close'))],
      ));
    } catch (_) {
      _showToast('Could not read the audio waveform.');
    } finally {
      if (scratch != null) {
        try { await File('${scratch.path}/waveform.png').delete(); } on FileSystemException {
          // The waveform may never have been written.
        }
        try { await scratch.delete(); } on FileSystemException {
          // The temporary folder is eligible for cache cleanup.
        }
      }
    }
  }

  Future<void> _editAudio(AudioTrackItem original) async {
    var item = original;
    final edited = await showDialog<AudioTrackItem>(
      context: context,
      builder: (context) => StatefulBuilder(builder: (context, change) {
        final duration = item.durationMs.clamp(1, 10000).toDouble();
        final end = math.max(1, _videoTimeline.durationMs - 1).toDouble();
        return AlertDialog(
          title: Text(item.title),
          content: SingleChildScrollView(child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Start ${_formatMs(item.startMs)}'),
              Slider(max: end, value: item.startMs.clamp(0, end).toDouble(),
                onChanged: (v) => change(() => item = item.copyWith(startMs: v.round()))),
              Text('Volume ${(item.volume * 100).round()}%'),
              Slider(value: item.volume.clamp(0, 1).toDouble(),
                onChanged: (v) => change(() => item = item.copyWith(volume: v))),
              if (item.automation.isEmpty && _playheadMs >= item.startMs && _playheadMs <= item.startMs + item.durationMs)
                TextButton.icon(
                  onPressed: item.volumeKeyframes.length >= MotionPath.maximumPoints - 1 ? null : () {
                    final local = _playheadMs - item.startMs;
                    final keys = [
                      ...item.volumeKeyframes.where((point) => point.timeMs != local),
                      MotionPoint(local, item.volume, 0),
                    ]..sort((a, b) => a.timeMs.compareTo(b.timeMs));
                    change(() => item = item.copyWith(volumeKeyframes: keys));
                  },
                  icon: const Icon(Icons.add),
                  label: const Text('Key volume at playhead'),
                ),
              if (item.volumeKeyframes.isNotEmpty)
                Wrap(spacing: 6, children: [
                  for (final point in item.volumeKeyframes)
                    InputChip(
                      label: Text('${_formatMs(point.timeMs)} · ${(point.x * 100).round()}%'),
                      onDeleted: () => change(() => item = item.copyWith(volumeKeyframes:
                        item.volumeKeyframes.where((key) => key.timeMs != point.timeMs).toList())),
                    ),
                ]),
              Text('Fade in ${item.fadeInMs} ms'),
              Slider(max: duration, value: item.fadeInMs.clamp(0, duration).toDouble(),
                onChanged: (v) => change(() => item = item.copyWith(fadeInMs: v.round()))),
              Text('Fade out ${item.fadeOutMs} ms'),
              Slider(max: duration, value: item.fadeOutMs.clamp(0, duration).toDouble(),
                onChanged: (v) => change(() => item = item.copyWith(fadeOutMs: v.round()))),
              Text('Bass EQ ${item.bassDb.toStringAsFixed(1)} dB'),
              Slider(min: -12, max: 12, value: item.bassDb.clamp(-12, 12),
                onChanged: (v) => change(() => item = item.copyWith(bassDb: v))),
              Text('Treble EQ ${item.trebleDb.toStringAsFixed(1)} dB'),
              Slider(min: -12, max: 12, value: item.trebleDb.clamp(-12, 12),
                onChanged: (v) => change(() => item = item.copyWith(trebleDb: v))),
              Text('Compression ${(item.compression * 100).round()}%'),
              Slider(value: item.compression.clamp(0, 1),
                onChanged: (v) => change(() => item = item.copyWith(compression: v))),
              Text('AI voice cleanup ${(item.neuralDenoise * 100).round()}%'),
              Slider(value: item.neuralDenoise.clamp(0, 1),
                onChanged: (v) => change(() => item = item.copyWith(neuralDenoise: v))),
              Text('Noise reduction ${(item.noiseReduction * 100).round()}%'),
              Slider(value: item.noiseReduction.clamp(0, 1),
                onChanged: (v) => change(() => item = item.copyWith(noiseReduction: v))),
              SwitchListTile(title: const Text('Duck under source audio'), value: item.duckUnderSource,
                onChanged: (v) => change(() => item = item.copyWith(duckUnderSource: v))),
              TextButton.icon(onPressed: () => _showWaveform(item),
                icon: const Icon(Icons.graphic_eq), label: const Text('View waveform')),
              SwitchListTile(title: const Text('Mute'), value: item.isMuted,
                onChanged: (v) => change(() => item = item.copyWith(isMuted: v))),
            ],
          )),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
            TextButton(onPressed: () => Navigator.pop(context, original), child: const Text('Remove')),
            FilledButton(onPressed: () => Navigator.pop(context, item.copyWith()), child: const Text('Apply')),
          ],
        );
      }),
    );
    if (!mounted || edited == null) return;
    _commitState(_state.copyWith(audioTracks: [
      for (final track in _state.audioTracks)
        if (track.id != original.id) track else if (!identical(edited, original)) edited,
    ]));
  }

  Future<void> _saveToGalleryAndFinish() async {
    if (_isExporting || _renderingPreview || _recordingPath != null || _recordingBusy) return;
    if (_isPlaying) await _togglePlay();
    if (!mounted || _isExporting) return;
    final settings = await Navigator.of(context).push<EditorProjectState>(MaterialPageRoute(
      builder: (_) => ExportSettingsScreen(project: _state),
    ));
    if (!mounted || settings == null || _isExporting) return;
    _commitState(settings);
    setState(() => _isExporting = true);
    final result = await showDialog<GalleryExportResult>(
      context: context, barrierDismissible: false,
      builder: (_) => RenderProgressDialog(
        run: (job) => GalleryExportService.exportVideoToGallery(project: settings, job: job),
      ),
    );
    if (!mounted) return;
    setState(() => _isExporting = false);
    if (result == null) return;
    if (result.filePath.isEmpty) {
      _showToast(result.message ?? 'Could not save video to Gallery.');
      return;
    }
    if (result.savedToGallery) {
      final saved = _state.copyWith(savedGalleryPath: result.filePath, lastModified: DateTime.now());
      setState(() => _state = saved);
      widget.onAutoSave?.call(saved);
    }
    final done = await Navigator.of(context).push<bool>(MaterialPageRoute(
      builder: (_) => ExportReceiptScreen(result: result),
    ));
    if (mounted && done == true) Navigator.of(context).pop(_state);
  }

  String _answerFeatureQuestion(String rawQuery) {
    final q = rawQuery.toLowerCase();
    if (q.contains('text') || q.contains('drag') || q.contains('move')) {
      return 'After adding text or a sticker, drag it directly with your finger on the preview canvas. You can also select a text layer and fine-tune X and Y with sliders.';
    }
    if (q.contains('caption') || q.contains('voice') || q.contains('mic')) {
      return 'Open Captions and tap Auto Captions to transcribe the clip or timeline. Use Voice Caption to dictate, or Add Caption to type manually.';
    }
    if (q.contains('split') || q.contains('cut') || q.contains('trim')) {
      return 'Move the playhead where you want to cut on the timeline and tap Split. You can then delete or duplicate either part.';
    }
    if (q.contains('speed') || q.contains('fast') || q.contains('slow')) {
      return 'Select Speed in the bottom toolbar and use the slider to adjust playback speed from 0.25x to 3.0x.';
    }
    if (q.contains('audio') || q.contains('sound') || q.contains('volume')) {
      return 'Use Audio to import an audio file or extract audio from the clip, and use Volume to adjust clip loudness or mute.';
    }
    if (q.contains('effect') ||
        q.contains('adjust') ||
        q.contains('transition') ||
        q.contains('keyframe')) {
      return 'Use Effects, Adjust, Transitions, or Keyframes in the bottom toolbar to customize motion, color, and clip entries.';
    }
    if (q.contains('background') || q.contains('bg') || q.contains('ratio')) {
      return 'Use Background to change the canvas background color behind your video.';
    }
    if (q.contains('export') || q.contains('save') || q.contains('gallery')) {
      return 'Open Export and tap Save Video to save your video to the gallery.';
    }
    return 'Ask me about dragging text, captions, splitting clips, speed, audio, effects, adjustments, transitions, keyframes, or saving to gallery.';
  }

  void _openGuideChatbot() {
    final inputCtrl = TextEditingController();
    final quickPrompts = [
      'How do I drag text?',
      'How do captions work?',
      'How do I split or change speed?',
      'How do I save to gallery?',
    ];

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _surfaceCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            void sendPrompt(String text) {
              final clean = text.trim();
              if (clean.isEmpty) return;
              final reply = _answerFeatureQuestion(clean);
              setState(() {
                _guideMessages.add((isUser: true, text: clean));
                _guideMessages.add((isUser: false, text: reply));
              });
              setSheetState(() {});
              inputCtrl.clear();
            }

            return Padding(
              padding: EdgeInsets.only(
                left: 16,
                right: 16,
                top: 14,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 14,
              ),
              child: SizedBox(
                height: MediaQuery.of(ctx).size.height * 0.62,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: _accent.withValues(alpha: 0.22),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.auto_awesome,
                              color: _accent, size: 18),
                        ),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Text(
                            'CutPro Feature Guide',
                            style: TextStyle(
                                fontSize: 15, fontWeight: FontWeight.bold),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => Navigator.pop(ctx),
                        ),
                      ],
                    ),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: quickPrompts
                            .map(
                              (q) => Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: ActionChip(
                              backgroundColor: _surfaceElevated,
                              label: Text(q,
                                  style: const TextStyle(fontSize: 11)),
                              onPressed: () => sendPrompt(q),
                            ),
                          ),
                        )
                            .toList(),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: ListView.builder(
                        itemCount: _guideMessages.length,
                        itemBuilder: (context, index) {
                          final msg = _guideMessages[index];
                          return Align(
                            alignment: msg.isUser
                                ? Alignment.centerRight
                                : Alignment.centerLeft,
                            child: Container(
                              margin: const EdgeInsets.symmetric(vertical: 4),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 8),
                              constraints: BoxConstraints(
                                maxWidth:
                                MediaQuery.of(context).size.width * 0.78,
                              ),
                              decoration: BoxDecoration(
                                color: msg.isUser
                                    ? _accent
                                    : _surfaceElevated,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Text(
                                msg.text,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: inputCtrl,
                            onSubmitted: sendPrompt,
                            decoration: InputDecoration(
                              hintText: 'Ask how a feature works...',
                              filled: true,
                              fillColor: _surfaceElevated,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide.none,
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 10),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton.filled(
                          style: IconButton.styleFrom(
                            backgroundColor: _accent,
                            foregroundColor: Colors.white,
                          ),
                          icon: const Icon(Icons.send, size: 18),
                          onPressed: () => sendPrompt(inputCtrl.text),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showToast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), duration: const Duration(milliseconds: 1600)),
    );
  }

  ColorFilter _buildActiveColorFilter() =>
      ColorFilter.matrix(GalleryExportService.colorMatrix(_state));

  Widget _overlayPreview(OverlayLayerItem item, Size canvas) {
    void select() => setState(() {
      _selectedOverlayId = item.id;
      _selectedTextId = null;
      _activeTool = TimelineTool.stickers;
    });
    return CanvasItemGesture(
      key: ValueKey(item.id), canvas: canvas,
      pose: (x: item.x, y: item.y, scale: item.scale, rotation: item.rotationDeg),
      fixedProperties: item.keyframes.map((point) => point.property ?? 'scale').toSet(),
      editable: !_state.trackLocked(EditorTrack.layers),
      selected: _selectedOverlayId == item.id,
      onSelect: select,
      onCommit: (pose) {
        select();
        _updateOverlay(_positionOverlay(item, pose));
      },
      builder: (pose, selected, wrap) => _paintOverlay(_positionOverlay(item, pose), canvas, selected, wrap),
    );
  }

  OverlayLayerItem _positionOverlay(OverlayLayerItem item, CanvasPose pose) => item.copyWith(
    x: pose.x, y: pose.y, scale: pose.scale, rotationDeg: pose.rotation,
  );

  Widget _paintOverlay(OverlayLayerItem item, Size canvas, bool selected,
      Widget Function(Widget) wrap) {
    final layer = VisualLayer(item);
    final bounds = layer.bounds(canvas, timelineMs: _playheadMs);
    final path = item.videoPath;
    final image = item.sequenceDirectory != null
        ? PersonSequence.currentFrame(item, _playheadMs) : item.imagePath;
    Widget child = path != null
        ? OverlayVideoPreview(key: ValueKey(path), path: path,
            positionMs: _playheadMs - item.startMs, playing: _isPlaying && !_previewBusy)
        : image != null
            ? Image.file(File(image), fit: BoxFit.contain, gaplessPlayback: true,
                cacheWidth: item.sequenceDirectory == null ? null : 384,
                errorBuilder: (_, _, _) => const Icon(Icons.broken_image_outlined))
            : Center(child: Text(item.emojiOrIcon!, style: TextStyle(fontSize: bounds.width * .7)));
    if (layer.mask == 'Circle') child = ClipOval(child: child);
    return Positioned.fromRect(
      key: ValueKey(item.id),
      rect: bounds,
      child: wrap(
        Transform.rotate(
          angle: layer.angleAt(_playheadMs),
          child: DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: BoxDecoration(border: selected ? Border.all(color: _accent) : null),
            child: Opacity(opacity: layer.opacityAt(_playheadMs), child: child),
          ),
        ),
      ),
    );
  }

  Widget _textPreview(TextLayerItem item, Size canvas) {
    TextLayerItem positioned(CanvasPose pose) => item.copyWith(
      x: pose.x, y: pose.y, scale: pose.scale, rotationDeg: pose.rotation,
    );
    void select() => setState(() {
      _selectedTextId = item.id;
      _selectedOverlayId = null;
      _activeTool = item.isCaption ? TimelineTool.captions : TimelineTool.text;
    });
    return CanvasItemGesture(
      key: ValueKey(item.id), canvas: canvas,
      pose: (x: item.x, y: item.y, scale: item.scale, rotation: item.rotationDeg),
      fixedProperties: item.keyframes.map((point) => point.property ?? 'scale').toSet(),
      editable: !_state.trackLocked(EditorTrack.text),
      selected: _selectedTextId == item.id,
      onSelect: select,
      onDoubleTap: () => _addOrEditTextDialog(existing: item, asCaption: item.isCaption),
      onCommit: (pose) {
        select();
        _updateTextItem(positioned(pose));
      },
      builder: (pose, selected, wrap) {
        final text = positioned(pose);
        final timelineDuration = _videoTimeline.durationMs;
        final layout = TextOverlayLayout(text, canvas, timelineMs: _playheadMs);
        final time = _playheadMs - text.startMs;
        final animation = KeyframeCurve(text.keyframes);
        final motion = MotionPath(text.objectMotion).poseAt(time);
        final bounds = layout.bounds.shift(TextOverlayLayout.slideDirection(text.animationType) *
            (canvas.shortestSide * TextOverlayLayout.slideFraction(text, _playheadMs, timelineDuration)));
        layout.dispose();
        return Positioned.fromRect(
          rect: bounds,
          child: wrap(Transform.rotate(
            angle: (animation.at('rotation', time, text.rotationDeg) + motion.rotationDeg) * math.pi / 180,
            child: Transform.scale(
              scale: (animation.at('scale', time, text.scale) * motion.scale).clamp(.1, 5) / text.scale,
              child: Opacity(
                opacity: TextOverlayLayout.opacityAt(text, _playheadMs, timelineDuration),
                child: CustomPaint(
                  painter: TextOverlayPainter(text, canvas, selected),
                  child: const SizedBox.expand(),
                ),
              ),
            ),
          )),
        );
      },
    );
  }

  void _updateOverlay(OverlayLayerItem item, {bool recordUndo = true}) {
    _commitState(_state.copyWith(overlays: [
      for (final layer in _state.overlays) layer.id == item.id ? item : layer,
    ]), recordUndo: recordUndo);
  }

  Future<OfflineVideoOutcome?> _analyzePerson(VideoTimelineSpan span) async {
    if (_isExporting || _renderingPreview || _recordingPath != null || _recordingBusy) return null;
    final clip = span.clip;
    if (clip.isFrozen || clip.isReversed || clip.effectiveDurationMs < 500 ||
        clip.effectiveDurationMs > PersonSequence.maximumSeconds * 1000) {
      _showToast('Select a forward video between 0.5 and 30 seconds.');
      return null;
    }
    try {
      final unavailable = await offlineImageChannel.invokeMethod<String>('status');
      if (!mounted) return null;
      if (unavailable != null) {
        _showToast(unavailable);
        return null;
      }
      _isPlaying = false;
      await _seekToMs(_playheadMs);
      if (!mounted) return null;
      final result = await showDialog<OfflineVideoOutcome>(
        context: context, barrierDismissible: false,
        builder: (_) => OfflineVideoCutoutDialog(
          source: span, durationMs: clip.effectiveDurationMs, trackOnly: true,
        ),
      );
      if (result?.message case final message?) _showToast(message);
      return result == null || result.motion.isEmpty ? null : result;
    } on PlatformException catch (error) {
      _showToast(error.message ?? 'Person analysis was unavailable.');
      return null;
    }
  }

  Future<void> _smartReframe() async {
    final clip = _selectedClip;
    if (clip == null || _state.trackLocked(EditorTrack.video)) return;
    if (clip.smartReframe.isNotEmpty) {
      _updateSelectedClip(clip.copyWith(smartReframe: const []));
      return;
    }
    final snapshot = _state;
    final index = _selectedClipIndex;
    final span = _videoTimeline.spans[index];
    final result = await _analyzePerson(span);
    if (!mounted || result == null || !identical(snapshot, _state) || index != _selectedClipIndex) return;
    final points = [
      for (final p in result.motion)
        MotionPoint(span.sourceAt(span.startMs + p.timeMs), p.x, p.y),
    ];
    _updateSelectedClip(clip.copyWith(smartReframe: points));
    _showToast('Person framing applied. Play to review the crop.');
  }

  Future<void> _editLayerKeyframes({TextLayerItem? text, OverlayLayerItem? overlay, AudioTrackItem? audio}) async {
    final track = text != null ? EditorTrack.text : overlay != null ? EditorTrack.layers : EditorTrack.audio;
    if (_state.trackLocked(track)) return;
    final snapshot = _state;
    final start = text?.startMs ?? overlay?.startMs ?? audio!.startMs;
    final duration = (text?.endMs ?? overlay?.endMs ?? start + audio!.durationMs) - start;
    if (duration <= 0) return;
    final properties = Map.of(text != null ? KeyframeCurve.textProperties :
        overlay != null ? KeyframeCurve.overlayProperties : KeyframeCurve.audioProperties);
    final maskDisabled = overlay != null && VisualLayer(overlay).mask == 'None';
    final points = [
      ...text?.keyframes ?? const <KeyframePoint>[],
      ...overlay?.keyframes ?? const <KeyframePoint>[],
      ...audio?.automation ?? const <KeyframePoint>[],
      if (audio != null && !KeyframeCurve(audio.automation).has('volume'))
        for (final point in audio.volumeKeyframes)
          KeyframePoint(id: 'legacy_volume_${point.timeMs}', timeMs: point.timeMs, value: point.x,
            curveName: 'Linear', property: 'volume'),
    ];
    if (!KeyframeCurve(points).validFor(duration, properties)) {
      _showToast('Remove incompatible keyframes before editing this layer.');
      return;
    }
    double base(String property) => switch (property) {
      'x' => text?.x ?? overlay!.x,
      'y' => text?.y ?? overlay!.y,
      'scale' => text?.scale ?? overlay!.scale,
      'rotation' => text?.rotationDeg ?? overlay!.rotationDeg,
      'opacity' => overlay?.opacity ?? 1,
      'volume' => audio!.volume,
      'maskSize' => 1,
      'feather' => overlay!.feather,
      _ => 0,
    };
    var property = properties.keys.first;
    var time = (_playheadMs - start).clamp(0, duration);
    var value = KeyframeCurve(points).at(property, time, base(property));
    var easing = 'Ease In Out';
    var easeA = .25, easeB = .75;
    String? selected;
    final result = await showDialog<List<KeyframePoint>>(context: context, builder: (context) =>
      StatefulBuilder(builder: (context, refresh) => AlertDialog(
        title: const Text('Layer keyframes'),
        content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
          if (maskDisabled) const Text('Mask keyframes apply when a shape is selected.'),
          if (points.isNotEmpty) Wrap(spacing: 6, children: [
            for (final point in points)
              InputChip(
                label: Text('${properties[point.property]?.label} · ${_formatMs(point.timeMs)}'),
                selected: selected == point.id,
                onPressed: () => refresh(() {
                  selected = point.id;
                  property = point.property!;
                  time = point.timeMs;
                  value = point.value;
                  easing = point.curveName;
                  easeA = point.easeA;
                  easeB = point.easeB;
                }),
                onDeleted: () => refresh(() {
                  points.remove(point);
                  if (selected == point.id) selected = null;
                }),
              ),
          ]),
          DropdownButtonFormField<String>(key: ValueKey('property-$selected'), initialValue: property,
            decoration: const InputDecoration(labelText: 'Property'),
            items: [for (final entry in properties.entries)
              DropdownMenuItem(value: entry.key, child: Text(entry.value.label))],
            onChanged: (next) { if (next != null) {
              refresh(() {
              property = next;
              value = KeyframeCurve(points).at(property, time, base(property));
            });
            } }),
          Text('Layer time ${_formatMs(time)}'),
          Slider(value: time.toDouble(), max: duration.toDouble(),
            onChanged: (next) => refresh(() => time = next.round())),
          Text(value.toStringAsFixed(2)),
          Slider(value: value.clamp(properties[property]!.min, properties[property]!.max),
            min: properties[property]!.min, max: properties[property]!.max,
            onChanged: (next) => refresh(() => value = next)),
          DropdownButtonFormField<String>(key: ValueKey('curve-$selected'), initialValue: easing,
            decoration: const InputDecoration(labelText: 'Easing'),
            items: [for (final kind in KeyframeCurve.kinds) DropdownMenuItem(value: kind, child: Text(kind))],
            onChanged: (next) { if (next != null) refresh(() => easing = next); }),
          if (easing == 'Custom') KeyframeEasingEditor(a: easeA, b: easeB, onChange: (a,b) => refresh(() {
            easeA = a;
            easeB = b;
          })),
          TextButton.icon(
            onPressed: points.length >= 48 && selected == null ? null : () => refresh(() {
              final id = selected ?? 'layer_key_${DateTime.now().microsecondsSinceEpoch}';
              points.removeWhere((point) => point.id == id || (point.property == property && point.timeMs == time));
              points.add(KeyframePoint(id: id, timeMs: time, value: value, property: property,
                curveName: easing, easeA: easeA, easeB: easeB));
              selected = null;
              points.sort((a, b) => a.timeMs.compareTo(b.timeMs));
            }),
            icon: const Icon(Icons.add),
            label: Text(selected == null ? 'Add keyframe' : 'Update keyframe'),
          ),
        ])),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, points), child: const Text('Apply')),
        ],
      )));
    if (!mounted || result == null || !identical(snapshot, _state)) return;
    if (text != null) {
      _updateTextItem(text.copyWith(keyframes: result));
    } else if (overlay != null) {
      _updateOverlay(overlay.copyWith(keyframes: result));
    } else if (audio != null) {
      _commitState(_state.copyWith(audioTracks: [
        for (final item in _state.audioTracks)
          item.id == audio.id ? item.copyWith(automation: result, volumeKeyframes: const []) : item,
      ]));
    }
  }

  Future<void> _followObject({TextLayerItem? text, OverlayLayerItem? overlay}) async {
    if (_isExporting || _renderingPreview || _recordingPath != null ||
        _state.trackLocked(text == null ? EditorTrack.layers : EditorTrack.text)) {
      return;
    }
    final clip = _selectedClip;
    if (clip == null || (text == null && overlay == null)) return;
    if (text != null && text.objectMotion.isNotEmpty) {
      _updateTextItem(text.copyWith(objectMotion: const []));
      return;
    }
    if (overlay != null && overlay.personMotion.isNotEmpty) {
      _updateOverlay(overlay.copyWith(personMotion: const []));
      return;
    }
    final span = _videoTimeline.spans[_selectedClipIndex];
    final start = (text?.startMs ?? overlay!.startMs) - span.startMs;
    final end = (text?.endMs ?? overlay!.endMs) - span.startMs;
    if (start < 0 || end > clip.effectiveDurationMs || clip.isFrozen || clip.isReversed ||
        clip.effectiveDurationMs < 500 || clip.effectiveDurationMs > 30000 ||
        clip.smartReframe.isNotEmpty || clip.keyframes.isNotEmpty ||
        clip.cropLeft != 0 || clip.cropTop != 0 || clip.cropRight != 0 || clip.cropBottom != 0 ||
        clip.rotationDeg != 0 || clip.posX != 0 || clip.posY != 0 || clip.scale != 1 ||
        clip.flipHorizontal || clip.flipVertical) {
      _showToast('Fit the layer inside an untransformed forward clip up to 30 seconds.');
      return;
    }
    final snapshot = _state;
    _isPlaying = false;
    await _seekToMs(span.startMs + start);
    if (!mounted || !identical(snapshot, _state)) return;
    final aspect = _videoController?.value.aspectRatio ?? snapshot.aspectRatioValue;
    final result = await showDialog<ObjectTrackResult>(context: context, barrierDismissible: false,
      builder: (_) => ObjectTrackingDialog(span: span, aspect: aspect));
    if (!mounted || result == null || !identical(snapshot, _state)) return;
    final path = MotionPath(result.points);
    final anchor = path.poseAt(start);
    final horizontal = math.min(1.0, result.aspect / snapshot.aspectRatioValue);
    final vertical = math.min(1.0, snapshot.aspectRatioValue / result.aspect);
    MotionPoint relative(MotionPoint point, int time) => MotionPoint(time,
      (point.x - anchor.x) * horizontal, (point.y - anchor.y) * vertical,
      scale: point.scale / anchor.scale, rotationDeg: point.rotationDeg - anchor.rotationDeg);
    final points = [
      const MotionPoint(0, 0, 0),
      for (final point in result.points)
        if (point.timeMs > start && point.timeMs < end) relative(point, point.timeMs - start),
      relative(path.poseAt(end), end - start),
    ];
    if (text != null) {
      _updateTextItem(text.copyWith(objectMotion: points));
    } else if (overlay != null) {
      _updateOverlay(overlay.copyWith(personMotion: points));
    }
    _showToast('Tracking applied. Drag the layer to adjust its offset.');
  }

  Future<void> _followPerson() async {
    if (_state.trackLocked(EditorTrack.layers)) return;
    final overlayIndex = _state.overlays.indexWhere((item) => item.id == _selectedOverlayId);
    if (overlayIndex < 0) return;
    final overlay = _state.overlays[overlayIndex];
    if (overlay.personMotion.isNotEmpty) {
      _updateOverlay(overlay.copyWith(personMotion: const []));
      return;
    }
    final clip = _selectedClip;
    if (clip == null) return;
    final span = _videoTimeline.spans[_selectedClipIndex];
    if (overlay.startMs < span.startMs || overlay.endMs > span.endMs ||
        clip.smartReframe.isNotEmpty || clip.keyframes.isNotEmpty ||
        clip.cropLeft != 0 || clip.cropTop != 0 || clip.cropRight != 0 || clip.cropBottom != 0 ||
        clip.rotationDeg != 0 || clip.posX != 0 || clip.posY != 0 || clip.scale != 1 ||
        clip.flipHorizontal || clip.flipVertical) {
      _showToast('Fit the layer inside an untransformed forward clip to follow a person.');
      return;
    }
    final snapshot = _state;
    final result = await _analyzePerson(span);
    if (!mounted || result == null || !identical(snapshot, _state)) return;
    final path = MotionPath(result.motion);
    final start = overlay.startMs - span.startMs;
    final end = overlay.endMs - span.startMs;
    final anchor = path.at(start);
    final ratio = snapshot.aspectRatioValue;
    final horizontal = math.min(1.0, result.sourceAspect / ratio);
    final vertical = math.min(1.0, ratio / result.sourceAspect);
    final last = path.at(end) - anchor;
    final positions = [
      const MotionPoint(0, 0, 0),
      for (final point in result.motion)
        if (point.timeMs > start && point.timeMs < end)
          MotionPoint(point.timeMs - start, (point.x - anchor.dx) * horizontal,
              (point.y - anchor.dy) * vertical),
      MotionPoint(end - start, last.dx * horizontal, last.dy * vertical),
    ];
    _updateOverlay(overlay.copyWith(personMotion: positions));
    _showToast('Layer follows the detected person. Drag it to adjust the offset.');
  }

  Future<void> _addAiVideoCutout() async {
    if (!Platform.isAndroid || _isExporting || _renderingPreview ||
        _state.trackLocked(EditorTrack.layers)) {
      return;
    }
    final clip = _selectedClip;
    final start = _playheadMs;
    if (clip == null || start >= _videoTimeline.durationMs || clip.isReversed || clip.isFrozen) {
      _showToast('Select a forward video clip and place the cutout inside the timeline.');
      return;
    }
    final snapshot = _state;
    final source = _videoTimeline.spans[_selectedClipIndex];
    try {
      final unavailable = await offlineImageChannel.invokeMethod<String>('status');
      if (!mounted) return;
      if (unavailable != null) {
        _showToast(unavailable);
        return;
      }
      final rates = await offlineImageChannel.invokeListMethod<int>('videoRates') ?? const [];
      if (!mounted) return;
      if (rates.isEmpty) {
        _showToast('Free device memory before applying the video cutout.');
        return;
      }
      final seconds = math.min(clip.effectiveDurationMs, _videoTimeline.durationMs - start) / 1000;
      if (seconds < .34) {
        _showToast('Leave at least one third of a second for the video layer.');
        return;
      }
      var selectedRate = rates.first;
      var selectedEdge = 720;
      final options = await showDialog<({int rate, int edge})>(context: context,
        builder: (context) => StatefulBuilder(builder: (context, refresh) => AlertDialog(
          title: const Text('Remove video background'),
          content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Adds a muted transparent layer at the playhead. Up to ${math.min(seconds, PersonSequence.maximumAt(selectedRate) / selectedRate).toStringAsFixed(1)} seconds at this rate.'),
            DropdownButtonFormField<int>(initialValue: selectedRate,
              decoration: const InputDecoration(labelText: 'Frame rate'),
              items: [for (final rate in rates) DropdownMenuItem(value: rate, child: Text('$rate fps'))],
              onChanged: (rate) { if (rate != null) refresh(() => selectedRate = rate); }),
            DropdownButtonFormField<int>(initialValue: selectedEdge, isExpanded: true,
              decoration: const InputDecoration(labelText: 'Maximum frame edge'),
              items: const [DropdownMenuItem(value: 720, child: Text('720 px · Detail')),
                DropdownMenuItem(value: 540, child: Text('540 px · Lower storage'))],
              onChanged: (edge) { if (edge != null) refresh(() => selectedEdge = edge); }),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(context, (rate: selectedRate, edge: selectedEdge)), child: const Text('Create cutout')),
          ],
      )));
      if (!mounted || options == null || !identical(snapshot, _state)) return;
      final rate = options.rate;
      final result = await showDialog<OfflineVideoOutcome>(
        context: context, barrierDismissible: false, builder: (_) => OfflineVideoCutoutDialog(
          source: source, durationMs: (seconds * 1000).floor(), frameRate: rate, frameEdge: options.edge,
        ),
      );
      if (!mounted || result == null) return;
      if (result.message case final message?) {
        _showToast(message);
        return;
      }
      if (result.path == null || !identical(snapshot, _state)) return;
      final layer = OverlayLayerItem(
        id: 'person_video_${DateTime.now().microsecondsSinceEpoch}', label: 'Person video cutout',
        startMs: start, endMs: math.min(start + PersonSequence.durationMs(result.frames, rate: rate), _videoTimeline.durationMs),
        sequenceDirectory: result.path, sequenceFrames: result.frames, sequenceFps: rate,
      );
      _selectedOverlayId = layer.id;
      _commitState(_state.copyWith(overlays: [..._state.overlays, layer]));
      _showToast('Added a transparent video cutout.');
    } on PlatformException catch (error) {
      _showToast(error.message ?? 'Video cutout was unavailable.');
    }
  }

  Future<void> _addAiImageLayer({required bool frame}) async {
    if (!Platform.isAndroid || _isExporting || _renderingPreview) return;
    if (_state.trackLocked(EditorTrack.layers) || _playheadMs >= _videoTimeline.durationMs) {
      _showToast('Unlock the visual track and move the playhead inside the timeline.');
      return;
    }
    try {
      final unavailable = await offlineImageChannel.invokeMethod<String>('status');
      if (!mounted) return;
      if (unavailable != null) {
        _showToast(unavailable);
        return;
      }
      final original = _state;
      final start = _playheadMs;
      final picked = await FilePicker.pickFiles(type: FileType.image);
      if (!mounted || picked.isEmpty || picked.first.path == null) return;
      final outcome = await showDialog<OfflineImageOutcome>(
        context: context, barrierDismissible: false,
        builder: (_) => OfflineImageDialog(
          image: picked.first.path!, frame: frame, persistImage: _saveImportedMedia,
        ),
      );
      if (!mounted || outcome == null) return;
      if (outcome.message case final message?) {
        _showToast(message);
        return;
      }
      final path = outcome.path;
      if (path == null || !identical(original, _state)) return;
      final layer = OverlayLayerItem(
        id: 'person_${DateTime.now().microsecondsSinceEpoch}',
        label: frame ? 'Reframed image' : 'Person cutout',
        startMs: start, endMs: math.min(start + 3500, _videoTimeline.durationMs),
        imagePath: path,
      );
      _selectedOverlayId = layer.id;
      _commitState(_state.copyWith(overlays: [..._state.overlays, layer]));
      _showToast(frame ? 'Added the reframed image layer.' : 'Added the transparent person layer.');
    } on PlatformException catch (error) {
      _showToast(error.message ?? 'Offline image processing was unavailable.');
    }
  }

  Future<void> _addVisualLayer({bool video = false, String? sticker}) async {
    if (_playheadMs >= _videoTimeline.durationMs) {
      _showToast('Move the playhead inside the timeline to add a layer.');
      return;
    }
    final start = _playheadMs;
    var duration = 3500;
    String? path;
    var title = sticker ?? '';
    VideoPlayerController? player;
    try {
      if (sticker == null) {
        final files = await FilePicker.pickFiles(type: video ? FileType.video : FileType.image);
        if (!mounted || files.isEmpty || files.first.path == null) return;
        final picked = files.first;
        title = picked.name;
        if (video) {
          player = VideoPlayerController.file(File(picked.path!));
          await player.initialize();
          duration = player.value.duration.inMilliseconds;
          if (duration <= 0) throw StateError('Empty layer');
        }
        path = await _saveImportedMedia(picked.path!);
      }
      if (!mounted || start >= _videoTimeline.durationMs) return;
      final item = OverlayLayerItem(
        id: 'layer_${DateTime.now().microsecondsSinceEpoch}', label: title,
        startMs: start, endMs: math.min(start + duration, _videoTimeline.durationMs),
        emojiOrIcon: sticker, videoPath: video ? path : null,
        imagePath: video ? null : path,
      );
      _selectedOverlayId = item.id;
      _commitState(_state.copyWith(overlays: [..._state.overlays, item]));
    } catch (_) {
      _showToast('Could not import the visual layer.');
    } finally {
      await player?.dispose();
    }
  }

  Future<void> _editVisualLayer(OverlayLayerItem before) async {
    var item = before;
    final result = await showDialog<OverlayLayerItem>(
      context: context,
      builder: (context) => StatefulBuilder(builder: (context, change) {
        return AlertDialog(
          title: Text(item.label),
          content: SingleChildScrollView(child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Scale ${item.scale.toStringAsFixed(2)}'),
              Slider(min: .2, max: 3, value: item.scale.clamp(.2, 3).toDouble(),
                onChanged: (v) => change(() => item = item.copyWith(scale: v))),
              Text('Rotation ${item.rotationDeg.round()}°'),
              Slider(min: -180, max: 180, value: item.rotationDeg.clamp(-180, 180).toDouble(),
                onChanged: (v) => change(() => item = item.copyWith(rotationDeg: v))),
              Text('Opacity ${(item.opacity * 100).round()}%'),
              Slider(value: item.opacity.clamp(0,1).toDouble(),
                onChanged: (v) => change(() => item = item.copyWith(opacity: v))),
              DropdownButtonFormField<String>(
                initialValue: VisualLayer.blendModes.containsKey(item.blendMode) ? item.blendMode : null,
                decoration: const InputDecoration(labelText: 'Blend mode'),
                items: [for (final mode in VisualLayer.blendModes.keys) DropdownMenuItem(value: mode, child: Text(mode))],
                onChanged: (v) => change(() => item = item.copyWith(blendMode: v)),
              ),
              DropdownButtonFormField<String>(
                initialValue: VisualLayer.maskShapes.contains(VisualLayer(item).mask) ? VisualLayer(item).mask : 'None',
                decoration: const InputDecoration(labelText: 'Mask shape'),
                items: [for (final shape in VisualLayer.maskShapes) DropdownMenuItem(value: shape, child: Text(shape))],
                onChanged: (v) => change(() => item = item.copyWith(maskShape: v)),
              ),
              if (VisualLayer(item).mask != 'None') ...[
                Text('Feather ${(item.feather * 100).round()}%'),
                Slider(max: .3, value: item.feather.clamp(0, .3),
                  onChanged: (v) => change(() => item = item.copyWith(feather: v))),
              ],
              if (item.videoPath != null) ...[
                Text('Green-screen key ${(item.chromaSimilarity * 100).round()}%'),
                Slider(max: .45, value: item.chromaSimilarity.clamp(0, .45),
                  onChanged: (v) => change(() => item = item.copyWith(chromaSimilarity: v))),
              ],
            ],
          )),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
            TextButton(onPressed: () => Navigator.pop(context, before), child: const Text('Remove')),
            FilledButton(onPressed: () => Navigator.pop(context, item.copyWith()), child: const Text('Apply')),
          ],
        );
      }),
    );
    if (!mounted || result == null) return;
    if (identical(result, before)) {
      _commitState(_state.copyWith(overlays: _state.overlays.where((layer) => layer.id != before.id).toList()));
    } else {
      _updateOverlay(result);
    }
  }

  Future<void> _stepFrame(int direction) async {
    _isPlaying = false;
    await _seekToMs(_videoTimeline.stepFrame(_playheadMs, direction, _state.fps));
  }

  String _formatMs(int ms) {
    final totalSec = (ms / 1000).floor();
    final mins = (totalSec ~/ 60).toString().padLeft(2, '0');
    final secs = (totalSec % 60).toString().padLeft(2, '0');
    final tenths = ((ms % 1000) ~/ 100).toString();
    return '$mins:$secs.$tenths';
  }

  @override
  Widget build(BuildContext context) {
    final clip = _selectedClip;
    final previewIndex = _videoTimeline.indexAt(_playheadMs);
    final previewClip = previewIndex < 0 ? null : _state.clips[previewIndex];
    final motion = KeyframeCurve(previewClip?.keyframes ?? const []);
    final motionTime = previewIndex < 0
        ? 0 : _playheadMs - _videoTimeline.spans[previewIndex].startMs;
    final selectedText = _selectedText;
    final activeTexts = (_state.trackHidden(EditorTrack.text) ? const <TextLayerItem>[] : _state.textLayers)
        .where((t) => _playheadMs >= t.startMs && _playheadMs < t.endMs)
        .toList();
    final activeOverlays = (_state.trackHidden(EditorTrack.layers) ? const <OverlayLayerItem>[] : _state.overlays)
        .where((o) => VisualLayer(o).valid && _playheadMs >= o.startMs && _playheadMs < o.endMs)
        .toList();

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _closeToolOrEditor();
      },
      child: Scaffold(
        backgroundColor: _bgDark,
        appBar: AppBar(
          backgroundColor: _surfaceCard,
          elevation: 0,
          toolbarHeight: 48,
          titleSpacing: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new, size: 18),
            onPressed: _isExporting ? null : _closeToolOrEditor,
          ),
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _state.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style:
                const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
              ),
              Text(
                MediaQuery.sizeOf(context).width < 440
                    ? _state.aspectRatioLabel
                    : '${_state.aspectRatioLabel} • ${_state.resolution} • ${_state.fps} fps',
                style: const TextStyle(fontSize: 11, color: Colors.white54),
              ),
            ],
          ),
          actions: [
            PopupMenuButton<String>(
              tooltip: 'Preview and export resolution',
              initialValue: _state.resolution,
              onSelected: (value) => _commitState(_state.copyWith(resolution: value)),
              itemBuilder: (_) => const [
                PopupMenuItem(value: '480p', child: Text('480p')),
                PopupMenuItem(value: '720p', child: Text('720p')),
                PopupMenuItem(value: '1080p', child: Text('1080p')),
              ],
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Center(child: Text(_state.resolution)),
              ),
            ),
            IconButton(
              tooltip: 'Editor help',
              icon: const Icon(Icons.help_outline, size: 19),
              onPressed: _openGuideChatbot,
            ),
            Padding(
              padding: const EdgeInsets.only(right: 10),
              child: BrandButton(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                icon: Icons.ios_share_outlined,
                onPressed: _isExporting || _renderingPreview ? null : _saveToGalleryAndFinish,
                child: const Text('Export',
                    style:
                    TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
              ),
            ),
          ],
        ),
        body: SafeArea(
          top: false,
          child: LayoutBuilder(builder: (context, viewport) => Column(
          children: [
            Expanded(
              flex: 5,
              child: Container(
                width: double.infinity,
                key: const ValueKey('editor-video-canvas'),
                color: Colors.black,
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: _clearCanvasSelection,
                  child: Center(
                  child: AspectRatio(
                    aspectRatio:
                    _state.aspectRatioValue,
                    child: LayoutBuilder(
                      builder: (ctx, box) {
                        final w = box.maxWidth;
                        final h = box.maxHeight;
                        return GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: _clearCanvasSelection,
                          onPanUpdate: (details) {
                            if (clip == null || clip.id != previewClip?.id) return;
                            final nx = (clip.posX +
                                details.delta.dx / math.max(1.0, w * 0.5))
                                .clamp(-0.85, 0.85)
                                .toDouble();
                            final ny = (clip.posY +
                                details.delta.dy / math.max(1.0, h * 0.5))
                                .clamp(-0.85, 0.85)
                                .toDouble();
                            _updateSelectedClip(
                              clip.copyWith(posX: nx, posY: ny),
                              recordUndo: false,
                            );
                          },
                          onPanEnd: (_) {
                            if (clip != null) _commitState(_state);
                          },
                          child: Container(
                            decoration: BoxDecoration(
                              color: _state.backgroundColor,
                              borderRadius: BorderRadius.circular(2),
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(2),
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  if (previewClip != null)
                                    Opacity(
                                      opacity: motion.at('opacity', motionTime, previewClip.opacity)
                                          .clamp(0.0, 1.0)
                                          .toDouble(),
                                      child: Transform.translate(
                                        offset: Offset(
                                            motion.at('x', motionTime, previewClip.posX) * w * 0.45,
                                            motion.at('y', motionTime, previewClip.posY) * h * 0.45),
                                        child: Transform.rotate(
                                          angle:
                                          motion.at('rotation', motionTime, previewClip.rotationDeg) * math.pi / 180,
                                          child: Transform.scale(
                                            scaleX: motion.at('scale', motionTime, previewClip.scale) *
                                                (previewClip.flipHorizontal ? -1 : 1),
                                            scaleY: motion.at('scale', motionTime, previewClip.scale) *
                                                (previewClip.flipVertical ? -1 : 1),
                                            child: ColorFiltered(
                                              colorFilter:
                                              _buildActiveColorFilter(),
                                              child: _isVideoReady &&
                                                  _videoController != null
                                                  ? SizedBox(
                                                      width: w,
                                                      height: h,
                                                      child: ColoredBox(
                                                        color: _state.backgroundColor,
                                                        child: Center(
                                                          child: AspectRatio(
                                                            aspectRatio: _videoController!.value.aspectRatio,
                                                            child: VideoPlayer(_videoController!),
                                                          ),
                                                        ),
                                                      ),
                                                    )
                                                  : const Center(
                                                child: Icon(Icons.movie,
                                                    size: 46,
                                                    color: Colors.white38),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ...activeOverlays.map((item) => _overlayPreview(item, Size(w, h))),
                                  ...activeTexts.map((item) => _textPreview(item, Size(w, h))),
                                  if (_isListeningCaptions &&
                                      _liveTranscript.isNotEmpty)
                                    Positioned(
                                      bottom: 10,
                                      left: 10,
                                      right: 10,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 10, vertical: 6),
                                        decoration: BoxDecoration(
                                          color: _accentLilac,
                                          borderRadius:
                                          BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          _liveTranscript,
                                          style: const TextStyle(
                                              color: Colors.black,
                                              fontWeight: FontWeight.w700,
                                              fontSize: 12),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  ),
                ),
              ),
            ),
            Container(
              color: _surfaceCard,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
              child: Row(
                children: [
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text.rich(TextSpan(children: [
                          TextSpan(text: _formatMs(_playheadMs),
                            style: const TextStyle(color: CP.textHigh, fontWeight: FontWeight.w700)),
                          TextSpan(text: ' / ${_formatMs(_videoTimeline.durationMs)}',
                            style: const TextStyle(color: CP.textMed)),
                        ]), style: const TextStyle(fontSize: 12)),
                      ),
                    ),
                  ),
                  if (viewport.maxWidth >= 510)
                    Expanded(child: Slider(
                      value: _playheadMs.clamp(0, math.max(1, _videoTimeline.durationMs)).toDouble(),
                      max: math.max(1, _videoTimeline.durationMs).toDouble(),
                      activeColor: _accent,
                      onChanged: (v) => _seekToMs(v.round()),
                      onChangeEnd: (v) => _seekToMs(_snapTimelineTime(v.round())),
                    )),
                  IconButton(visualDensity: VisualDensity.compact, tooltip: 'Previous frame', icon: const Icon(Icons.chevron_left),
                    onPressed: _renderingPreview ? null : () => _stepFrame(-1)),
                  IconButton(visualDensity: VisualDensity.compact, tooltip: 'Next frame', icon: const Icon(Icons.chevron_right),
                    onPressed: _renderingPreview ? null : () => _stepFrame(1)),
                  IconButton(
                    icon: Icon(
                      _isPlaying
                          ? Icons.pause_circle_filled
                          : Icons.play_circle_filled,
                      color: _accent,
                      size: 34,
                    ),
                    tooltip: _needsRenderedPlayback ? 'Play edited preview' : 'Play or pause',
                    onPressed: _renderingPreview ? null : _togglePlay,
                  ),
                  IconButton(tooltip: 'Undo', icon: const Icon(Icons.undo, size: 19),
                    onPressed: _undoStack.isNotEmpty || _gestureBase != null ? _undo : null),
                  IconButton(tooltip: 'Redo', icon: const Icon(Icons.redo, size: 19),
                    onPressed: _redoStack.isNotEmpty && _gestureBase == null ? _redo : null),
                  IconButton(
                    tooltip: 'Fullscreen edited preview',
                    icon: const Icon(Icons.fullscreen),
                    onPressed: _renderingPreview || _isExporting ? null : _openRenderedPreview,
                  ),
                ],
              ),
            ),
            if (_requiresRenderedPreview && !_needsRenderedPlayback &&
                _editedPreviewJob == null)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 2),
                child: Text('Live preview uses cuts. Check transitions in fullscreen.',
                  style: TextStyle(color: CP.textMed, fontSize: 10)),
              ),
            if (_editedPreviewJob case final job?)
              ValueListenableBuilder<RenderProgress>(
                valueListenable: job,
                builder: (context, progress, _) => Container(
                  color: CP.panel, padding: const EdgeInsets.only(left: 12, right: 6),
                  child: Row(children: [
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(progress.stage, maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: CP.textMed, fontSize: 11)),
                      const SizedBox(height: 4),
                      LinearProgressIndicator(value: progress.fraction),
                    ])),
                    TextButton(
                      onPressed: progress.cancellable ? () => unawaited(job.cancel()) : null,
                      child: const Text('Cancel'),
                    ),
                  ]),
                ),
              ),
            Container(
              height: _activeTool == TimelineTool.edit
                  ? (viewport.maxHeight < 410 ? 118 : 184)
                  : (viewport.maxHeight < 410 ? 90 : 145),
              width: double.infinity,
              color: _bgDark,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_activeTool == TimelineTool.edit)
                  SizedBox(
                    height: 43,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      children: [
                        _miniBtn(Icons.video_call_outlined, 'Add Video', _appendVideo),
                        _miniBtn(Icons.content_cut, 'Trim', _trimSelectedClip),
                        _miniBtn(Icons.crop, 'Crop', _editCrop),
                        if (clip != null) _miniBtn(Icons.swap_horizontal_circle_outlined, 'Replace', _replaceSelectedVideo),
                        if (Platform.isAndroid && clip != null &&
                            clip.smartReframe.isNotEmpty)
                          _miniBtn(Icons.center_focus_strong, 'Clear reframe', _smartReframe),
                        _miniBtn(Icons.skip_previous, clip?.isReversed == true ? 'Restore forward' : 'Reverse', _toggleReverse),
                        _miniBtn(Icons.ac_unit, clip?.isFrozen == true ? 'Remove freeze' : 'Freeze frame', _toggleFreeze),
                        if (clip?.isFrozen == true)
                          _miniBtn(Icons.timer_outlined, 'Freeze duration', _setFreezeDuration),
                        if (!_detectingScenes)
                          _miniBtn(Icons.movie_filter_outlined, 'Detect scenes', _detectAndSplitScenes)
                        else
                          const Padding(padding: EdgeInsets.symmetric(horizontal: 8),
                            child: Center(child: Text('Analysing clip…'))),
                        if (!_detectingScenes)
                          _miniBtn(Icons.hearing, 'Review silence', _reviewSilenceRemoval),
                        if (!_detectingScenes)
                          _miniBtn(Icons.call_split, 'Split at silence', () => _detectAndSplitScenes(silence: true)),
                        _miniBtn(Icons.tune, 'Track controls', _trackControls),
                        _miniBtn(Icons.arrow_back, 'Move Left', () => _moveSelectedClip(-1)),
                        _miniBtn(Icons.arrow_forward, 'Move Right', () => _moveSelectedClip(1)),
                        _miniBtn(Icons.content_cut, 'Split',
                            _splitSelectedClipAtPlayhead),
                        _miniBtn(Icons.copy, 'Duplicate', _duplicateSelectedClip),
                        _miniBtn(
                            Icons.delete_outline, 'Delete', _deleteSelectedClip),
                        _miniBtn(Icons.zoom_in, 'Zoom+', () => _changeTimelineZoom(_timelineZoom * 1.25)),
                        _miniBtn(Icons.zoom_out, 'Zoom-', () => _changeTimelineZoom(_timelineZoom / 1.25)),
                      ],
                    ),
                  ),
                  Expanded(child: SingleChildScrollView(
                    child: SizedBox(height: _timelineTracksHeight, child: _buildTimelineTracks()),
                  )),
                ],
              ),
            ),
            Container(
              height: switch (_activeTool) {
                TimelineTool.edit => 48,
                TimelineTool.stickers => _state.overlays.isEmpty ? 56 : 96,
                TimelineTool.filters => 64,
                TimelineTool.effects => _state.effectPreset == 'None' ? 64 : 112,
                TimelineTool.captions => selectedText?.isCaption == true ? 120 : 106,
                _ => viewport.maxHeight < 650 ? 104 : 122,
              },
              width: double.infinity,
              color: _surfaceElevated,
              padding: EdgeInsets.symmetric(horizontal: 12,
                vertical: _activeTool == TimelineTool.edit ? 2 : 8),
              child: _buildToolPanel(clip, selectedText),
            ),
            Container(
              height: 54,
              color: _surfaceCard,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 6),
                children: [
                  _bottomTool(Icons.content_cut, 'Edit', TimelineTool.edit),
                  _bottomTool(Icons.audiotrack, 'Audio', TimelineTool.audio),
                  _bottomTool(Icons.closed_caption, 'Captions',
                      TimelineTool.captions),
                  _bottomTool(Icons.text_fields, 'Text', TimelineTool.text),
                  _bottomTool(Icons.layers_outlined, 'Layers',
                      TimelineTool.stickers),
                  _bottomTool(Icons.auto_awesome, 'Effects',
                      TimelineTool.effects),
                  _bottomTool(Icons.filter, 'Filter', TimelineTool.filters),
                  _bottomTool(Icons.tune, 'Adjust', TimelineTool.adjust),
                  PopupMenuButton<AspectRatioPreset>(
                    tooltip: 'Canvas ratio',
                    onSelected: (preset) =>
                        _commitState(_state.copyWith(aspectRatioLabel: preset.label)),
                    itemBuilder: (_) => [
                      for (final preset in AspectRatioPreset.values)
                        PopupMenuItem(value: preset, child: Text(preset.label)),
                    ],
                    child: const SizedBox(width: 65, child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [Icon(Icons.aspect_ratio, size: 19),
                        SizedBox(height: 4), Text('Ratio', style: TextStyle(fontSize: 10))],
                    )),
                  ),
                  _bottomTool(Icons.speed, 'Speed', TimelineTool.speed),
                  _bottomTool(Icons.volume_up, 'Volume', TimelineTool.volume),
                  _bottomTool(Icons.open_with, 'Transform',
                      TimelineTool.transform),
                  _bottomTool(Icons.swap_horiz, 'Transitions',
                      TimelineTool.transitions),
                  _bottomTool(Icons.key, 'Keyframes', TimelineTool.keyframes),
                  _bottomTool(
                      Icons.wallpaper, 'Background', TimelineTool.background),
                  _bottomTool(
                      Icons.file_upload, 'Export', TimelineTool.exportVideo),
                ],
              ),
            ),
          ],
          )),
        ),
      ),
    );
  }

  Widget _miniBtn(IconData icon, String label, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 3, 6, 4),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: _surfaceCard,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              Icon(icon, size: 16, color: _accent),
              const SizedBox(width: 5),
              Text(label, style: const TextStyle(fontSize: 12)),
            ],
          ),
        ),
      ),
    );
  }

  int _snapTimelineTime(int time) => _state.snapToEdges
      ? _videoTimeline.snapToCut(time, (100 / _timelineZoom).round())
      : time;

  Future<void> _trackControls() async {
    const labels = ['Primary video', 'Visual layers', 'Text and captions', 'Additional audio'];
    await showDialog<void>(
      context: context,
      builder: (context) => StatefulBuilder(builder: (context, refresh) => AlertDialog(
        title: const Text('Track controls'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          SwitchListTile(value: _state.snapToEdges, title: const Text('Snap playhead to clip edges'),
            onChanged: (value) { _commitState(_state.copyWith(snapToEdges: value)); refresh(() {}); }),
          for (final track in EditorTrack.values)
            Row(children: [
              Expanded(child: Text(labels[track.index])),
              IconButton(
                tooltip: _state.trackLocked(track) ? 'Unlock track' : 'Lock track',
                icon: Icon(_state.trackLocked(track) ? Icons.lock : Icons.lock_open),
                onPressed: () {
                  _commitState(_state.copyWith(lockedTracks: _state.lockedTracks ^ (1 << track.index)));
                  refresh(() {});
                }),
              if (track != EditorTrack.video)
                IconButton(
                  tooltip: _state.trackHidden(track) ? 'Include in preview and export' : 'Hide from preview and export',
                  icon: Icon(_state.trackHidden(track) ? Icons.visibility_off : Icons.visibility),
                  onPressed: () {
                    _commitState(_state.copyWith(hiddenTracks: _state.hiddenTracks ^ (1 << track.index)));
                    refresh(() {});
                  }),
            ]),
        ]),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Done'))],
      )),
    );
  }

  void _moveOverlay(int direction) {
    final from = _state.overlays.indexWhere((layer) => layer.id == _selectedOverlayId);
    final to = from + direction;
    if (from < 0 || to < 0 || to >= _state.overlays.length) return;
    final overlays = [..._state.overlays];
    final layer = overlays.removeAt(from);
    overlays.insert(to, layer);
    _commitState(_state.copyWith(overlays: overlays));
  }

  Future<void> _openSpeedCurve() async {
    final clip = _selectedClip;
    if (clip == null || clip.isFrozen || _state.trackLocked(EditorTrack.video)) return;
    final snapshot = _state;
    final result = await showDialog<List<SpeedPoint>>(context: context, builder: (_) =>
      SpeedCurveEditor(initial: clip.speedPoints, base: clip.speed, sourceMs: clip.rawDurationMs));
    if (!mounted || result == null || !identical(snapshot, _state) || _selectedClip?.id != clip.id) return;
    _updateSelectedClip(clip.copyWith(speedPoints: result));
  }

  void _applySpeedSteps(bool accelerate) {
    final clip = _selectedClip;
    if (clip == null) return;
    final index = _selectedClipIndex;
    final stepped = SpeedSteps.create(clip, accelerate: accelerate,
      id: 'ramp_${DateTime.now().microsecondsSinceEpoch}');
    if (stepped.isEmpty) {
      _showToast('Use speed steps on a forward clip over one second without keyframes.');
      return;
    }
    final clips = [..._state.clips]..replaceRange(index, index + 1, stepped);
    _commitState(_state.copyWith(clips: clips));
  }

  void _followTimeline() {
    if (!mounted || _timelineDragging || _rangeFeedback.value != null ||
        !_timelineScroll.hasClients || _timelineContentWidth <= 0) {
      return;
    }
    final position = _timelineScroll.position;
    if (!position.hasContentDimensions) return;
    final duration = math.max(1, _videoTimeline.durationMs);
    final target = (_playheadMs * _timelineContentWidth / duration).clamp(0.0, position.maxScrollExtent);
    if ((position.pixels - target).abs() < .5) return;
    _timelineFollowing = true;
    _timelineScroll.jumpTo(target);
    _timelineFollowing = false;
  }

  void _changeTimelineZoom(double zoom) {
    final adjusted = zoom.clamp(.75, 6.0).toDouble();
    if ((_timelineZoom - adjusted).abs() < .001) return;
    setState(() => _timelineZoom = adjusted);
  }

  void _timelinePointerDown(PointerDownEvent event) {
    if (event.kind != PointerDeviceKind.touch || _timelineTouches.length >= 2) return;
    _timelineTouches[event.pointer] = event.position;
    if (_timelineTouches.length != 2) return;
    _cancelRangeDrag?.call();
    final distance = (_timelineTouches.values.first - _timelineTouches.values.last).distance;
    _scrubTimer?.cancel();
    _scrubTimer = null;
    _timelineDragging = false;
    _pinchStartZoom = _timelineZoom;
    setState(() => _pinchSpan = math.max(10, distance));
    WidgetsBinding.instance.addPostFrameCallback((_) => _followTimeline());
  }

  void _timelinePointerMove(PointerMoveEvent event) {
    if (!_timelineTouches.containsKey(event.pointer)) return;
    _timelineTouches[event.pointer] = event.position;
    final original = _pinchSpan;
    if (original == null || _timelineTouches.length != 2) return;
    final distance = (_timelineTouches.values.first - _timelineTouches.values.last).distance;
    _changeTimelineZoom(_pinchStartZoom * distance / original);
  }

  void _timelinePointerEnd(PointerEvent event) {
    if (_timelineTouches.remove(event.pointer) == null || _pinchSpan == null) return;
    setState(() => _pinchSpan = null);
    WidgetsBinding.instance.addPostFrameCallback((_) => _followTimeline());
  }

  bool _timelineScrollEvent(ScrollNotification notification) {
    if (_pinchSpan != null || _timelineFollowing ||
        _rangeFeedback.value != null || notification.depth != 0) {
      return false;
    }
    if (notification is ScrollStartNotification && notification.dragDetails != null) {
      _timelineDragging = true;
      _isPlaying = false;
    }
    if (!_timelineDragging) return false;
    _pendingScrubMs = (notification.metrics.pixels * _videoTimeline.durationMs /
        math.max(1.0, _timelineContentWidth)).round();
    if (notification is ScrollUpdateNotification) {
      _scrubTimer ??= Timer(const Duration(milliseconds: 48), () {
        _scrubTimer = null;
        if (mounted) unawaited(_seekToMs(_pendingScrubMs));
      });
    } else if (notification is ScrollEndNotification) {
      _scrubTimer?.cancel();
      _scrubTimer = null;
      _timelineDragging = false;
      unawaited(_seekToMs(_snapTimelineTime(_pendingScrubMs)));
    }
    return false;
  }

  TimelineRangeEdit _makeTimelineRangeEdit(int start, int end, {
    int minimumStart = 0, int? maximumEnd, int minimumLength = 100, String? captionId,
  }) {
    final blocked = [
      for (final item in _state.textLayers)
        if (captionId != null && item.id != captionId && item.isCaption)
          (start: item.startMs, end: item.endMs),
    ]..sort((a, b) => a.start.compareTo(b.start));
    return TimelineRangeEdit(
      original: (start: start, end: end), duration: _videoTimeline.durationMs,
      minimumStart: minimumStart, maximumEnd: maximumEnd,
      minimumLength: minimumLength, blocked: blocked,
      snapTargets: [
        _playheadMs, 0, _videoTimeline.durationMs,
        for (final span in _videoTimeline.spans) ...[span.startMs, span.endMs],
        for (final range in blocked) ...[range.start, range.end],
      ],
      snapDistance: _state.snapToEdges
          ? (7 * _videoTimeline.durationMs / _timelineContentWidth).round()
          : 0,
    );
  }

  void _trimFromHandle(VideoTimelineSpan span, double fraction, {required bool start}) {
    final clip = _selectedClip;
    if (clip == null || clip.id != span.clip.id || clip.isFrozen ||
        clip.isReversed || clip.speedPoints.isNotEmpty || clip.keyframes.isNotEmpty ||
        _state.trackLocked(EditorTrack.video) || clip.rawDurationMs <= 300) {
      return;
    }
    final delta = (fraction * _videoTimeline.durationMs * clip.speed).round();
    final oldStart = clip.sourceStartMs;
    final oldEnd = clip.sourceEndMs;
    final newStart = start ? (oldStart + delta).clamp(oldStart, oldEnd - 300) : oldStart;
    final newEnd = start ? oldEnd : (oldEnd + delta).clamp(oldStart + 300, oldEnd);
    if (newStart == oldStart && newEnd == oldEnd) return;
    _updateSelectedClip(clip.copyWith(sourceStartMs: newStart, sourceEndMs: newEnd));
  }

  List<String> _lookPresets(TimedLookKind kind) => switch (kind) {
    TimedLookKind.effect =>
      _effects.where((preset) => preset != 'None').toList(),
    TimedLookKind.filter =>
      _filters.where((preset) => preset != 'None').toList(),
    TimedLookKind.adjustment => GalleryExportService.timedAdjustments,
  };

  void _storeTimedLook(TimedLookItem edited) {
    final index = _state.timedLooks.indexWhere((item) => item.id == edited.id);
    final items = [..._state.timedLooks];
    if (index < 0) {
      items.add(edited);
    } else {
      items[index] = edited;
    }
    _selectedLookId = edited.id;
    _commitState(_state.copyWith(timedLooks: items));
  }

  Future<void> _addTimedLook(TimedLookKind kind) async {
    final duration = _videoTimeline.durationMs;
    if (duration <= 0) return;
    final preset = await openEditorLibrary(
      context, title: 'Add timed ${kind.name}',
      options: _lookPresets(kind), selected: '',
      icon: Icons.auto_awesome_outlined,
    );
    if (!mounted || preset == null) return;
    final start = _playheadMs.clamp(0, math.max(0, duration - 100)).toInt();
    _storeTimedLook(TimedLookItem(
      id: 'look_${DateTime.now().microsecondsSinceEpoch}',
      kind: kind, preset: preset,
      startMs: start, endMs: math.min(start + 2500, duration),
    ));
  }

  Future<void> _editTimedLook(TimedLookItem item) async {
    var edited = item;
    final picked = await showModalBottomSheet<String>(
      context: context, isScrollControlled: true,
      useSafeArea: true, showDragHandle: true,
      builder: (sheet) => StatefulBuilder(
        builder: (context, update) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Timed ${item.kind.name}',
                    style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: edited.preset, isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Preset'),
                  items: [
                    for (final preset in _lookPresets(item.kind))
                      DropdownMenuItem(value: preset, child: Text(preset)),
                  ],
                  onChanged: edited.locked ? null : (value) {
                    if (value != null) {
                      update(() => edited = edited.copyWith(preset: value));
                    }
                  },
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text('Intensity ${(edited.intensity * 100).round()}%'),
                  subtitle: Slider(
                    value: edited.intensity,
                    onChanged: edited.locked ? null :
                      (value) => update(() =>
                        edited = edited.copyWith(intensity: value)),
                  ),
                ),
                SwitchListTile(
                  title: const Text('Hide'), value: edited.hidden,
                  onChanged: (v) => update(() =>
                    edited = edited.copyWith(hidden: v)),
                ),
                SwitchListTile(
                  title: const Text('Lock'), value: edited.locked,
                  onChanged: (v) => update(() =>
                    edited = edited.copyWith(locked: v)),
                ),
                SwitchListTile(
                  title: const Text('Solo within category'), value: edited.solo,
                  onChanged: (v) => update(() =>
                    edited = edited.copyWith(solo: v)),
                ),
                Wrap(spacing: 8, children: [
                  FilledButton(
                    onPressed: () => Navigator.pop(sheet, 'apply'),
                    child: const Text('Apply'),
                  ),
                  TextButton(
                    onPressed: edited.locked ? null :
                      () => Navigator.pop(sheet, 'duplicate'),
                    child: const Text('Duplicate'),
                  ),
                  TextButton(
                    onPressed: edited.locked ? null :
                      () => Navigator.pop(sheet, 'delete'),
                    child: const Text('Delete'),
                  ),
                ]),
              ],
            ),
          ),
        ),
      ),
    );
    if (!mounted || picked == null) return;
    if (picked == 'delete') {
      _selectedLookId = null;
      _commitState(_state.copyWith(timedLooks: [
        for (final look in _state.timedLooks)
          if (look.id != item.id) look,
      ]));
    } else if (picked == 'duplicate') {
      _storeTimedLook(edited.copyWith(
        id: 'look_${DateTime.now().microsecondsSinceEpoch}',
      ));
    } else {
      _storeTimedLook(edited);
    }
  }

  Widget _timedLookActions(TimedLookKind kind) {
    final looks = _state.timedLooks.where((item) => item.kind == kind);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(children: [
        TextButton.icon(
          onPressed: () => _addTimedLook(kind),
          icon: const Icon(Icons.add),
          label: Text('Add timed ${kind.name}'),
        ),
        for (final look in looks)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: InputChip(
              label: Text(look.preset),
              selected: look.id == _selectedLookId,
              onPressed: () {
                setState(() => _selectedLookId = look.id);
                _editTimedLook(look);
              },
            ),
          ),
      ]),
    );
  }

  List<TextLayerItem> get _timelineTitles =>
      _state.textLayers.where((item) => !item.isCaption).toList();

  double get _timelineTracksHeight => 62.0 + 36.0 * _state.timedLooks.length +
      (_state.trackHidden(EditorTrack.layers) ? 0.0 : 36.0 * math.max(1, _state.overlays.length)) +
      (_state.trackHidden(EditorTrack.text) ? 0.0 : 36.0 * (1 + math.max(1, _timelineTitles.length))) +
      (_state.trackHidden(EditorTrack.audio) ? 0.0 : 40.0 * math.max(1, _state.audioTracks.length));

  void _clearCanvasSelection() {
    if (_selectedTextId == null && _selectedOverlayId == null) return;
    setState(() {
      _selectedTextId = null;
      _selectedOverlayId = null;
      _activeTool = TimelineTool.edit;
    });
  }

  // Restore the ZIP's text stacking controls without dropping later timeline fixes.
  void _orderText(TextLayerItem item, int destination) {
    final layers = [..._state.textLayers];
    final previous = layers.indexWhere((layer) => layer.id == item.id);
    if (previous < 0 || destination < 0 ||
        destination >= layers.length || previous == destination) {
      return;
    }
    layers.removeAt(previous);
    layers.insert(destination, item);
    _commitState(_state.copyWith(textLayers: layers));
  }

  Widget _buildTimelineTracks() {
    return LayoutBuilder(builder: (context, box) {
      final duration = math.max(1, _videoTimeline.durationMs);
      final width = math.max(box.maxWidth, math.max(box.maxWidth, duration / 1000 * 56) * _timelineZoom);
      if (width != _timelineContentWidth) {
        _timelineContentWidth = width;
        WidgetsBinding.instance.addPostFrameCallback((_) => _followTimeline());
      }
      double x(int ms) => width * ms.clamp(0, duration) / duration;

      Widget laneHeader(String text, IconData icon, double height, TimelineTool tool) {
        return SizedBox(
          height: height,
          child: Material(
            color: CP.panel,
            child: InkWell(
              onTap: () => setState(() => _activeTool = tool),
              child: Padding(padding: const EdgeInsets.only(left: 7, right: 3),
                child: Row(children: [
                  Icon(icon, size: 14, color: tool == _activeTool ? CP.primary : CP.textMed),
                  const SizedBox(width: 4),
                  Expanded(child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11, color: CP.textHigh))),
                ])),
            ),
          ),
        );
      }

      Widget lane(String name, IconData icon, double height, Color color,
          List<({int start, int end, String label, bool selected, VoidCallback select,
            Future<Uint8List?> Function()? art, VideoTimelineSpan? film,
            void Function(TimelineRange, TimelineRangeHandle)? apply,
            TimelineRangeEdit Function()? edit})> items) {
        Widget dragTarget({
          required TimelineRangeEdit Function() createEdit,
          required void Function(TimelineRange, TimelineRangeHandle) apply,
          required String label,
          required TimelineRangeHandle handle,
          required Widget child,
          VoidCallback? tap,
        }) {
          double origin = 0;
          double finger = 0;
          double scrollStart = 0;
          TimelineRangeEdit? edit;
          EditorProjectState? originalState;

          void update() {
            if (edit == null || !_timelineScroll.hasClients) return;
            final distance = finger - origin + _timelineScroll.offset - scrollStart;
            final range = edit!.resolve(handle, (distance * duration / width).round());
            final feedback = (lane: name, range: range, label: label);
            if (_rangeFeedback.value != feedback) _rangeFeedback.value = feedback;
          }

          void finish({required bool commit}) {
            if (edit == null) return;
            final range = _rangeFeedback.value?.range;
            final original = edit!.original;
            edit = null;
            _rangeScrollTimer?.cancel();
            _rangeScrollTimer = null;
            _cancelRangeDrag = null;
            _moveRangeDrag = null;
            _commitRangeDrag = null;
            if (commit && range != null && range != original &&
                identical(originalState, _state)) {
              apply(range, handle);
            }
            _rangeFeedback.value = null;
          }

          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: tap,
            dragStartBehavior: DragStartBehavior.down,
            onHorizontalDragStart: (details) {
              if (_pinchSpan != null || !_timelineScroll.hasClients) return;
              _cancelRangeDrag?.call();
              edit = createEdit();
              originalState = _state;
              origin = finger = details.globalPosition.dx;
              scrollStart = _timelineScroll.offset;
              if (_isPlaying) unawaited(_togglePlay());
              update();
              _cancelRangeDrag = () => finish(commit: false);
              _commitRangeDrag = () => finish(commit: true);
              _moveRangeDrag = (position) {
                finger = position;
                update();
              };
              final box = _timelineViewport.currentContext?.findRenderObject() as RenderBox?;
              if (box == null) return;
              final left = box.localToGlobal(Offset.zero).dx + 74;
              final right = box.localToGlobal(Offset(box.size.width, 0)).dx;
              _rangeScrollTimer = Timer.periodic(const Duration(milliseconds: 16), (_) {
                if (!_timelineScroll.hasClients) return;
                const edge = 28.0;
                final pixels = finger < left + edge
                    ? -(left + edge - finger)
                    : math.max(0.0, finger - right + edge);
                if (pixels == 0) return;
                final position = _timelineScroll.position;
                final nextPixels = (position.pixels + pixels.clamp(-edge, edge) * .24)
                    .clamp(0.0, position.maxScrollExtent);
                if (nextPixels == position.pixels) return;
                _timelineScroll.jumpTo(nextPixels);
                update();
              });
            },
            onHorizontalDragUpdate: (details) => _moveRangeDrag?.call(details.globalPosition.dx),
            onHorizontalDragEnd: (_) => _commitRangeDrag?.call(),
            onHorizontalDragCancel: () => _cancelRangeDrag?.call(),
            child: child,
          );
        }
        Widget trimHandle(VideoTimelineSpan span, {required bool start}) => Positioned(
          left: start ? 0 : null, right: start ? null : 0, top: 0, bottom: 0,
          child: Semantics(
            label: start ? 'Trim start' : 'Trim end',
            button: true,
            child: dragTarget(
              createEdit: () => _makeTimelineRangeEdit(span.startMs, span.endMs,
                minimumStart: span.startMs, maximumEnd: span.endMs,
                minimumLength: (300 / span.clip.speed).ceil()),
              apply: (range, _) => _trimFromHandle(span,
                (start ? range.start - span.startMs : range.end - span.endMs) / duration,
                start: start),
              label: span.clip.label,
              handle: start ? TimelineRangeHandle.start : TimelineRangeHandle.end,
              tap: _trimSelectedClip,
              child: SizedBox(width: 20, child: Align(
                alignment: start ? Alignment.centerLeft : Alignment.centerRight,
                child: DecoratedBox(
                  decoration: BoxDecoration(color: CP.primary, borderRadius: BorderRadius.circular(3)),
                  child: const SizedBox(width: 8, height: 22,
                    child: Center(child: SizedBox(width: 2, height: 11,
                      child: ColoredBox(color: CP.bg)))),
                ),
              )),
            ),
          ),
        );
        return SizedBox(
          height: height,
          child: Stack(children: [
            Positioned.fill(child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapUp: (tap) => unawaited(_seekToMs(_snapTimelineTime((tap.localPosition.dx / width * duration).round()))),
              child: ColoredBox(color: color.withValues(alpha: .07)),
            )),
            for (final item in items)
              if (item.start < duration && item.end > item.start)
                Positioned(
                  left: x(item.start), top: 2, bottom: 2,
                  width: math.max(1.0, x(item.end) - x(item.start)),
                  child: Tooltip(
                    message: '$name · ${item.label}',
                    child: Material(
                      color: color.withValues(alpha: item.selected ? .92 : .44),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(3),
                        side: BorderSide(color: item.selected ? CP.primary : CP.border,
                          width: item.selected ? 1.5 : 1),
                      ),
                      child: InkWell(
                        onTap: item.select,
                        child: Stack(fit: StackFit.expand, children: [
                          if (item.film case final span?)
                            if (x(item.start) < x(_playheadMs) + box.maxWidth && x(item.end) > x(_playheadMs) - box.maxWidth)
                              LayoutBuilder(builder: (context, tile) {
                                const widthPerFrame = 76.0;
                                final count = (tile.maxWidth / widthPerFrame).ceil();
                                final center = x(_playheadMs) - x(item.start);
                                final radius = box.maxWidth * .65;
                                final begin = ((center - radius) / widthPerFrame).floor().clamp(0, count - 1);
                                final end = ((center + radius) / widthPerFrame).ceil().clamp(begin, count - 1);
                                return Stack(children: [
                                  for (var i = begin; i <= end; i++)
                                    Positioned(
                                      left: i * widthPerFrame, top: 0, bottom: 0,
                                      width: math.min(widthPerFrame, tile.maxWidth - i * widthPerFrame),
                                      child: FutureBuilder<Uint8List?>(
                                        future: _timelineMedia.thumbnail(
                                          span,
                                          timelineMs: item.start + (((i + .5) * widthPerFrame / tile.maxWidth).clamp(0, 1) * (item.end - item.start)).round(),
                                        ),
                                        builder: (context, result) => result.data == null ? const SizedBox.shrink()
                                          : Image.memory(result.data!, fit: BoxFit.cover, gaplessPlayback: true),
                                      ),
                                    ),
                                ]);
                              }),
                          if (item.art != null && x(item.start) < x(_playheadMs) + box.maxWidth * .8 &&
                              x(item.end) > x(_playheadMs) - box.maxWidth * .8)
                            FutureBuilder<Uint8List?>(
                              future: item.art!(),
                              builder: (context, data) => data.data == null ? const SizedBox.shrink()
                                : Opacity(opacity: .65, child: Image.memory(data.data!,
                                    gaplessPlayback: true, fit: name == 'Audio' ? BoxFit.fill : BoxFit.cover)),
                            ),
                          Align(alignment: Alignment.bottomCenter, child: DecoratedBox(
                            decoration: const BoxDecoration(color: Colors.black54),
                            child: Padding(padding: const EdgeInsets.symmetric(horizontal: 4),
                              child: Text(item.label, maxLines: 1, overflow: TextOverflow.clip,
                                style: const TextStyle(color: Colors.white, fontSize: 10))),
                          )),
                          if (item.selected && item.edit != null && item.apply != null) ...[
                            Positioned.fill(left: 8, right: 8, child: dragTarget(
                              createEdit: item.edit!, apply: item.apply!, label: item.label,
                              handle: TimelineRangeHandle.body, child: const SizedBox.expand(),
                            )),
                            if (x(item.end) - x(item.start) >= 32)
                              for (final start in [true, false])
                                Positioned(top: 0, bottom: 0,
                                  left: start ? 0 : null, right: start ? null : 0,
                                  child: Semantics(label: start ? 'Trim $name start' : 'Trim $name end',
                                    child: dragTarget(
                                      createEdit: item.edit!, apply: item.apply!, label: item.label,
                                      handle: start ? TimelineRangeHandle.start : TimelineRangeHandle.end,
                                      child: const SizedBox(width: 15,
                                        child: Center(child: SizedBox(width: 3, height: 14,
                                          child: ColoredBox(color: CP.primary))))))),
                          ],
                          if (item.film case final film?)
                            if (item.selected && x(item.end) - x(item.start) >= 54 &&
                                !_state.trackLocked(EditorTrack.video) &&
                                !film.clip.isFrozen && !film.clip.isReversed &&
                                film.clip.speedPoints.isEmpty && film.clip.keyframes.isEmpty) ...[
                              trimHandle(film, start: true),
                              trimHandle(film, start: false),
                            ],
                        ]),
                      ),
                    ),
                  ),
                ),
            Positioned.fill(child: IgnorePointer(child: ValueListenableBuilder(
              valueListenable: _rangeFeedback,
              builder: (context, feedback, _) {
                if (feedback == null || feedback.lane != name) return const SizedBox.shrink();
                return Stack(children: [
                  Positioned(left: x(feedback.range.start), top: 1, bottom: 1,
                    width: math.max(1.0, x(feedback.range.end) - x(feedback.range.start)),
                    child: DecoratedBox(
                      decoration: BoxDecoration(color: CP.panel,
                        border: Border.all(color: CP.primary, width: 1.5),
                        borderRadius: BorderRadius.circular(3)),
                      child: Center(child: Text(feedback.label, maxLines: 1,
                        overflow: TextOverflow.clip,
                        style: const TextStyle(color: CP.textHigh, fontSize: 10))),
                    )),
                ]);
              },
            ))),
            if (items.isEmpty)
              Positioned(left: 6, top: 2, child: IgnorePointer(child: Icon(icon, color: color, size: 13))),
          ]),
        );
      }

      return Listener(
        key: _timelineViewport,
        onPointerDown: _timelinePointerDown,
        onPointerMove: _timelinePointerMove,
        onPointerUp: _timelinePointerEnd,
        onPointerCancel: _timelinePointerEnd,
        behavior: HitTestBehavior.translucent,
        child: Stack(children: [
        Positioned.fill(child: NotificationListener<ScrollNotification>(
          onNotification: _timelineScrollEvent,
          child: SingleChildScrollView(
            controller: _timelineScroll, scrollDirection: Axis.horizontal,
            physics: _pinchSpan == null ? null : const NeverScrollableScrollPhysics(),
            padding: EdgeInsets.symmetric(horizontal: box.maxWidth / 2),
            child: SizedBox(width: width, child: Column(children: [
            SizedBox(height: 16, child: LayoutBuilder(builder: (context, _) {
              final minimum = (64 * duration / width).ceil();
              final units = [250, 500, 1000, 2000, 5000, 10000, 30000, 60000];
              final step = units.firstWhere((unit) => unit >= minimum,
                orElse: () => ((minimum + 59999) ~/ 60000) * 60000);
              final window = (box.maxWidth * duration / width).ceil();
              final first = math.max(0, (_playheadMs - window) ~/ step * step);
              final last = math.min(duration, _playheadMs + window);
              return Stack(clipBehavior: Clip.hardEdge, children: [
                for (var mark = first; mark <= last; mark += step)
                  Positioned(left: x(mark) + 4, child: Text(_formatMs(mark),
                    style: const TextStyle(fontSize: 9, color: Colors.white70))),
              ]);
            })),
            lane('Video', Icons.movie_outlined, 46, CP.clipVideo, [
              for (final (index, span) in _videoTimeline.spans.indexed)
                (start: span.startMs, end: span.endMs, label: span.clip.label,
                  selected: index == _selectedClipIndex, art: null, film: span, edit: null, apply: null, select: () {
                    setState(() {
                      _selectedClipIndex = index;
                      if ([TimelineTool.text, TimelineTool.captions, TimelineTool.stickers, TimelineTool.audio].contains(_activeTool)) {
                        _activeTool = TimelineTool.edit;
                      }
                    });
                    if (_playheadMs < span.startMs || _playheadMs >= span.endMs) {
                      unawaited(_seekToMs(span.startMs));
                    }
                  }),
            ]),
            if (!_state.trackHidden(EditorTrack.layers))
              ...[
              if (_state.overlays.isEmpty) lane('Overlay', Icons.layers_outlined, 36, CP.clipOverlay, []),
              for (final (index, item) in _state.overlays.indexed)
              lane('Overlay ${index + 1}', Icons.layers_outlined, 36, CP.clipOverlay, [
                (start: item.startMs, end: item.endMs, label: item.label,
                  selected: _selectedOverlayId == item.id, art: null, film: null,
                  edit: _state.trackLocked(EditorTrack.layers) ? null : () => _makeTimelineRangeEdit(
                    item.startMs, item.endMs,
                    minimumStart: item.videoPath != null || item.sequenceDirectory != null ? item.startMs : 0,
                    maximumEnd: item.sequenceDirectory != null ? item.endMs : null,
                  ),
                  apply: (range, _) => _updateOverlay(item.copyWith(startMs: range.start, endMs: range.end)),
                  select: () {
                    setState(() {
                      _selectedTextId = null;
                      _selectedOverlayId = item.id;
                      _activeTool = TimelineTool.stickers;
                    });
                    unawaited(_seekToMs(item.startMs));
                  }),
            ]),
              ],
            if (!_state.trackHidden(EditorTrack.text))
              ...[
              if (_timelineTitles.isEmpty) lane('Text', Icons.title, 36, CP.clipText, []),
              for (final (index, item) in _timelineTitles.indexed)
              lane('Text ${index + 1}', Icons.title, 36, CP.clipText, [
                (start: item.startMs, end: item.endMs, label: item.text,
                  selected: _selectedTextId == item.id, art: null, film: null,
                  edit: _state.trackLocked(EditorTrack.text) ? null :
                    () => _makeTimelineRangeEdit(item.startMs, item.endMs),
                  apply: (range, _) => _updateTextItem(item.copyWith(startMs: range.start, endMs: range.end)),
                  select: () {
                    setState(() {
                      _selectedOverlayId = null;
                      _selectedTextId = item.id;
                      _activeTool = item.isCaption ? TimelineTool.captions : TimelineTool.text;
                    });
                    unawaited(_seekToMs(item.startMs));
                  }),
            ]),
              ],
            if (!_state.trackHidden(EditorTrack.text))
            lane('Captions', Icons.closed_caption_outlined, 36, CP.clipCaption, [
              for (final item in _state.textLayers.where((item) => item.isCaption))
                (start: item.startMs, end: item.endMs, label: item.text,
                  selected: _selectedTextId == item.id, art: null, film: null,
                  edit: _state.trackLocked(EditorTrack.text) ? null :
                    () => _makeTimelineRangeEdit(item.startMs, item.endMs, captionId: item.id),
                  apply: (range, _) => _saveCaptionRange(item, range.start, range.end),
                  select: () {
                    setState(() {
                      _selectedTextId = item.id;
                      _selectedOverlayId = null;
                      _activeTool = item.isCaption ? TimelineTool.captions : TimelineTool.text;
                    });
                    unawaited(_seekToMs(item.startMs));
                  }),
            ]),
            if (!_state.trackHidden(EditorTrack.audio))
              ...[
              if (_state.audioTracks.isEmpty) lane('Audio', Icons.audiotrack, 40, CP.clipAudio, []),
              for (final (index, item) in _state.audioTracks.indexed)
              lane('Audio ${index + 1}', Icons.audiotrack, 40, CP.clipAudio, [
                (start: item.startMs, end: item.startMs + item.durationMs, label: item.title,
                  selected: _selectedAudioId == item.id, art: () => _timelineMedia.waveform(item, duration), film: null,
                  edit: _state.trackLocked(EditorTrack.audio) ? null : () => _makeTimelineRangeEdit(
                    item.startMs, item.startMs + item.durationMs,
                    minimumStart: item.startMs, maximumEnd: item.startMs + item.durationMs,
                  ),
                  apply: (range, handle) {
                    final source = handle == TimelineRangeHandle.start
                        ? (item.sourceStartMs ?? 0) + ((range.start - item.startMs) * item.speed).round()
                        : item.sourceStartMs;
                    final edited = item.copyWith(startMs: range.start,
                      durationMs: range.end - range.start, sourceStartMs: source);
                    _commitState(_state.copyWith(audioTracks: [
                      for (final track in _state.audioTracks) track.id == item.id ? edited : track,
                    ]));
                  },
                  select: () {
                    setState(() {
                      _activeTool = TimelineTool.audio;
                      _selectedTextId = null;
                      _selectedOverlayId = null;
                      _selectedAudioId = item.id;
                    });
                    unawaited(_seekToMs(item.startMs));
                  }),
              ]),
              ],
            for (final item in _state.timedLooks)
              lane(item.kind.name, Icons.auto_awesome_outlined, 36, CP.primary, [
                (start: item.startMs, end: item.endMs, label: item.preset,
                  selected: _selectedLookId == item.id, art: null, film: null,
                  edit: item.locked ? null : () => _makeTimelineRangeEdit(item.startMs, item.endMs),
                  apply: (range, _) => _storeTimedLook(item.copyWith(startMs: range.start, endMs: range.end)),
                  select: () {
                    setState(() {
                      _selectedLookId = item.id;
                      _activeTool = switch (item.kind) {
                        TimedLookKind.effect => TimelineTool.effects,
                        TimedLookKind.filter => TimelineTool.filters,
                        TimedLookKind.adjustment => TimelineTool.adjust,
                      };
                      _selectedTextId = null;
                      _selectedOverlayId = null;
                    });
                    unawaited(_seekToMs(item.startMs));
                  }),
              ]),
            ])),
          ),
        )),
        Positioned(
          left: 0, top: 16, width: 74,
          child: Column(children: [
            laneHeader('Video', Icons.movie_outlined, 46, TimelineTool.edit),
            if (!_state.trackHidden(EditorTrack.layers))
              for (var i = 0; i < math.max(1, _state.overlays.length); i++)
                laneHeader('Overlay', Icons.layers_outlined, 36, TimelineTool.stickers),
            if (!_state.trackHidden(EditorTrack.text)) ...[
              for (var i = 0; i < math.max(1, _timelineTitles.length); i++)
                laneHeader('Text', Icons.title, 36, TimelineTool.text),
              laneHeader('Captions', Icons.closed_caption_outlined, 36, TimelineTool.captions),
            ],
            if (!_state.trackHidden(EditorTrack.audio))
              for (var i = 0; i < math.max(1, _state.audioTracks.length); i++)
                laneHeader('Audio', Icons.audiotrack, 40, TimelineTool.audio),
            for (final item in _state.timedLooks)
              laneHeader(item.kind.name, Icons.auto_awesome_outlined, 36, switch (item.kind) {
                TimedLookKind.effect => TimelineTool.effects,
                TimedLookKind.filter => TimelineTool.filters,
                TimedLookKind.adjustment => TimelineTool.adjust,
              }),
          ]),
        ),
        Positioned(
          left: box.maxWidth / 2, top: 0, bottom: 0,
          child: const IgnorePointer(child: SizedBox(width: 2, child: ColoredBox(color: CP.primary))),
        ),
      ]));
    });
  }

  Widget _bottomTool(IconData icon, String label, TimelineTool tool) {
    final active = _activeTool == tool;
    return InkWell(
      onTap: () => setState(() => _activeTool = tool),
      child: SizedBox(
        width: 72,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: active
                    ? _accent.withValues(alpha: 0.24)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                icon,
                size: 21,
                color: active ? _accent : Colors.white60,
              ),
            ),
            const SizedBox(height: 1),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10,
                color: active ? _accent : Colors.white60,
                fontWeight: active ? FontWeight.w700 : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildToolPanel(VideoClipSegment? clip, TextLayerItem? selectedText) {
    switch (_activeTool) {
      case TimelineTool.captions:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (selectedText?.isCaption == true)
              Row(children: [
                Expanded(child: TextButton(onPressed: () => _captionStyles(selectedText!),
                  child: const Text('Templates'))),
                Expanded(child: TextButton(onPressed: _showCaptionsList,
                  child: const Text('Caption list'))),
                IconButton(tooltip: 'Delete selected caption', icon: const Icon(Icons.delete_outline),
                  onPressed: () => _deleteCaptions({selectedText!.id})),
              ])
            else
              Row(children: [
                if (Platform.isAndroid)
                  Expanded(child: BrandButton(
                    key: const ValueKey('auto-captions-entry'),
                    onPressed: _captionFlowOpen || _isExporting || _renderingPreview
                        ? null : _offlineAutomaticCaptions,
                    icon: Icons.closed_caption_outlined,
                    child: const Text('Auto Captions'),
                  )),
                TextButton(onPressed: _showCaptionsList, child: const Text('Caption list')),
              ]),
            Expanded(child: SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(
              children: [
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor:
                    _isListeningCaptions ? Colors.redAccent : _accent,
                    foregroundColor: CP.bg,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                  onPressed: _toggleLiveSpeechCaptions,
                  icon: Icon(_isListeningCaptions ? Icons.stop : Icons.mic,
                      size: 15),
                  label: Text(
                    _isListeningCaptions ? 'Stop Mic' : 'Voice Caption',
                    style: const TextStyle(
                        fontSize: 11.5, fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  onPressed: () => _addOrEditTextDialog(asCaption: true),
                  icon: const Icon(Icons.add, size: 15),
                  label: const Text('Add Caption',
                      style: TextStyle(fontSize: 11.5)),
                ),

                if (Platform.isAndroid && selectedText?.isCaption == true)
                  TextButton(onPressed: _offlineAutomaticCaptions, child: const Text('Auto Captions')),
                if (selectedText != null && selectedText.isCaption) ...[
                  TextButton(onPressed: () => _editCaptionRange(selectedText),
                    child: const Text('Timing')),
                  TextButton(onPressed: () => _addOrEditTextDialog(existing: selectedText, asCaption: true),
                    child: const Text('Edit words')),
                  TextButton(onPressed: () => _splitCaption(selectedText), child: const Text('Split')),
                  TextButton(onPressed: () => _mergeCaption(selectedText), child: const Text('Merge next')),
                  TextButton(onPressed: () => _duplicateCaption(selectedText), child: const Text('Duplicate caption')),
                  TextButton(onPressed: () => _updateTextItem(selectedText.copyWith(
                    x: 0, y: .72, scale: 1, rotationDeg: 0,
                  )), child: const Text('Reset transform')),
                ],
                TextButton(onPressed: _importCaptions, child: const Text('Import SRT')),
                TextButton(onPressed: _exportCaptions, child: const Text('Export SRT')),
                if (selectedText != null && selectedText.isCaption)
                  TextButton.icon(onPressed: () => _captionStyles(selectedText),
                    icon: const Icon(Icons.style_outlined), label: const Text('Styles')),
                if (selectedText != null && selectedText.isCaption)
                  TextButton.icon(onPressed: () => _followObject(text: selectedText),
                    icon: const Icon(Icons.track_changes), label: Text(selectedText.objectMotion.isEmpty ? 'Follow object' : 'Clear motion')),
                if (selectedText != null && selectedText.isCaption)
                  TextButton.icon(onPressed: () => _editLayerKeyframes(text: selectedText),
                    icon: const Icon(Icons.animation), label: const Text('Keyframes')),
              ],
            ))),
            if (selectedText != null && selectedText.isCaption)
              SizedBox(
                height: 28,
                child: Row(
                children: [
                  const SizedBox(
                      width: 20,
                      child: Text('X', style: TextStyle(fontSize: 11))),
                  Expanded(
                    child: Slider(
                      value: selectedText.x.clamp(-0.95, 0.95).toDouble(),
                      min: -0.95,
                      max: 0.95,
                      activeColor: _accent,
                      onChanged: (v) => _updateTextItem(
                          selectedText.copyWith(x: v),
                          recordUndo: false),
                    ),
                  ),
                  const SizedBox(
                      width: 20,
                      child: Text('Y', style: TextStyle(fontSize: 11))),
                  Expanded(
                    child: Slider(
                      value: selectedText.y.clamp(-0.95, 0.95).toDouble(),
                      min: -0.95,
                      max: 0.95,
                      activeColor: _accent,
                      onChanged: (v) => _updateTextItem(
                          selectedText.copyWith(y: v),
                          recordUndo: false),
                    ),
                  ),
                ],
                ),
              ),
          ],
        );

      case TimelineTool.text:
        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              children: [
                FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: _accent),
                  onPressed: () => _addOrEditTextDialog(asCaption: false),
                  icon: const Icon(Icons.add, size: 16),
                  label: const Text('Add Text', style: TextStyle(fontSize: 12)),
                ),
                const SizedBox(width: 8),
                if (selectedText != null) ...[
                  if (_state.textLayers.length > 1)
                    PopupMenuButton<int>(
                      tooltip: 'Text layer order',
                      onSelected: (destination) => _orderText(selectedText, destination),
                      itemBuilder: (_) {
                        final index = _state.textLayers.indexWhere((item) => item.id == selectedText.id);
                        final last = _state.textLayers.length - 1;
                        return [
                          if (index > 0) ...[
                            PopupMenuItem(value: index - 1, child: const Text('Send backward')),
                            const PopupMenuItem(value: 0, child: Text('Send to back')),
                          ],
                          if (index >= 0 && index < last) ...[
                            PopupMenuItem(value: index + 1, child: const Text('Bring forward')),
                            PopupMenuItem(value: last, child: Text('Bring to front')),
                          ],
                        ];
                      },
                    ),
                  IconButton(tooltip: 'Text keyframes', icon: const Icon(Icons.animation),
                    onPressed: () => _editLayerKeyframes(text: selectedText)),
                  IconButton(tooltip: selectedText.objectMotion.isEmpty ? 'Follow object' : 'Clear motion',
                    icon: const Icon(Icons.track_changes), onPressed: () => _followObject(text: selectedText)),
                  OutlinedButton.icon(
                    onPressed: () => _addOrEditTextDialog(
                        existing: selectedText,
                        asCaption: selectedText.isCaption),
                    icon: const Icon(Icons.edit, size: 15),
                    label: const Text('Edit', style: TextStyle(fontSize: 12)),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline,
                        color: Colors.redAccent, size: 20),
                    onPressed: () {
                      final next = _state.textLayers
                          .where((t) => t.id != selectedText.id)
                          .toList();
                      setState(() => _selectedTextId = null);
                      _commitState(_state.copyWith(textLayers: next));
                    },
                  ),
                ],
              ],
            ),
            if (selectedText != null)
              Row(
                children: [
                  const SizedBox(
                      width: 20,
                      child: Text('X', style: TextStyle(fontSize: 11))),
                  Expanded(
                    child: Slider(
                      value: selectedText.x.clamp(-0.95, 0.95).toDouble(),
                      min: -0.95,
                      max: 0.95,
                      activeColor: _accent,
                      onChanged: (v) => _updateTextItem(
                          selectedText.copyWith(x: v),
                          recordUndo: false),
                    ),
                  ),
                  const SizedBox(
                      width: 20,
                      child: Text('Y', style: TextStyle(fontSize: 11))),
                  Expanded(
                    child: Slider(
                      value: selectedText.y.clamp(-0.95, 0.95).toDouble(),
                      min: -0.95,
                      max: 0.95,
                      activeColor: _accent,
                      onChanged: (v) => _updateTextItem(
                          selectedText.copyWith(y: v),
                          recordUndo: false),
                    ),
                  ),
                ],
              ),
          ],
        );

      case TimelineTool.stickers:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [
              TextButton.icon(onPressed: () => _addVisualLayer(),
                icon: const Icon(Icons.image_outlined), label: const Text('Add image')),
              TextButton.icon(onPressed: () => _addVisualLayer(video: true),
                icon: const Icon(Icons.videocam_outlined), label: const Text('Add muted video')),
              if (_selectedOverlayId != null) ...[
                TextButton(onPressed: () => _moveOverlay(1), child: const Text('Raise layer')),
                TextButton(onPressed: () => _moveOverlay(-1), child: const Text('Lower layer')),
                for (final layer in _state.overlays.where((item) => item.id == _selectedOverlayId))
                  TextButton.icon(onPressed: () => _followObject(overlay: layer), icon: const Icon(Icons.track_changes),
                    label: Text(layer.personMotion.isEmpty ? 'Follow object' : 'Clear motion')),
                for (final layer in _state.overlays.where((item) => item.id == _selectedOverlayId))
                  TextButton.icon(onPressed: () => _editLayerKeyframes(overlay: layer),
                    icon: const Icon(Icons.animation), label: const Text('Keyframes')),
                if (Platform.isAndroid)
                  TextButton.icon(onPressed: _followPerson, icon: const Icon(Icons.track_changes),
                    label: Text(_state.overlays.any((layer) => layer.id == _selectedOverlayId && layer.personMotion.isNotEmpty)
                        ? 'Clear tracking' : 'Follow person')),
              ],
              if (Platform.isAndroid) ...[
                TextButton.icon(onPressed: () => _addAiImageLayer(frame: false),
                  icon: const Icon(Icons.person_outline), label: const Text('Remove image background')),
                TextButton.icon(onPressed: _addAiVideoCutout,
                  icon: const Icon(Icons.video_camera_back_outlined), label: const Text('Video cutout')),
                TextButton.icon(onPressed: () => _addAiImageLayer(frame: true),
                  icon: const Icon(Icons.center_focus_strong), label: const Text('Frame person in image')),
              ],
              for (final sticker in _stickers)
                TextButton(onPressed: () => _addVisualLayer(sticker: sticker), child: Text(sticker)),
            ])),
            if (_state.overlays.isNotEmpty)
            Expanded(
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  for (final layer in _state.overlays)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ActionChip(label: Text(layer.label), onPressed: () => _editVisualLayer(layer)),
                    ),
                ],
              ),
            ),
          ],
        );

      case TimelineTool.effects:
        return ListView(children: [
          _timedLookActions(TimedLookKind.effect),
          Row(children: [
            Expanded(child: OutlinedButton.icon(icon: const Icon(Icons.search),
              label: Text(_state.effectPreset == 'None' ? 'Browse effects' : _state.effectPreset),
              onPressed: () async {
                final value = await openEditorLibrary(context, title: 'Effects',
                  options: _effects, selected: _state.effectPreset);
                if (mounted && value != null) _commitState(_state.copyWith(effectPreset: value));
              })),
            if (_state.effectPreset != 'None')
              IconButton(tooltip: 'Render effect preview', icon: const Icon(Icons.play_circle_outline),
                onPressed: _openRenderedPreview),
          ]),
          if (_state.effectPreset != 'None') Row(children: [
            const Text('Intensity'),
            Expanded(child: Slider(
              value: _state.adjustments.effectIntensity.clamp(0.0, 1.0),
              onChanged: (value) => _commitState(_state.copyWith(adjustments:
                _state.adjustments.copyWith(effectIntensity: value)), recordUndo: false),
              onChangeEnd: (_) => _flushGesture(),
            )),
            Text('${(_state.adjustments.effectIntensity * 100).round()}%'),
          ]),
        ]);

      case TimelineTool.filters:
        return ListView(children: [
          _timedLookActions(TimedLookKind.filter),
          OutlinedButton.icon(icon: const Icon(Icons.search),
          label: Text(_state.filterPreset == 'None' ? 'Browse filters' : _state.filterPreset),
          onPressed: () async {
            final index = _videoTimeline.indexAt(_playheadMs);
            final span = index < 0 ? null : _videoTimeline.spans[index];
            final frame = span == null ? null : await _timelineMedia.thumbnail(span, timelineMs: _playheadMs);
            if (!mounted) return;
            final value = await openEditorLibrary(
              context, title: 'Filters', options: _filters,
              selected: _state.filterPreset, icon: Icons.palette_outlined,
              preview: frame == null ? null : (name) => ColorFiltered(
                colorFilter: ColorFilter.matrix(GalleryExportService.colorMatrix(
                  _state.copyWith(filterPreset: name),
                )),
                child: Image.memory(frame, fit: BoxFit.cover, width: double.infinity, height: 42),
              ),
            );
            if (mounted && value != null) _commitState(_state.copyWith(filterPreset: value));
          },
        )]);

      case TimelineTool.adjust:
        Widget adjustment(String title, double value, double min, double max,
            ColorAdjustments Function(double) update) {
          return Row(children: [
            SizedBox(width: 72, child: Text(title,
                style: const TextStyle(fontSize: 11))),
            Expanded(child: Slider(
              value: value.clamp(min, max).toDouble(),
              min: min, max: max, activeColor: _accent,
              onChangeStart: (_) => _flushGesture(),
              onChangeEnd: (_) => _flushGesture(),
              onChanged: (v) => _commitState(
                _state.copyWith(adjustments: update(v)), recordUndo: false),
            )),
            SizedBox(width: 40, child: Text(value.toStringAsFixed(2),
                style: const TextStyle(fontSize: 10))),
          ]);
        }
        return ListView(children: [
          _timedLookActions(TimedLookKind.adjustment),
          adjustment('Brightness', _state.adjustments.brightness, -.5, .5,
              (v) => _state.adjustments.copyWith(brightness: v)),
          adjustment('Contrast', _state.adjustments.contrast, .5, 1.8,
              (v) => _state.adjustments.copyWith(contrast: v)),
          adjustment('Saturation', _state.adjustments.saturation, 0, 2,
              (v) => _state.adjustments.copyWith(saturation: v)),
          adjustment('Exposure', _state.adjustments.exposure, -.5, .5,
              (v) => _state.adjustments.copyWith(exposure: v)),
          adjustment('Hue', _state.adjustments.hue, -180, 180,
              (v) => _state.adjustments.copyWith(hue: v)),
          adjustment('Lightness', _state.adjustments.lightness, -.5, .5,
              (v) => _state.adjustments.copyWith(lightness: v)),
          adjustment('RGB curve', _state.adjustments.masterMid, .1, .9,
              (v) => _state.adjustments.copyWith(masterMid: v)),
          adjustment('Red curve', _state.adjustments.redMid, .1, .9,
              (v) => _state.adjustments.copyWith(redMid: v)),
          adjustment('Green curve', _state.adjustments.greenMid, .1, .9,
              (v) => _state.adjustments.copyWith(greenMid: v)),
          adjustment('Blue curve', _state.adjustments.blueMid, .1, .9,
              (v) => _state.adjustments.copyWith(blueMid: v)),
          Row(children: [
            TextButton(onPressed: _importLut, child: const Text('Import .cube LUT')),
            if (_state.adjustments.lutPath.isNotEmpty)
              TextButton(onPressed: () => _commitState(_state.copyWith(adjustments:
                _state.adjustments.copyWith(lutPath: ''))), child: const Text('Remove LUT')),
          ]),
          TextButton(onPressed: () => _commitState(_state.copyWith(
              adjustments: const ColorAdjustments())),
              child: const Text('Reset adjustments')),
        ]);

      case TimelineTool.transitions:
        if (clip == null) return const SizedBox.shrink();
        if (_selectedClipIndex == 0) {
          return const Padding(
            padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Text(
              'Transitions connect two clips. Add another clip and select it to choose a transition.',
              style: TextStyle(color: CP.textMed, fontSize: 12),
            ),
          );
        }
        final selected = clip.transitionIn == 'Fade' ? 'Dip to black' : clip.transitionIn;
        return Column(children: [
          Row(children: [
            Expanded(child: OutlinedButton.icon(icon: const Icon(Icons.search),
              label: Text(selected == 'None' ? 'Browse transitions' : selected),
              onPressed: _selectedClipIndex == 0 ? null : () async {
                final value = await openEditorLibrary(context, title: 'Transitions',
                  options: _transitions, selected: selected, icon: Icons.compare);
                if (mounted && value != null && clip.id == _selectedClip?.id) {
                  _updateSelectedClip(clip.copyWith(transitionIn: value));
                }
              })),
            if (selected != 'None')
              IconButton(tooltip: 'Render transition preview', icon: const Icon(Icons.play_circle_outline),
                onPressed: _openRenderedPreview),
          ]),
          if (selected != 'None')
            Row(children: [
              const Text('Duration'),
              Expanded(child: Slider(
                min: 100, max: 2000, divisions: 19,
                value: clip.transitionDurationMs.clamp(100, 2000).toDouble(),
                onChanged: (value) => _updateSelectedClip(clip.copyWith(transitionDurationMs: value.round()), recordUndo: false),
                onChangeEnd: (_) => _flushGesture(),
              )),
              Text('${clip.transitionDurationMs} ms'),
            ]),
        ]);

      case TimelineTool.keyframes:
        if (clip == null) return const SizedBox.shrink();
        final animation = ClipAnimation(clip, _videoTimeline.spans[_selectedClipIndex].startMs);
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          TextButton.icon(onPressed: () => _editKeyframe(),
            icon: const Icon(Icons.add), label: const Text('Keyframe at playhead')),
          Expanded(child: ListView(scrollDirection: Axis.horizontal, children: [
            for (final keyframe in clip.keyframes)
              Padding(padding: const EdgeInsets.only(right: 6), child: ActionChip(
                label: Text('${ClipAnimation.properties[keyframe.property ?? 'scale']?.label ?? 'Keyframe'} · ${_formatMs(animation.localTime(keyframe))}'),
                onPressed: () => _editKeyframe(keyframe),
              )),
          ])),
        ]);

      case TimelineTool.background:
        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Canvas Background',
                style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            SizedBox(
              height: 34,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _bgColors.length,
                separatorBuilder: (_, _) => const SizedBox(width: 10),
                itemBuilder: (ctx, i) {
                  final col = _bgColors[i];
                  final active = _state.backgroundColor == col;
                  return GestureDetector(
                    onTap: () =>
                        _commitState(_state.copyWith(backgroundColor: col)),
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: col,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: active ? _accent : Colors.white30,
                          width: active ? 2.5 : 1,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        );

      case TimelineTool.speed:
        if (clip == null) return const SizedBox.shrink();
        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text(clip.speedPoints.isEmpty ? 'Speed ${clip.speed.toStringAsFixed(2)}×' : 'Continuous speed'),
              TextButton.icon(onPressed: clip.isFrozen ? null : _openSpeedCurve,
                icon: const Icon(Icons.show_chart), label: const Text('Curve')),
              PopupMenuButton<bool>(
                tooltip: 'Apply stepped speed ramp', onSelected: _applySpeedSteps,
                itemBuilder: (_) => const [
                  PopupMenuItem(value: true, child: Text('Accelerate in five steps')),
                  PopupMenuItem(value: false, child: Text('Decelerate in five steps')),
                ],
              ),
            ]),
            Slider(
              value: clip.speed.clamp(0.25, 3.0).toDouble(),
              min: 0.25,
              max: 3.0,
              divisions: 11,
              activeColor: _accent,
              onChanged: (v) =>
                  _updateSelectedClip(clip.copyWith(speed: v, speedPoints: const []), recordUndo: false),
              onChangeEnd: (_) => _flushGesture(),
            ),
          ],
        );

      case TimelineTool.volume:
        if (clip == null) return const SizedBox.shrink();
        return Row(
          children: [
            IconButton(
              icon: Icon(clip.isMuted ? Icons.volume_off : Icons.volume_up,
                  color: _accent),
              onPressed: () =>
                  _updateSelectedClip(clip.copyWith(isMuted: !clip.isMuted)),
            ),
            Expanded(
              child: Slider(
                value: clip.isMuted ? 0.0 : clip.volume,
                min: 0.0,
                max: 1.0,
                activeColor: _accent,
                onChanged: (v) => _updateSelectedClip(
                  clip.copyWith(volume: v, isMuted: v == 0),
                  recordUndo: false,
                ),
              ),
            ),
            Text('${((clip.isMuted ? 0 : clip.volume) * 100).round()}%'),
          ],
        );

      case TimelineTool.transform:
      case TimelineTool.crop:
        if (clip == null) return const SizedBox.shrink();
        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              children: [
                const SizedBox(
                    width: 56,
                    child: Text('Scale', style: TextStyle(fontSize: 11.5))),
                Expanded(
                  child: Slider(
                    value: clip.scale.clamp(0.4, 2.5).toDouble(),
                    min: 0.4,
                    max: 2.5,
                    activeColor: _accent,
                    onChanged: (v) => _updateSelectedClip(
                        clip.copyWith(scale: v),
                        recordUndo: false),
                  ),
                ),
                TextButton(
                  onPressed: () => _updateSelectedClip(
                    clip.copyWith(
                        posX: 0, posY: 0, scale: 1.0, rotationDeg: 0),
                  ),
                  child: const Text('Reset'),
                ),
              ],
            ),
          ],
        );

      case TimelineTool.audio:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: [
                TextButton.icon(onPressed: _pickAudioTrack,
                  icon: const Icon(Icons.music_note), label: const Text('Add audio')),
                TextButton.icon(onPressed: _extractAudioFromClip,
                  icon: const Icon(Icons.graphic_eq), label: const Text('Detach audio')),
                if (Platform.isAndroid)
                  TextButton.icon(onPressed: _recordingBusy ? null : _toggleVoiceover,
                    icon: Icon(_recordingPath == null ? Icons.mic : Icons.stop),
                    label: Text(_recordingPath == null ? 'Record voiceover' : 'Stop recording')),
              ]),
            ),
            Expanded(
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  for (final audio in _state.audioTracks)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: Row(children: [
                        IconButton(tooltip: 'Audio keyframes', icon: const Icon(Icons.animation),
                          onPressed: () => _editLayerKeyframes(audio: audio)),
                        ActionChip(
                        avatar: Icon(audio.isMuted ? Icons.volume_off : Icons.audiotrack),
                        label: Text('${audio.title} · ${_formatMs(audio.startMs)}'),
                        onPressed: () => _editAudio(audio),
                      )]),
                    ),
                ],
              ),
            ),
          ],
        );

      case TimelineTool.exportVideo:
        return Center(child: FilledButton.icon(
          onPressed: _isExporting || _renderingPreview ? null : _saveToGalleryAndFinish,
          icon: const Icon(Icons.file_upload_outlined), label: const Text('Export settings'),
        ));

      default:
        return Row(
          children: [
            Expanded(child: FilledButton(
              onPressed: _splitSelectedClipAtPlayhead,
              child: const FittedBox(fit: BoxFit.scaleDown, child: Row(children: [
                Icon(Icons.content_cut, size: 16), SizedBox(width: 6), Text('Split Clip'),
              ])),
            )),
            const SizedBox(width: 8),
            Expanded(child: OutlinedButton(
              onPressed: _duplicateSelectedClip,
              child: const FittedBox(fit: BoxFit.scaleDown, child: Row(children: [
                Icon(Icons.copy, size: 16), SizedBox(width: 6), Text('Duplicate'),
              ])),
            )),
          ],
        );
    }
  }
}
