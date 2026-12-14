import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

class OverlayVideoPreview extends StatefulWidget {
  const OverlayVideoPreview({
    super.key,
    required this.path,
    required this.positionMs,
    required this.playing,
  });

  final String path;
  final int positionMs;
  final bool playing;

  @override
  State<OverlayVideoPreview> createState() => _OverlayVideoPreviewState();
}

class _OverlayVideoPreviewState extends State<OverlayVideoPreview> {
  late final VideoPlayerController _player;
  bool _ready = false;
  bool _failed = false;
  bool _syncing = false;

  @override
  void initState() {
    super.initState();
    _player = VideoPlayerController.file(
      File(widget.path),
      videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
    );
    unawaited(_open());
  }

  Future<void> _open() async {
    try {
      await _player.initialize();
      if (!mounted) return;
      await _player.setVolume(0);
      if (!mounted) return;
      setState(() => _ready = true);
      await _sync();
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  void didUpdateWidget(OverlayVideoPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    unawaited(_sync());
  }

  Future<void> _sync() async {
    if (!_ready || _failed || _syncing) return;
    _syncing = true;
    try {
      while (mounted) {
        final position = widget.positionMs;
        final playing = widget.playing;
        if (!playing && _player.value.isPlaying) await _player.pause();
        if (!mounted) return;
        final drift = (_player.value.position.inMilliseconds - position).abs();
        if (drift > (playing ? 140 : 1)) {
          await _player.seekTo(Duration(milliseconds: position));
        }
        if (!mounted) return;
        if (playing && !_player.value.isPlaying) await _player.play();
        if (!mounted ||
            (widget.positionMs == position && widget.playing == playing)) {
          return;
        }
      }
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    } finally {
      _syncing = false;
    }
  }

  @override
  void dispose() {
    unawaited(_player.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_failed) return const Center(child: Icon(Icons.broken_image_outlined));
    if (!_ready) return const Center(child: CircularProgressIndicator());
    return Center(
      child: AspectRatio(
        aspectRatio: _player.value.aspectRatio,
        child: VideoPlayer(_player),
      ),
    );
  }
}
