import 'dart:io';
import 'dart:math' as math;

import 'audio_mix.dart';

typedef ReverseEncode = Future<void> Function(
  List<String> args,
  String stage,
  double start,
  double end,
  int durationMs,
);

/// Reverses bounded slices, then joins them in reverse order. FFmpeg's reverse
/// filters buffer one slice at a time instead of the whole source clip.
typedef ReverseInput = ({List<String> arguments, Directory directory});

class LongReverse {
  static const directLimitMs = 5000;
  static const maximumSourceMs = 120000;
  static const maxScratchBytes = 320 * 1024 * 1024;

  static bool needsStaging(int ms, int width, int height, int fps) =>
      ms > directLimitMs ||
      (ms * fps / 1000).ceil() * width * height * 1.5 > 64 * 1024 * 1024;
  static const maximumVideoEdge = 1440;

  static List<({int start, int end})> slices(int from, int to, int fps) {
    if (from < 0 || to <= from || fps <= 0) {
      throw ArgumentError('Invalid reverse slice range or frame rate');
    }
    final quantum = fps % 4 == 0 ? 250 : (fps.isEven ? 500 : 1000);
    final result = <({int start, int end})>[];
    for (var end = to; end > from;) {
      final candidate = math.max(from, end - quantum);
      final start = (candidate - from) * fps < 1000 ? from : candidate;
      result.add((start: start, end: end));
      end = start;
    }
    return result;
  }

  static Future<ReverseInput> prepare({
    required Directory work,
    required String source,
    required int from,
    required int to,
    required int fps,
    required bool video,
    required bool audio,
    required ReverseEncode encode,
    double progressStart = 0,
    double progressEnd = 1,
    String Function(int sourceMs)? reframe,
  }) async {
    final total = to - from;
    if ((!video && !audio) ||
        from < 0 ||
        total <= 0 ||
        total > maximumSourceMs ||
        fps <= 0) {
      throw const FormatException('Invalid reverse range.');
    }
    final folder = await work.createTemp('reverse_');
    final ranges = slices(from, to, video ? fps : 25);
    final extension = video ? 'mkv' : 'wav';
    final manifest = <String>[];
    var stagedBytes = 0;
    final interval = progressEnd - progressStart;
    String seconds(int ms) => AudioMixTrack.seconds(ms);
    for (final (index, range) in ranges.indexed) {
      final length = range.end - range.start;
      final name = 'slice_$index.$extension';
      await encode(
        [
          '-y',
          '-ss',
          seconds(range.start),
          '-t',
          seconds(length),
          '-threads',
          '2',
          '-i',
          source,
          if (video) ...[
            '-map',
            '0:v:0',
            '-filter_threads',
            '1',
            '-vf',
            [
              'setpts=PTS-STARTPTS',
              if (reframe != null) reframe(range.start),
              'scale=w=min(iw\\,$maximumVideoEdge):h=min(ih\\,$maximumVideoEdge):'
                  'force_original_aspect_ratio=decrease:force_divisible_by=2',
              'fps=$fps',
              'format=yuv420p',
              'reverse',
              'setpts=PTS-STARTPTS',
              'tpad=stop_mode=clone:stop_duration=${1 / fps}',
            ].join(','),
            '-c:v',
            'libx264',
            '-preset',
            'veryfast',
            '-crf',
            '16',
            '-maxrate',
            '18M',
            '-bufsize',
            '9M',
            '-threads',
            '2',
          ] else
            '-vn',
          if (audio) ...[
            '-map',
            '0:a:0',
            '-af',
            'aresample=48000,apad,atrim=duration=${seconds(length)},areverse,asetpts=N/SR/TB',
            '-ac',
            '2',
            '-ar',
            '48000',
            '-c:a',
            'pcm_s16le',
          ] else
            '-an',
          '-t',
          seconds(length),
          '${folder.path}/$name',
        ],
        'Reversing section ${index + 1} of ${ranges.length}',
        progressStart + interval * index / ranges.length,
        progressStart + interval * (index + 1) / ranges.length,
        length,
      );
      manifest.add("file '$name'\nduration ${seconds(length)}");
      final slice = File('${folder.path}/$name');
      stagedBytes += await slice.length();
      if (stagedBytes > maxScratchBytes) {
        throw const FormatException(
          'Reverse exceeded its temporary storage budget. Use a shorter clip.',
        );
      }
    }
    final list = File('${folder.path}/reverse.txt');
    await list.writeAsString(manifest.join('\n'));
    // The renderer reads the concat demuxer directly. No second copy of
    // the assembled reversed clip is written to disk.
    return (
      arguments: ['-f', 'concat', '-safe', '1', '-i', list.path],
      directory: folder,
    );
  }
}
