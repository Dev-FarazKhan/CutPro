import 'editor_models.dart';

class SpeedSteps {
  static List<VideoClipSegment> create(
    VideoClipSegment clip, {
    required bool accelerate,
    required String id,
  }) {
    const rates = [.5, .75, 1.0, 1.5, 2.0];
    final length = clip.rawDurationMs;
    if (id.trim().isEmpty ||
        clip.sourceStartMs < 0 ||
        clip.sourceEndMs <= clip.sourceStartMs ||
        !clip.speed.isFinite ||
        clip.speed <= 0 ||
        length < 1000 ||
        clip.isFrozen ||
        clip.isReversed ||
        clip.speedPoints.isNotEmpty ||
        clip.keyframes.isNotEmpty) {
      return const [];
    }
    final baseRate = clip.speed.clamp(.25, 4.0);
    return [
      for (var i = 0; i < rates.length; i++)
        clip.copyWith(
          id: '${id}_$i',
          label: '${clip.label} · ${i + 1}',
          sourceStartMs: clip.sourceStartMs + length * i ~/ rates.length,
          sourceEndMs: clip.sourceStartMs + length * (i + 1) ~/ rates.length,
          speed: (baseRate * rates[accelerate ? i : rates.length - 1 - i])
              .clamp(.25, 4.0),
          transitionIn: i == 0 ? clip.transitionIn : 'None',
        ),
    ];
  }
}
