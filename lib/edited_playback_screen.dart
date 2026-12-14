import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import 'theme.dart';

class EditedPlaybackScreen extends StatelessWidget {
  const EditedPlaybackScreen({super.key, required this.player});
  final VideoPlayerController player;

  String _time(Duration time) =>
      '${time.inMinutes}:${(time.inSeconds % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: CP.bg,
    appBar: AppBar(
      leading: IconButton(
        tooltip: 'Return to editor',
        onPressed: () => Navigator.of(context).pop(player.value.position),
        icon: const Icon(Icons.close),
      ),
      title: const Text('Edited preview'),
    ),
    body: SafeArea(
      top: false,
      child: Column(
        children: [
          Expanded(
            child: Center(
              child: AspectRatio(
                aspectRatio: player.value.aspectRatio,
                child: VideoPlayer(player),
              ),
            ),
          ),
          VideoProgressIndicator(
            player,
            allowScrubbing: true,
            padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 20),
            colors: const VideoProgressColors(playedColor: CP.primary),
          ),
          ValueListenableBuilder<VideoPlayerValue>(
            valueListenable: player,
            builder: (context, value, _) => Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('${_time(value.position)} / ${_time(value.duration)}'),
                const SizedBox(width: 18),
                IconButton.filled(
                  tooltip: value.isPlaying ? 'Pause preview' : 'Play preview',
                  onPressed: () async {
                    if (value.isPlaying) {
                      await player.pause();
                    } else {
                      if (value.isCompleted) await player.seekTo(Duration.zero);
                      await player.play();
                    }
                  },
                  icon: Icon(value.isPlaying ? Icons.pause : Icons.play_arrow),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
      ),
    ),
  );
}
