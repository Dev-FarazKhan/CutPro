import 'package:cutpro/rendered_video_verifier.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Map<String, Object> video({
    int width = 720,
    String duration = '8.000',
    String rate = '30/1',
    String codec = 'h264',
  }) => {
    'codec_type': 'video',
    'codec_name': codec,
    'pix_fmt': 'yuv420p',
    'width': width,
    'height': 1280,
    'avg_frame_rate': rate,
    'duration': duration,
  };

  bool verify(Map<String, Object> video, {bool audio = true}) {
    return RenderedVideoVerifier.matches(
      {
        'format': {'duration': '8.000'},
        'streams': [
          video,
          if (audio) {'codec_type': 'audio', 'codec_name': 'aac'},
        ],
      },
      width: 720,
      height: 1280,
      fps: 30,
      timelineMs: 8000,
      clipCount: 2,
    );
  }

  test('accepts encoded video with the expected output settings', () {
    expect(verify(video()), isTrue);
    expect(verify(video(rate: '30000/1001')), isTrue);
  });

  test('rejects an unexpected resolution, codec or effective frame rate', () {
    expect(verify(video(width: 1080)), isFalse);
    expect(verify(video(codec: 'mpeg4')), isFalse);
    expect(verify(video(rate: '24/1')), isFalse);
    expect(verify(video(rate: '0/0')), isFalse);
  });

  test('rejects short video even when the container duration is correct', () {
    expect(verify(video(duration: '4.000')), isFalse);
    expect(verify(video(duration: 'Infinity')), isFalse);
  });

  test('rejects an export missing the expected audio stream', () {
    expect(verify(video(), audio: false), isFalse);
  });
}
