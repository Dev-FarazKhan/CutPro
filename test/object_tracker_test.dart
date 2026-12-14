import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cutpro/editor_models.dart';
import 'package:cutpro/motion_path.dart';
import 'package:cutpro/object_tracker.dart';
import 'package:cutpro/person_sequence.dart';
import 'package:cutpro/visual_layer.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'tracks a distinctive object across movement and brightness changes',
    () {
      final random = math.Random(41);
      final source = List.generate(17 * 17, (_) => random.nextInt(180) + 30);
      Uint8List frame(int x, int y, int brightness) {
        final output = Uint8List(80 * 60)..fillRange(0, 80 * 60, 25);
        for (var row = 0; row < 17; row++) {
          for (var col = 0; col < 17; col++) {
            output[(y - 8 + row) * 80 + x - 8 + col] =
                source[row * 17 + col] + brightness;
          }
        }
        return output;
      }

      final tracker = ObjectTracker(80, 60, frame(22, 25, 0), 22, 25, 8);
      expect(tracker.update(frame(28, 27, 15), 167)!.x, closeTo(-.2875, .026));
      expect(tracker.update(frame(37, 28, 25), 333)!.x, closeTo(-.0625, .026));
      expect(tracker.update(Uint8List(80 * 60), 500), isNull);
    },
  );

  test(
    'estimates pose and reacquires the same texture after a short occlusion',
    () {
      const width = 100, height = 72;
      Uint8List fixture(int cx, int cy, double zoom, double degrees) {
        final angle = degrees * math.pi / 180;
        final cosAngle = math.cos(angle);
        final sinAngle = math.sin(angle);
        final frames = Uint8List(width * height)
          ..fillRange(0, width * height, 25);
        for (var y = 0; y < height; y++) {
          for (var x = 0; x < width; x++) {
            final dx = ((x - cx) * cosAngle + (y - cy) * sinAngle) / zoom;
            final dy = (-(x - cx) * sinAngle + (y - cy) * cosAngle) / zoom;
            if (dx * dx + dy * dy > 16 * 16) continue;
            final signal =
                126 +
                51 * math.sin(.29 * dx + .33 * dy) +
                34 * math.sin(.44 * dx - .28 * dy + .06 * dy * dy) +
                29 * math.cos(.68 * dy + .12 * dx);
            frames[y * width + x] = signal.round().clamp(0, 255);
          }
        }
        return frames;
      }

      final tracker = ObjectTracker(
        width,
        height,
        fixture(27, 31, 1, 0),
        27,
        31,
        12,
      );
      final moved = tracker.update(fixture(33, 32, 1.15, 18), 167)!;
      expect(moved.x, closeTo(-.33, .065));
      expect(moved.scale, closeTo(1.15, .12));
      expect(moved.rotationDeg, closeTo(18, 13));
      expect(tracker.update(Uint8List(width * height), 333), isNull);
      expect(tracker.update(Uint8List(width * height), 500), isNull);
      final returned = tracker.update(fixture(55, 35, 1.15, 18), 667)!;
      expect(returned.x, closeTo(.11, .065));
      expect(returned.scale, closeTo(1.15, .15));
      final loaded = MotionPoint.fromJson(returned.toJson());
      expect(loaded.rotationDeg, returned.rotationDeg);
    },
  );

  test(
    'text motion and high-rate replacement frames survive project reload',
    () {
      const text = TextLayerItem(
        id: 'text',
        text: 'A',
        startMs: 500,
        endMs: 1500,
        objectMotion: [MotionPoint(0, 0, 0), MotionPoint(800, .5, -.25)],
      );
      final moved = TextLayerItem.fromJson(text.toJson());
      expect(MotionPath(moved.objectMotion).at(400).dx, .25);
      const layer = OverlayLayerItem(
        id: 'frames',
        label: 'Cutout',
        startMs: 100,
        endMs: 1100,
        sequenceDirectory: 'test',
        sequenceFrames: 24,
        sequenceFps: 24,
      );
      final restored = OverlayLayerItem.fromJson(layer.toJson());
      expect(VisualLayer(restored).valid, isTrue);
      expect(VisualLayer(restored).requiresRender, isTrue);
      expect(
        PersonSequence.currentFrame(restored, 1090),
        endsWith('frame_0024.png'),
      );
      expect(PersonSequence.ffmpegInput(restored), contains('24'));
      expect(PersonSequence.durationMs(PersonSequence.maximumAt(6)), 60000);
      expect(
        PersonSequence.durationMs(PersonSequence.maximumAt(24), rate: 24),
        20000,
      );
    },
  );
}
