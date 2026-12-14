import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:video_player/video_player.dart';
import 'editor_models.dart';
import 'gallery_export_service.dart';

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
  static const Color _bgDark = Color(0xFF0A0C12);
  static const Color _surfaceCard = Color(0xFF141822);
  static const Color _surfaceElevated = Color(0xFF1C2230);
  static const Color _accentPurple = Color(0xFF7C3AED);
  static const Color _accentCyan = Color(0xFF22D3EE);
  static const Color _accentMint = Color(0xFF10B981);

  late EditorProjectState _state;
  late TimelineTool _activeTool;

  VideoPlayerController? _videoController;
  bool _isVideoReady = false;
  bool _isPlaying = false;
  int _playheadMs = 0;
  int _selectedClipIndex = 0;
  String? _selectedTextId;
  String? _selectedOverlayId;
  double _timelineZoom = 1.0;
  bool _isExporting = false;

  final stt.SpeechToText _speech = stt.SpeechToText();
  bool _speechAvailable = false;
  bool _isListeningCaptions = false;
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

  static const List<String> _filters = [
    'None',
    'Vivid',
    'Warm',
    'Cool',
    'B&W',
    'Vintage',
  ];

  static const List<String> _effects = [
    'None',
    'Shake',
    'Pulse',
    'Glitch',
    'Fade',
  ];

  static const List<String> _transitions = [
    'None',
    'Fade',
    'Slide Left',
    'Zoom In',
  ];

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
    _initVideo();
    _initSpeech();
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

  Future<void> _initVideo() async {
    try {
      final file = File(_state.videoPath);
      if (!await file.exists()) return;
      final controller = VideoPlayerController.file(file);
      await controller.initialize();
      final durationMs = controller.value.duration.inMilliseconds;
      controller.addListener(_onVideoTick);
      if (!mounted) {
        controller.dispose();
        return;
      }
      setState(() {
        _videoController = controller;
        _isVideoReady = true;
        if (durationMs > 0) {
          _state = _state.copyWith(rawVideoDurationMs: durationMs);
        }
      });
    } catch (_) {}
  }

  void _onVideoTick() {
    final c = _videoController;
    if (c == null || !_isVideoReady || !mounted) return;
    final posMs = c.value.position.inMilliseconds;
    final maxMs = _state.totalTimelineMs;
    if (_isPlaying) {
      if (posMs >= maxMs) {
        c.pause();
        c.seekTo(Duration.zero);
        setState(() {
          _isPlaying = false;
          _playheadMs = 0;
        });
      } else {
        setState(() => _playheadMs = posMs);
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _gestureTimer?.cancel();
    _autosaveTimer?.cancel();
    _flushGesture(notify: false); // never call setState inside dispose
    widget.onAutoSave?.call(_state); // final save
    _speech.stop();
    _videoController?.removeListener(_onVideoTick);
    _videoController?.dispose();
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
      _flushGesture();
      widget.onAutoSave?.call(_state);
    }
  }

  void _commitState(EditorProjectState nextState, {bool recordUndo = true}) {
    if (recordUndo) {
      // Use the state from before a running gesture, if there is one.
      final base = _gestureBase ?? _state;
      _gestureTimer?.cancel();
      _gestureTimer = null;
      _gestureBase = null;
      if (!identical(base, nextState)) _pushUndo(base);
    } else {
      _gestureBase ??= _state;
      _gestureTimer?.cancel();
      _gestureTimer =
          Timer(const Duration(milliseconds: 500), () => _flushGesture());
    }
    setState(() => _state = nextState);
    _syncPlayerSpeedAndVolume();
    _scheduleAutosave();
  }

  void _undo() {
    _flushGesture();
    if (_undoStack.isEmpty) return;
    final prev = _undoStack.removeLast();
    _redoStack.add(_state);
    setState(() {
      _state = prev;
      if (_selectedClipIndex >= _state.clips.length) {
        _selectedClipIndex = math.max(0, _state.clips.length - 1);
      }
    });
    _syncPlayerSpeedAndVolume();
    _scheduleAutosave();
  }

  void _redo() {
    _flushGesture();
    if (_redoStack.isEmpty) return;
    final next = _redoStack.removeLast();
    _undoStack.add(_state);
    setState(() {
      _state = next;
      if (_selectedClipIndex >= _state.clips.length) {
        _selectedClipIndex = math.max(0, _state.clips.length - 1);
      }
    });
    _syncPlayerSpeedAndVolume();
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

  void _syncPlayerSpeedAndVolume() {
    final c = _videoController;
    final clip = _selectedClip;
    if (c == null || !_isVideoReady || clip == null) return;
    c.setPlaybackSpeed(clip.isFrozen ? 0.1 : clip.speed.clamp(0.25, 2.0));
    final hasActiveAudio =
    _state.audioTracks.any((a) => !a.isMuted && a.volume > 0.5);
    final effectiveVol = clip.isMuted
        ? 0.0
        : (hasActiveAudio ? clip.volume * 0.45 : clip.volume).clamp(0.0, 1.0);
    c.setVolume(effectiveVol);
  }

  Future<void> _togglePlay() async {
    final c = _videoController;
    if (c != null && _isVideoReady) {
      if (_isPlaying) {
        await c.pause();
        if (mounted) setState(() => _isPlaying = false);
      } else {
        if (_playheadMs >= _state.totalTimelineMs) {
          await c.seekTo(Duration.zero);
          _playheadMs = 0;
        } else {
          await c.seekTo(Duration(milliseconds: _playheadMs));
        }
        _syncPlayerSpeedAndVolume();
        await c.play();
        if (mounted) setState(() => _isPlaying = true);
      }
    } else {
      setState(() => _isPlaying = !_isPlaying);
    }
  }

  Future<void> _seekToMs(int ms) async {
    final clamped = ms.clamp(0, _state.totalTimelineMs);
    setState(() => _playheadMs = clamped);
    final c = _videoController;
    if (c != null && _isVideoReady) {
      await c.seekTo(Duration(milliseconds: clamped));
    }
  }

  void _splitSelectedClipAtPlayhead() {
    if (_state.clips.isEmpty) return;
    final idx = _selectedClipIndex.clamp(0, _state.clips.length - 1);
    final clip = _state.clips[idx];

    int cursor = 0;
    for (int i = 0; i < idx; i++) {
      cursor += _state.clips[i].effectiveDurationMs;
    }
    final localOffsetMs = _playheadMs - cursor;
    const minSplit = 300;
    if (localOffsetMs <= minSplit ||
        localOffsetMs >= clip.effectiveDurationMs - minSplit) {
      _showToast('Move the playhead inside the clip before splitting.');
      return;
    }

    final splitRatio = localOffsetMs / clip.effectiveDurationMs;
    final sourceSplitMs = (clip.sourceStartMs +
        (clip.sourceEndMs - clip.sourceStartMs) * splitRatio)
        .round()
        .clamp(clip.sourceStartMs + 150, clip.sourceEndMs - 150);

    final firstPart = clip.copyWith(
      id: '${clip.id}_a_${DateTime.now().millisecondsSinceEpoch}',
      label: '${clip.label} (1)',
      sourceEndMs: sourceSplitMs,
    );
    final secondPart = clip.copyWith(
      id: '${clip.id}_b_${DateTime.now().millisecondsSinceEpoch}',
      label: '${clip.label} (2)',
      sourceStartMs: sourceSplitMs,
    );

    final updated = List<VideoClipSegment>.from(_state.clips)
      ..replaceRange(idx, idx + 1, [firstPart, secondPart]);

    _commitState(_state.copyWith(clips: updated));
    _showToast('Clip split into two parts.');
  }

  void _deleteSelectedClip() {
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

  void _addKeyframeAtPlayhead() {
    final clip = _selectedClip;
    if (clip == null) return;
    final kf = KeyframePoint(
      id: 'kf_${DateTime.now().microsecondsSinceEpoch}',
      timeMs: _playheadMs,
      value: clip.scale,
    );
    final nextKfs = [...clip.keyframes, kf]
      ..sort((a, b) => a.timeMs.compareTo(b.timeMs));
    _updateSelectedClip(clip.copyWith(keyframes: nextKfs));
    _showToast('Keyframe added at ${_formatMs(_playheadMs)}.');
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

  Future<void> _addOrEditTextDialog({
    TextLayerItem? existing,
    bool asCaption = false,
  }) async {
    final textCtrl = TextEditingController(text: existing?.text ?? '');
    double fontSize = existing?.fontSize ?? (asCaption ? 20 : 24);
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
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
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
                      min: 14,
                      max: 46,
                      activeColor: _accentCyan,
                      onChanged: (v) => setDlg(() => fontSize = v),
                    ),
                  ),
                  Text('${fontSize.round()}'),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  Colors.white,
                  Colors.amberAccent,
                  _accentCyan,
                  _accentMint,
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
          ),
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

  Future<void> _pickAudioTrack() async {
    final res = await FilePicker.pickFiles(type: FileType.audio);
    if (!mounted || res == null || res.isEmpty) return;
    final f = res.first;
    final track = AudioTrackItem(
      id: 'aud_${DateTime.now().millisecondsSinceEpoch}',
      title: f.name,
      filePath: f.path ?? f.name,
      startMs: _playheadMs,
      durationMs: math.max(3000, _state.totalTimelineMs - _playheadMs),
      volume: 0.85,
    );
    _commitState(_state.copyWith(audioTracks: [..._state.audioTracks, track]));
    _syncPlayerSpeedAndVolume();
    _showToast('Added audio: ${f.name}');
  }

  void _extractAudioFromClip() {
    final clip = _selectedClip;
    if (clip == null) return;
    final extracted = AudioTrackItem(
      id: 'ext_${DateTime.now().millisecondsSinceEpoch}',
      title: 'Extracted • ${clip.label}',
      filePath: _state.videoPath,
      startMs: _playheadMs,
      durationMs: clip.effectiveDurationMs,
      volume: clip.isMuted ? 0.0 : clip.volume,
      isExtracted: true,
    );
    _commitState(
        _state.copyWith(audioTracks: [..._state.audioTracks, extracted]));
    _showToast('Extracted audio track added to timeline.');
  }

  Future<void> _saveToGalleryAndFinish() async {
    if (_isExporting) return;
    setState(() => _isExporting = true);

    final result = await GalleryExportService.exportVideoToGallery(
      project: _state,
    );

    if (!mounted) return;
    setState(() => _isExporting = false);

    if (!result.savedToGallery || result.filePath.isEmpty) {
      _showToast(result.message ?? 'Could not save video to Gallery.');
      return;
    }

    final updatedState = _state.copyWith(
      savedGalleryPath: result.filePath,
      lastModified: DateTime.now(),
    );
    setState(() => _state = updatedState);
    _showToast(result.message ?? 'Video saved.');
    Navigator.of(context).pop(updatedState);
  }

  String _answerFeatureQuestion(String rawQuery) {
    final q = rawQuery.toLowerCase();
    if (q.contains('text') || q.contains('drag') || q.contains('move')) {
      return 'After adding text or a sticker, drag it directly with your finger on the preview canvas. You can also select a text layer and fine-tune X and Y with sliders.';
    }
    if (q.contains('caption') || q.contains('voice') || q.contains('mic')) {
      return 'Open Captions and tap Voice Caption to speak real caption lines, or tap Add Caption to type captions manually.';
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
                            color: _accentPurple.withValues(alpha: 0.22),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.auto_awesome,
                              color: _accentCyan, size: 18),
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
                                    ? _accentPurple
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
                            backgroundColor: _accentPurple,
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
    final selectedText = _selectedText;
    final activeTexts = _state.textLayers
        .where((t) => _playheadMs >= t.startMs && _playheadMs <= t.endMs)
        .toList();
    final activeOverlays = _state.overlays
        .where((o) => _playheadMs >= o.startMs && _playheadMs <= o.endMs)
        .toList();

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_isExporting) {
          Navigator.of(context).pop(_state);
        }
      },
      child: Scaffold(
        backgroundColor: _bgDark,
        appBar: AppBar(
          backgroundColor: _surfaceCard,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new, size: 18),
            onPressed: _isExporting ? null : () => Navigator.of(context).pop(_state),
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
                '${_state.aspectRatioLabel} • ${_state.resolution} • ${_state.fps}fps',
                style: const TextStyle(fontSize: 11, color: Colors.white54),
              ),
            ],
          ),
          actions: [
            IconButton(
              tooltip: 'Feature Guide Bot',
              icon: const Icon(Icons.help_outline, color: _accentCyan),
              onPressed: _openGuideChatbot,
            ),
            IconButton(
              tooltip: 'Undo',
              icon: Icon(Icons.undo,
                  color: _undoStack.isNotEmpty ? Colors.white : Colors.white24),
              onPressed: _undoStack.isNotEmpty ? _undo : null,
            ),
            IconButton(
              tooltip: 'Redo',
              icon: Icon(Icons.redo,
                  color: _redoStack.isNotEmpty ? Colors.white : Colors.white24),
              onPressed: _redoStack.isNotEmpty ? _redo : null,
            ),
            Padding(
              padding: const EdgeInsets.only(right: 10),
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: _accentPurple,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                ),
                onPressed: () =>
                    setState(() => _activeTool = TimelineTool.exportVideo),
                child: const Text('Export',
                    style:
                    TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
              ),
            ),
          ],
        ),
        body: Column(
          children: [
            Expanded(
              flex: 5,
              child: Container(
                width: double.infinity,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xFF0E111A), _bgDark],
                  ),
                ),
                padding: const EdgeInsets.all(10),
                child: Center(
                  child: AspectRatio(
                    aspectRatio:
                    _state.aspectRatioValue,
                    child: LayoutBuilder(
                      builder: (ctx, box) {
                        final w = box.maxWidth;
                        final h = box.maxHeight;
                        return GestureDetector(
                          onTap: () {
                            setState(() {
                              _selectedTextId = null;
                              _selectedOverlayId = null;
                            });
                          },
                          onPanUpdate: (details) {
                            if (clip == null) return;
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
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                  color: _accentPurple.withValues(alpha: 0.45),
                                  width: 1.4),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.5),
                                  blurRadius: 18,
                                  offset: const Offset(0, 8),
                                ),
                              ],
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(16),
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  if (clip != null)
                                    Opacity(
                                      opacity: clip.opacity
                                          .clamp(0.05, 1.0)
                                          .toDouble(),
                                      child: Transform.translate(
                                        offset: Offset(
                                            clip.posX * w * 0.45,
                                            clip.posY * h * 0.45),
                                        child: Transform.rotate(
                                          angle:
                                          clip.rotationDeg * math.pi / 180,
                                          child: Transform.scale(
                                            scaleX: clip.scale *
                                                (clip.flipHorizontal ? -1 : 1),
                                            scaleY: clip.scale *
                                                (clip.flipVertical ? -1 : 1),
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
                                  ...activeOverlays.map((ov) {
                                    final selected = _selectedOverlayId == ov.id;
                                    final double left =
                                    ((ov.x + 1.0) * 0.5 * (w - 48.0))
                                        .clamp(6.0, math.max(6.0, w - 48.0))
                                        .toDouble();
                                    final double top =
                                    ((ov.y + 1.0) * 0.5 * (h - 48.0))
                                        .clamp(6.0, math.max(6.0, h - 48.0))
                                        .toDouble();
                                    return Positioned(
                                      left: left,
                                      top: top,
                                      child: GestureDetector(
                                        onTap: () => setState(
                                                () => _selectedOverlayId = ov.id),
                                        onPanUpdate: (d) {
                                          final idx = _state.overlays
                                              .indexWhere((x) => x.id == ov.id);
                                          if (idx < 0) return;
                                          final nextList =
                                          List<OverlayLayerItem>.from(
                                              _state.overlays);
                                          nextList[idx] = ov.copyWith(
                                            x: (ov.x +
                                                d.delta.dx /
                                                    math.max(1.0, w * 0.5))
                                                .clamp(-0.95, 0.95)
                                                .toDouble(),
                                            y: (ov.y +
                                                d.delta.dy /
                                                    math.max(1.0, h * 0.5))
                                                .clamp(-0.95, 0.95)
                                                .toDouble(),
                                          );
                                          // CHANGE: tracked as a gesture so undo works
                                          _commitState(
                                            _state.copyWith(overlays: nextList),
                                            recordUndo: false,
                                          );
                                        },
                                        child: Container(
                                          padding: const EdgeInsets.all(4),
                                          decoration: BoxDecoration(
                                            border: selected
                                                ? Border.all(
                                                color: _accentCyan,
                                                width: 1.5)
                                                : null,
                                            borderRadius:
                                            BorderRadius.circular(8),
                                          ),
                                          child: Transform.scale(
                                            scale: ov.scale,
                                            child: Text(
                                              ov.emojiOrIcon ?? '✨',
                                              style:
                                              const TextStyle(fontSize: 30),
                                            ),
                                          ),
                                        ),
                                      ),
                                    );
                                  }),
                                  ...activeTexts.map((txt) {
                                    final selected = _selectedTextId == txt.id;
                                    final double left =
                                    ((txt.x + 1.0) * 0.5 * (w - 140.0))
                                        .clamp(6.0, math.max(6.0, w - 140.0))
                                        .toDouble();
                                    final double top =
                                    ((txt.y + 1.0) * 0.5 * (h - 48.0))
                                        .clamp(6.0, math.max(6.0, h - 48.0))
                                        .toDouble();
                                    return Positioned(
                                      left: left,
                                      top: top,
                                      child: GestureDetector(
                                        onTap: () => setState(
                                                () => _selectedTextId = txt.id),
                                        onDoubleTap: () => _addOrEditTextDialog(
                                            existing: txt,
                                            asCaption: txt.isCaption),
                                        onPanUpdate: (d) {
                                          final idx = _state.textLayers
                                              .indexWhere((x) => x.id == txt.id);
                                          if (idx < 0) return;
                                          final nextList =
                                          List<TextLayerItem>.from(
                                              _state.textLayers);
                                          nextList[idx] = txt.copyWith(
                                            x: (txt.x +
                                                d.delta.dx /
                                                    math.max(1.0, w * 0.5))
                                                .clamp(-0.95, 0.95)
                                                .toDouble(),
                                            y: (txt.y +
                                                d.delta.dy /
                                                    math.max(1.0, h * 0.5))
                                                .clamp(-0.95, 0.95)
                                                .toDouble(),
                                          );
                                          // CHANGE: tracked as a gesture so undo works
                                          _commitState(
                                            _state.copyWith(textLayers: nextList),
                                            recordUndo: false,
                                          );
                                        },
                                        onPanEnd: (_) => _commitState(_state),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 10, vertical: 4),
                                          decoration: BoxDecoration(
                                            color: txt.backgroundColor,
                                            borderRadius:
                                            BorderRadius.circular(8),
                                            border: selected
                                                ? Border.all(
                                                color: _accentCyan,
                                                width: 1.5)
                                                : null,
                                          ),
                                          child: Text(
                                            txt.text,
                                            style: TextStyle(
                                              fontFamily: txt.fontFamily,
                                              fontSize: txt.fontSize,
                                              fontWeight: txt.fontWeight,
                                              color: txt.textColor,
                                            ),
                                          ),
                                        ),
                                      ),
                                    );
                                  }),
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
                                          color: _accentMint,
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
            Container(
              color: _surfaceCard,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
              child: Row(
                children: [
                  Text(
                    _formatMs(_playheadMs),
                    style: const TextStyle(
                        fontSize: 11.5, fontWeight: FontWeight.w600),
                  ),
                  Expanded(
                    child: Slider(
                      value: _playheadMs
                          .clamp(0, math.max(1, _state.totalTimelineMs))
                          .toDouble(),
                      min: 0,
                      max: math.max(1, _state.totalTimelineMs).toDouble(),
                      activeColor: _accentPurple,
                      onChanged: (v) => _seekToMs(v.round()),
                    ),
                  ),
                  Text(
                    _formatMs(_state.totalTimelineMs),
                    style:
                    const TextStyle(fontSize: 11, color: Colors.white54),
                  ),
                  const SizedBox(width: 4),
                  IconButton(
                    icon: Icon(
                      _isPlaying
                          ? Icons.pause_circle_filled
                          : Icons.play_circle_filled,
                      color: _accentPurple,
                      size: 34,
                    ),
                    onPressed: _togglePlay,
                  ),
                ],
              ),
            ),
            Container(
              height: 128,
              width: double.infinity,
              color: _surfaceElevated,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: _buildToolPanel(clip, selectedText),
            ),
            Container(
              height: 126,
              width: double.infinity,
              color: _bgDark,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    height: 30,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      children: [
                        _miniBtn(Icons.content_cut, 'Split',
                            _splitSelectedClipAtPlayhead),
                        _miniBtn(Icons.copy, 'Duplicate', _duplicateSelectedClip),
                        _miniBtn(
                            Icons.delete_outline, 'Delete', _deleteSelectedClip),
                        _miniBtn(Icons.zoom_in, 'Zoom+', () {
                          setState(() => _timelineZoom =
                              (_timelineZoom + 0.25).clamp(0.75, 2.5).toDouble());
                        }),
                        _miniBtn(Icons.zoom_out, 'Zoom-', () {
                          setState(() => _timelineZoom =
                              (_timelineZoom - 0.25).clamp(0.75, 2.5).toDouble());
                        }),
                      ],
                    ),
                  ),
                  Expanded(
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      itemCount: _state.clips.length,
                      itemBuilder: (ctx, idx) {
                        final c = _state.clips[idx];
                        final selected = idx == _selectedClipIndex;
                        final widthPx = (c.effectiveDurationMs / 1000.0 * 44 *
                            _timelineZoom)
                            .clamp(82.0, 440.0)
                            .toDouble();
                        return GestureDetector(
                          onTap: () {
                            setState(() => _selectedClipIndex = idx);
                            _syncPlayerSpeedAndVolume();
                          },
                          child: Container(
                            width: widthPx,
                            margin: const EdgeInsets.only(right: 6),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 6),
                            decoration: BoxDecoration(
                              color: selected
                                  ? _accentPurple.withValues(alpha: 0.28)
                                  : _surfaceCard,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: selected ? _accentPurple : Colors.white12,
                                width: selected ? 1.7 : 1,
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 34,
                                  height: double.infinity,
                                  decoration: BoxDecoration(
                                    color: Colors.black38,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: const Icon(Icons.movie_creation_outlined,
                                      size: 16, color: _accentCyan),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        c.label,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600),
                                      ),
                                      Text(
                                        '${(c.effectiveDurationMs / 1000).toStringAsFixed(1)}s • ${c.speed}x',
                                        style: const TextStyle(
                                            fontSize: 10,
                                            color: Colors.white60),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  Container(
                    height: 28,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Row(
                      children: [
                        InkWell(
                          onTap: () => _addOrEditTextDialog(asCaption: false),
                          child: Row(
                            children: [
                              const Icon(Icons.text_fields,
                                  size: 13, color: _accentCyan),
                              const SizedBox(width: 4),
                              Text('+ Text (${_state.textLayers.length})',
                                  style: const TextStyle(
                                      fontSize: 10.5, color: Colors.white70)),
                            ],
                          ),
                        ),
                        const SizedBox(width: 14),
                        InkWell(
                          onTap: _pickAudioTrack,
                          child: Row(
                            children: [
                              const Icon(Icons.audiotrack,
                                  size: 13, color: _accentMint),
                              const SizedBox(width: 4),
                              Text('+ Audio (${_state.audioTracks.length})',
                                  style: const TextStyle(
                                      fontSize: 10.5, color: Colors.white70)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Container(
              height: 58,
              color: _surfaceCard,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 6),
                children: [
                  _bottomTool(Icons.content_cut, 'Edit', TimelineTool.edit),
                  _bottomTool(Icons.closed_caption, 'Captions',
                      TimelineTool.captions),
                  _bottomTool(Icons.text_fields, 'Text', TimelineTool.text),
                  _bottomTool(Icons.emoji_emotions_outlined, 'Stickers',
                      TimelineTool.stickers),
                  _bottomTool(Icons.auto_awesome, 'Effects',
                      TimelineTool.effects),
                  _bottomTool(Icons.filter, 'Filter', TimelineTool.filters),
                  _bottomTool(Icons.tune, 'Adjust', TimelineTool.adjust),
                  _bottomTool(Icons.speed, 'Speed', TimelineTool.speed),
                  _bottomTool(Icons.volume_up, 'Volume', TimelineTool.volume),
                  _bottomTool(Icons.open_with, 'Transform',
                      TimelineTool.transform),
                  _bottomTool(Icons.swap_horiz, 'Transitions',
                      TimelineTool.transitions),
                  _bottomTool(Icons.key, 'Keyframes', TimelineTool.keyframes),
                  _bottomTool(
                      Icons.wallpaper, 'Background', TimelineTool.background),
                  _bottomTool(Icons.audiotrack, 'Audio', TimelineTool.audio),
                  _bottomTool(
                      Icons.file_upload, 'Export', TimelineTool.exportVideo),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _miniBtn(IconData icon, String label, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(right: 6),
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
              Icon(icon, size: 13, color: _accentCyan),
              const SizedBox(width: 4),
              Text(label, style: const TextStyle(fontSize: 10.5)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _bottomTool(IconData icon, String label, TimelineTool tool) {
    final active = _activeTool == tool;
    return InkWell(
      onTap: () => setState(() => _activeTool = tool),
      child: SizedBox(
        width: 68,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: active
                    ? _accentPurple.withValues(alpha: 0.24)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                icon,
                size: 18,
                color: active ? _accentCyan : Colors.white60,
              ),
            ),
            const SizedBox(height: 1),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10,
                color: active ? _accentCyan : Colors.white60,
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
            Row(
              children: [
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor:
                    _isListeningCaptions ? Colors.redAccent : _accentPurple,
                    foregroundColor: Colors.white,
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
              ],
            ),
            const SizedBox(height: 6),
            Expanded(
              child: selectedText != null
                  ? Row(
                children: [
                  const SizedBox(
                      width: 20,
                      child: Text('X', style: TextStyle(fontSize: 11))),
                  Expanded(
                    child: Slider(
                      value: selectedText.x.clamp(-0.95, 0.95).toDouble(),
                      min: -0.95,
                      max: 0.95,
                      activeColor: _accentCyan,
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
                      activeColor: _accentCyan,
                      onChanged: (v) => _updateTextItem(
                          selectedText.copyWith(y: v),
                          recordUndo: false),
                    ),
                  ),
                ],
              )
                  : const Center(
                child: Text(
                  'Drag captions with your finger or select one to adjust X/Y.',
                  style: TextStyle(fontSize: 11, color: Colors.white54),
                ),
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
                  style: FilledButton.styleFrom(backgroundColor: _accentPurple),
                  onPressed: () => _addOrEditTextDialog(asCaption: false),
                  icon: const Icon(Icons.add, size: 16),
                  label: const Text('Add Text', style: TextStyle(fontSize: 12)),
                ),
                const SizedBox(width: 8),
                if (selectedText != null) ...[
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
                      activeColor: _accentCyan,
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
                      activeColor: _accentCyan,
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
        return ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: _stickers.length,
          separatorBuilder: (_, __) => const SizedBox(width: 8),
          itemBuilder: (ctx, i) {
            final emoji = _stickers[i];
            return InkWell(
              onTap: () {
                final item = OverlayLayerItem(
                  id: 'ov_${DateTime.now().microsecondsSinceEpoch}',
                  label: emoji,
                  emojiOrIcon: emoji,
                  startMs: _playheadMs,
                  endMs: math.min(_state.totalTimelineMs, _playheadMs + 3500),
                );
                setState(() => _selectedOverlayId = item.id);
                _commitState(
                    _state.copyWith(overlays: [..._state.overlays, item]));
              },
              child: Container(
                width: 60,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: _surfaceCard,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white12),
                ),
                child: Text(emoji, style: const TextStyle(fontSize: 28)),
              ),
            );
          },
        );

      case TimelineTool.effects:
        return ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: _effects.length,
          separatorBuilder: (_, __) => const SizedBox(width: 8),
          itemBuilder: (ctx, i) {
            final eff = _effects[i];
            final active = _state.effectPreset == eff;
            return ChoiceChip(
              label: Text(eff),
              selected: active,
              selectedColor: _accentPurple,
              labelStyle: const TextStyle(color: Colors.white),
              onSelected: (_) =>
                  _commitState(_state.copyWith(effectPreset: eff)),
            );
          },
        );

      case TimelineTool.filters:
        return ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: _filters.length,
          separatorBuilder: (_, __) => const SizedBox(width: 8),
          itemBuilder: (ctx, i) {
            final f = _filters[i];
            final active = _state.filterPreset == f;
            return ChoiceChip(
              label: Text(f),
              selected: active,
              selectedColor: _accentPurple,
              labelStyle: const TextStyle(color: Colors.white),
              onSelected: (_) =>
                  _commitState(_state.copyWith(filterPreset: f)),
            );
          },
        );

      case TimelineTool.adjust:
        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              children: [
                const SizedBox(
                    width: 68,
                    child: Text('Brightness', style: TextStyle(fontSize: 11))),
                Expanded(
                  child: Slider(
                    value:
                    _state.adjustments.brightness.clamp(-0.5, 0.5).toDouble(),
                    min: -0.5,
                    max: 0.5,
                    activeColor: _accentCyan,
                    onChanged: (v) => _commitState(
                      _state.copyWith(
                          adjustments:
                          _state.adjustments.copyWith(brightness: v)),
                      recordUndo: false,
                    ),
                  ),
                ),
              ],
            ),
            Row(
              children: [
                const SizedBox(
                    width: 68,
                    child: Text('Contrast', style: TextStyle(fontSize: 11))),
                Expanded(
                  child: Slider(
                    value:
                    _state.adjustments.contrast.clamp(0.5, 1.8).toDouble(),
                    min: 0.5,
                    max: 1.8,
                    activeColor: _accentCyan,
                    onChanged: (v) => _commitState(
                      _state.copyWith(
                          adjustments:
                          _state.adjustments.copyWith(contrast: v)),
                      recordUndo: false,
                    ),
                  ),
                ),
              ],
            ),
          ],
        );

      case TimelineTool.transitions:
        if (clip == null) return const SizedBox.shrink();
        return ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: _transitions.length,
          separatorBuilder: (_, __) => const SizedBox(width: 8),
          itemBuilder: (ctx, i) {
            final tr = _transitions[i];
            final active = clip.transitionIn == tr;
            return ChoiceChip(
              label: Text(tr),
              selected: active,
              selectedColor: _accentPurple,
              labelStyle: const TextStyle(color: Colors.white),
              onSelected: (_) =>
                  _updateSelectedClip(clip.copyWith(transitionIn: tr)),
            );
          },
        );

      case TimelineTool.keyframes:
        if (clip == null) return const SizedBox.shrink();
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Keyframes: ${clip.keyframes.length} at ${_formatMs(_playheadMs)}',
              style: const TextStyle(fontSize: 12),
            ),
            FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: _accentPurple),
              onPressed: _addKeyframeAtPlayhead,
              icon: const Icon(Icons.add_circle_outline, size: 16),
              label: const Text('Add Keyframe', style: TextStyle(fontSize: 12)),
            ),
          ],
        );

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
                separatorBuilder: (_, __) => const SizedBox(width: 10),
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
                          color: active ? _accentCyan : Colors.white30,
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
            Text('Speed: ${clip.speed.toStringAsFixed(2)}x',
                style:
                const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
            Slider(
              value: clip.speed.clamp(0.25, 3.0).toDouble(),
              min: 0.25,
              max: 3.0,
              divisions: 11,
              activeColor: _accentCyan,
              onChanged: (v) =>
                  _updateSelectedClip(clip.copyWith(speed: v), recordUndo: false),
              onChangeEnd: (v) => _updateSelectedClip(clip.copyWith(speed: v)),
            ),
          ],
        );

      case TimelineTool.volume:
        if (clip == null) return const SizedBox.shrink();
        return Row(
          children: [
            IconButton(
              icon: Icon(clip.isMuted ? Icons.volume_off : Icons.volume_up,
                  color: _accentCyan),
              onPressed: () =>
                  _updateSelectedClip(clip.copyWith(isMuted: !clip.isMuted)),
            ),
            Expanded(
              child: Slider(
                value: clip.isMuted ? 0.0 : clip.volume,
                min: 0.0,
                max: 1.0,
                activeColor: _accentCyan,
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
                    activeColor: _accentCyan,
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
        return Row(
          children: [
            FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: _accentPurple),
              onPressed: _pickAudioTrack,
              icon: const Icon(Icons.music_note, size: 16),
              label: const Text('Add Audio', style: TextStyle(fontSize: 12)),
            ),
            const SizedBox(width: 8),
            OutlinedButton.icon(
              onPressed: _extractAudioFromClip,
              icon: const Icon(Icons.graphic_eq, size: 16),
              label: const Text('Extract Audio', style: TextStyle(fontSize: 12)),
            ),
          ],
        );

      case TimelineTool.exportVideo:
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '${_state.resolution} • ${_state.fps} FPS (${_state.aspectRatioLabel})',
                  style: const TextStyle(
                      fontSize: 12.5, fontWeight: FontWeight.bold),
                ),
                Text(
                  'Duration: ${_formatMs(_state.totalTimelineMs)} • Filter: ${_state.filterPreset}',
                  style: const TextStyle(fontSize: 11, color: Colors.white60),
                ),
              ],
            ),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: _accentMint,
                foregroundColor: Colors.black,
              ),
              onPressed: _isExporting ? null : _saveToGalleryAndFinish,
              icon: _isExporting
                  ? const SizedBox(
                width: 15,
                height: 15,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: Colors.black),
              )
                  : const Icon(Icons.save_alt, size: 16),
              label: Text(_isExporting ? 'Saving...' : 'Save Video'),
            ),
          ],
        );

      default:
        return Row(
          children: [
            FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: _accentPurple),
              onPressed: _splitSelectedClipAtPlayhead,
              icon: const Icon(Icons.content_cut, size: 16),
              label: const Text('Split Clip', style: TextStyle(fontSize: 12)),
            ),
            const SizedBox(width: 8),
            OutlinedButton.icon(
              onPressed: _duplicateSelectedClip,
              icon: const Icon(Icons.copy, size: 16),
              label: const Text('Duplicate', style: TextStyle(fontSize: 12)),
            ),
          ],
        );
    }
  }
}

