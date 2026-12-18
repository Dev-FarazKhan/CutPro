import 'dart:async';
import 'dart:typed_data';

import 'package:cutpro/editor_models.dart';
import 'package:cutpro/timeline_media.dart';
import 'package:flutter_test/flutter_test.dart';

AudioTrackItem track({double speed = 1, int duration = 1000}) => AudioTrackItem(
  id: 'track',
  title: 'Clip',
  filePath: 'fixture.wav',
  startMs: 0,
  durationMs: duration,
  speed: speed,
);

void main() {
  test('invalid waveform input does not round NaN or invalid durations', () async {
    final media = TimelineMedia(generate: (_, _) async {
      fail('invalid audio must not reach the preview generator');
    });
    addTearDown(media.dispose);
    expect(await media.waveform(track(speed: double.nan), 500), isNull);
    expect(await media.waveform(track(duration: -1), 500), isNull);
  });

  test('failed previews are retried and cannot poison the queue', () async {
    var calls = 0;
    final media = TimelineMedia(generate: (_, _) async {
      if (++calls == 1) throw StateError('temporary read failure');
      return Uint8List.fromList([1, 2]);
    });
    addTearDown(media.dispose);
    expect(await media.waveform(track(), 500), isNull);
    expect(await media.waveform(track(), 500), [1, 2]);
    expect(await media.waveform(track(), 500), [1, 2]);
    expect(calls, 2);
  });

  test('concurrent duplicate previews share one request', () async {
    final ready = Completer<Uint8List?>();
    var calls = 0;
    final media = TimelineMedia(generate: (_, _) {
      calls++;
      return ready.future;
    });
    addTearDown(media.dispose);
    final first = media.waveform(track(), 500);
    final second = media.waveform(track(), 500);
    expect(identical(first, second), isTrue);
    ready.complete(Uint8List.fromList([1]));
    expect(await first, [1]);
    expect(await second, [1]);
    expect(calls, 1);
  });

  test('preview backlog is bounded and disposal discards queued work', () async {
    final ready = Completer<Uint8List?>();
    var calls = 0;
    final media = TimelineMedia(generate: (_, _) {
      calls++;
      return ready.future;
    });
    addTearDown(media.dispose);
    final pending = [
      for (var i = 1; i <= 8; i++) media.waveform(track(), i * 100),
    ];
    expect(await media.waveform(track(), 900), isNull);
    media.dispose();
    ready.complete(Uint8List.fromList([1]));
    expect(await Future.wait(pending), everyElement(isNull));
    expect(calls, lessThanOrEqualTo(1));
    expect(await media.waveform(track(), 500), isNull);
  });
}
