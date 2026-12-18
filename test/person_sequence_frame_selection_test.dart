import 'package:cutpro/editor_models.dart';
import 'package:cutpro/person_sequence.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('person sequence frame selection clamps before and after the active range', () {
    const layer = OverlayLayerItem(id: 'p', label: 'Person', startMs: 1000, endMs: 2000,
      sequenceDirectory: 'frames', sequenceFrames: 6, sequenceFps: 6);
    expect(PersonSequence.currentFrame(layer, 900), 'frames/frame_0001.png');
    expect(PersonSequence.currentFrame(layer, 1500), 'frames/frame_0004.png');
    expect(PersonSequence.currentFrame(layer, 2100), 'frames/frame_0006.png');
    expect(PersonSequence.ffmpegInput(layer), ['-framerate', '6', '-start_number', '1', '-i', 'frames/frame_%04d.png']);
  });
}
