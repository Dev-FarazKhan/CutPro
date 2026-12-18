import 'package:cutpro/rendered_video_verifier.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final video = <String, Object>{
    'codec_type': 'video', 'codec_name': 'h264', 'pix_fmt': 'yuv420p',
    'width': 720, 'height': 1280, 'avg_frame_rate': '0/0',
    'r_frame_rate': '30/1', 'duration': '8',
  };
  const audio = {'codec_type': 'audio', 'codec_name': 'aac'};
  bool verify(List<Object> streams, {int clips = 1}) =>
      RenderedVideoVerifier.matches(
        {'format': {'duration': '8'}, 'streams': streams},
        width: 720, height: 1280, fps: 30, timelineMs: 8000, clipCount: clips,
      );
  test('attached cover art is excluded from video stream count', () {
    final cover = {...video, 'disposition': {'attached_pic': 1}};
    expect(verify([cover, video, audio]), isTrue);
    expect(verify([video, video, audio]), isFalse);
  });
  test('invalid clip count is rejected even for otherwise valid media', () {
    expect(verify([video, audio], clips: 0), isFalse);
  });
}
