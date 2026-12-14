import 'editor_models.dart';

class PersonSequence {
  static const fps = 6;
  static const maximumSeconds = 30;
  static const maximumFrames = maximumSeconds * fps;

  static const supportedRates = [6, 12, 24];
  static int maximumAt(int rate) => switch (rate) {
    6 || 12 => 360,
    24 => 480,
    _ => 0,
  };
  static int durationMs(int frames, {int rate = fps}) => frames * 1000 ~/ rate;

  static String filename(int number) =>
      'frame_${number.toString().padLeft(4, '0')}.png';

  static String currentFrame(OverlayLayerItem item, int timeMs) {
    final index = ((timeMs - item.startMs) * item.sequenceFps ~/ 1000 + 1)
        .clamp(1, item.sequenceFrames);
    return '${item.sequenceDirectory}/${filename(index)}';
  }

  static List<String> ffmpegInput(OverlayLayerItem item) => [
    '-framerate',
    '${item.sequenceFps}',
    '-start_number',
    '1',
    '-i',
    '${item.sequenceDirectory}/frame_%04d.png',
  ];
}
