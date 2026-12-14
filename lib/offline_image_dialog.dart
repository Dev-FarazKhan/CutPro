import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

const offlineImageChannel = MethodChannel('cutpro/offline_image');
typedef OfflineImageOutcome = ({String? path, String? message});

class OfflineImageDialog extends StatefulWidget {
  const OfflineImageDialog({
    super.key,
    required this.image,
    required this.frame,
    required this.persistImage,
  });

  final String image;
  final bool frame;
  final Future<String> Function(String) persistImage;

  @override
  State<OfflineImageDialog> createState() => _OfflineImageDialogState();
}

class _OfflineImageDialogState extends State<OfflineImageDialog> {
  bool _stopping = false;
  bool _persisting = false;
  double? _fraction;
  String _stage = 'Preparing image';

  @override
  void initState() {
    super.initState();
    offlineImageChannel.setMethodCallHandler(_progress);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_run());
    });
  }

  Future<void> _progress(MethodCall call) async {
    final payload = call.arguments;
    if (!mounted || _stopping || call.method != 'progress' || payload is! Map) {
      return;
    }
    if (payload['stage'] case final String stage) {
      setState(() {
        _stage = stage;
        _fraction = (payload['fraction'] as num?)?.clamp(0, 1).toDouble();
      });
    }
  }

  Future<void> _cancel() async {
    if (_stopping || _persisting) return;
    setState(() {
      _stopping = true;
      _stage = 'Stopping image processing…';
      _fraction = null;
    });
    try {
      await offlineImageChannel.invokeMethod<void>('cancel');
    } on PlatformException {
      // The result will still be discarded when the running operation returns.
    }
  }

  Future<void> _run() async {
    Directory? scratch;
    File? input;
    File? output;
    var outcome = (path: null as String?, message: null as String?);
    try {
      final temporary = await getTemporaryDirectory();
      scratch = await temporary.createTemp('cutpro_person_');
      input = File('${scratch.path}/input');
      output = File('${scratch.path}/output.png');
      await File(widget.image).copy(input.path);
      if (_stopping || !mounted) return;
      await offlineImageChannel.invokeMethod<void>('process', {
        'input': input.path,
        'output': output.path,
        'frame': widget.frame,
      });
      if (!_stopping && mounted) {
        if (!await output.exists()) {
          throw const FormatException('The model did not return an image.');
        }
        if (!_stopping && mounted) {
          setState(() {
            _persisting = true;
            _stage = 'Adding image layer';
            _fraction = null;
          });
          outcome = (
            path: await widget.persistImage(output.path),
            message: null,
          );
        }
      }
    } on PlatformException catch (error) {
      if (!_stopping && error.code != 'CANCELLED') {
        outcome = (path: null, message: error.message);
      }
    } catch (_) {
      if (!_stopping) {
        outcome = (path: null, message: 'Could not process this image.');
      }
    } finally {
      for (final file in [input, output]) {
        if (file == null) continue;
        try {
          await file.delete();
        } on FileSystemException {
          /* may not have been created */
        }
      }
      if (scratch != null) {
        try {
          await scratch.delete();
        } on FileSystemException {
          /* app cache can reclaim it */
        }
      }
      if (mounted) Navigator.pop(context, outcome);
    }
  }

  @override
  void dispose() {
    offlineImageChannel.setMethodCallHandler(null);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    child: AlertDialog(
      title: Text(_stage),
      content: LinearProgressIndicator(value: _fraction),
      actions: [
        TextButton(
          onPressed: _stopping || _persisting ? null : _cancel,
          child: const Text('Cancel'),
        ),
      ],
    ),
  );
}
