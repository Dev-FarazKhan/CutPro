import 'dart:async';

import 'package:flutter/material.dart';

import 'gallery_export_service.dart';
import 'render_job.dart';

class RenderProgressDialog extends StatefulWidget {
  const RenderProgressDialog({super.key, required this.run});

  final Future<GalleryExportResult> Function(RenderJob) run;

  @override
  State<RenderProgressDialog> createState() => _RenderProgressDialogState();
}

class _RenderProgressDialogState extends State<RenderProgressDialog> {
  final _job = RenderJob();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_start());
    });
  }

  Future<void> _start() async {
    final result = await widget.run(_job);
    if (mounted) Navigator.pop(context, result);
  }

  @override
  void dispose() {
    _job.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    child: ValueListenableBuilder<RenderProgress>(
      valueListenable: _job,
      builder: (context, value, _) => AlertDialog(
        title: Text(value.stage),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LinearProgressIndicator(value: value.fraction),
            const SizedBox(height: 12),
            Text('${(value.fraction * 100).round()}% estimated'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: value.cancellable ? _job.cancel : null,
            child: const Text('Cancel'),
          ),
        ],
      ),
    ),
  );
}
