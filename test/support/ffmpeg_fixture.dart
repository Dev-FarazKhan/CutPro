import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

const _defaultByteLimit = 24 * 1024 * 1024;

/// Every fixture has an output-media limit, a byte budget and an independent
/// wall-clock deadline. A Dart test timeout by itself cannot stop FFmpeg.
Future<ProcessResult> runFfmpegFixture(
  String executable,
  List<String> arguments, {
  String? workingDirectory,
  Encoding? stdoutEncoding = systemEncoding,
  Duration timeout = const Duration(seconds: 12),
  Duration mediaLimit = const Duration(seconds: 20),
  int byteLimit = _defaultByteLimit,
}) async {
  final output = arguments.last;
  final options = arguments.sublist(0, arguments.length - 1);
  final lastInput = options.lastIndexOf('-i');
  var seconds = mediaLimit.inMicroseconds / Duration.microsecondsPerSecond;
  for (var i = options.length - 2; i > lastInput + 1; i--) {
    if (options[i] == '-t') {
      final requested = double.tryParse(options[i + 1]);
      if (requested == null || !requested.isFinite || requested <= 0) {
        throw ArgumentError(
          'Fixture output duration must be numeric and positive',
        );
      }
      if (requested < seconds) seconds = requested;
      options.removeRange(i, i + 2);
    }
  }
  if (seconds <= 0 ||
      seconds > 90 ||
      byteLimit <= 0 ||
      byteLimit > _defaultByteLimit) {
    throw ArgumentError(
      'Fixture limits must remain within the test resource budget',
    );
  }
  final destination = output == '-' || output.startsWith('pipe:')
      ? null
      : File(
          File(output).isAbsolute
              ? output
              : '${workingDirectory ?? Directory.current.path}/$output',
        );
  final ownsOutput = destination != null && !await destination.exists();
  try {
    final response = await _run(
      executable,
      ['-nostdin', ...options, '-t', '$seconds', '-fs', '$byteLimit', output],
      workingDirectory: workingDirectory,
      stdoutEncoding: stdoutEncoding,
      timeout: timeout,
      byteLimit: byteLimit,
    );
    if (destination != null &&
        await destination.exists() &&
        await destination.length() >= byteLimit) {
      throw StateError('FFmpeg fixture exceeded its output byte budget');
    }
    return response;
  } catch (_) {
    if (ownsOutput && await destination.exists()) await destination.delete();
    rethrow;
  }
}

Future<ProcessResult> runFfprobeFixture(
  String executable,
  List<String> arguments,
) => _run(
  executable,
  arguments,
  workingDirectory: null,
  stdoutEncoding: systemEncoding,
  timeout: const Duration(seconds: 8),
  byteLimit: 1024 * 1024,
);

Future<ProcessResult> _run(
  String executable,
  List<String> arguments, {
  required String? workingDirectory,
  required Encoding? stdoutEncoding,
  required Duration timeout,
  required int byteLimit,
}) async {
  final process = await Process.start(
    executable,
    arguments,
    workingDirectory: workingDirectory,
  );
  unawaited(process.stdin.close());
  Object? failure;
  void abort(Object error) {
    failure ??= error;
    process.kill(ProcessSignal.sigkill);
  }

  Future<Uint8List> collect(Stream<List<int>> stream, int limit) async {
    final bytes = BytesBuilder(copy: false);
    await for (final chunk in stream) {
      if (failure != null) continue;
      if (bytes.length + chunk.length > limit) {
        abort(
          StateError('FFmpeg fixture exceeded its captured-output byte budget'),
        );
      } else {
        bytes.add(chunk);
      }
    }
    return bytes.takeBytes();
  }

  final stdout = collect(process.stdout, byteLimit);
  final stderr = collect(process.stderr, 1024 * 1024);
  final timer = Timer(
    timeout,
    () => abort(TimeoutException('Media fixture was stopped', timeout)),
  );
  try {
    final status = await process.exitCode;
    final out = await stdout;
    final error = await stderr;
    if (failure case final problem?) throw problem;
    return ProcessResult(
      process.pid,
      status,
      stdoutEncoding?.decode(out) ?? out,
      systemEncoding.decode(error),
    );
  } finally {
    timer.cancel();
  }
}
