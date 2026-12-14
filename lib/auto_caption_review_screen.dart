import 'package:flutter/material.dart';

import 'editor_models.dart';
import 'caption_template.dart';
import 'offline_caption_data.dart';
import 'text_overlay_renderer.dart';
import 'theme.dart';

enum AutomaticCaptionStyle {
  clean('Clean'),
  highContrast('High contrast'),
  aqua('Aqua');

  const AutomaticCaptionStyle(this.label);
  final String label;

  TextLayerItem apply(TextLayerItem item) => switch (this) {
    clean => item.copyWith(
      textColor: Colors.white, strokeColor: CP.bg, strokeWidth: 1.2,
    ),
    highContrast => item.copyWith(
      textColor: Colors.white, fontWeight: FontWeight.w700,
      backgroundColor: const Color(0xDD0A0B0E), strokeWidth: 0,
    ),
    aqua => item.copyWith(
      textColor: CP.primary, fontWeight: FontWeight.w700,
      backgroundColor: CP.panel, strokeWidth: 0,
    ),
  };
}

typedef AutoCaptionReviewResult = ({
  List<TextLayerItem> layers,
  Set<String> replacedIds,
});

class AutoCaptionReviewScreen extends StatefulWidget {
  const AutoCaptionReviewScreen({
    super.key,
    required this.data,
    this.initialTemplate,
    required this.layers,
    this.existingLayers = const [],
    this.timelineDurationMs,
  });

  final OfflineCaptionData data;
  final CaptionTemplate? initialTemplate;
  final List<TextLayerItem> layers;
  final List<TextLayerItem> existingLayers;
  final int? timelineDurationMs;

  @override
  State<AutoCaptionReviewScreen> createState() => _AutoCaptionReviewScreenState();
}

class _AutoCaptionReviewScreenState extends State<AutoCaptionReviewScreen> {
  final _words = <String, String>{};
  final _timings = <String, ({int startMs, int endMs})>{};

  ({int startMs, int endMs}) _timingFor(TextLayerItem item) =>
      _timings[item.id] ?? (startMs: item.startMs, endMs: item.endMs);

  Future<void> _editTiming(TextLayerItem item) async {
    final form = GlobalKey<FormState>();
    final initial = _timingFor(item);
    var start = (initial.startMs / 1000).toStringAsFixed(3);
    var end = (initial.endMs / 1000).toStringAsFixed(3);
    final limit = widget.timelineDurationMs ??
        widget.layers.fold<int>(0, (end, cue) => cue.endMs > end ? cue.endMs : end);
    int? milliseconds(String value) {
      final seconds = double.tryParse(value.trim().replaceAll(',', '.'));
      if (seconds == null || !seconds.isFinite || seconds < 0 ||
          seconds > limit / 1000) {
        return null;
      }
      return (seconds * 1000).round();
    }

    final revised = await showDialog<({int startMs, int endMs})>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Caption timing'),
        content: Form(
          key: form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                initialValue: start,
                decoration: const InputDecoration(labelText: 'Start (seconds)'),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                onChanged: (value) => start = value,
                validator: (value) => milliseconds(value ?? '') == null
                    ? 'Enter a time inside the timeline.' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                initialValue: end,
                decoration: const InputDecoration(labelText: 'End (seconds)'),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                onChanged: (value) => end = value,
                validator: (value) {
                  final from = milliseconds(start);
                  final to = milliseconds(value ?? '');
                  if (to == null) return 'Enter a time inside the timeline.';
                  if (from != null && to <= from) return 'End must be after start.';
                  return null;
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              if (form.currentState?.validate() != true) return;
              Navigator.pop(context, (startMs: milliseconds(start)!, endMs: milliseconds(end)!));
            },
            child: const Text('Apply timing'),
          ),
        ],
      ),
    );
    if (mounted && revised != null) {
      setState(() => _timings[item.id] = revised);
    }
  }
  AutomaticCaptionStyle _style = AutomaticCaptionStyle.clean;
  late CaptionTemplate? _template = widget.initialTemplate;
  late int _emptyCount = widget.layers.where((item) => item.text.trim().isEmpty).length;

  TextLayerItem _styled(TextLayerItem item) => _template?.apply(item) ?? _style.apply(item);

  void _edit(TextLayerItem item, String text) {
    final wasBlank = (_words[item.id] ?? item.text).trim().isEmpty;
    final isBlank = text.trim().isEmpty;
    _words[item.id] = text;
    if (isBlank != wasBlank || widget.layers.first.id == item.id) {
      setState(() {
        if (isBlank != wasBlank) _emptyCount += isBlank ? 1 : -1;
      });
    }
  }

  Future<void> _apply() async {
    final revised = [
      for (final item in widget.layers)
        if ((_words[item.id] ?? item.text).trim().isNotEmpty)
          _styled(item.copyWith(
            text: (_words[item.id] ?? item.text).trim(),
            startMs: _timingFor(item).startMs,
            endMs: _timingFor(item).endMs,
            highlightedWord: _timingFor(item).startMs != item.startMs ||
                _timingFor(item).endMs != item.endMs ||
                (_words[item.id] ?? item.text).trim() != item.text
                ? -1 : item.highlightedWord,
          )),
    ];
    final overlaps = _overlappingAutomaticCaptions(revised);
    if (overlaps.isNotEmpty) {
      final replace = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Overlapping automatic captions'),
          content: const Text(
            'This result covers part of an earlier automatic caption run. '
            'Replace the overlapping automatic captions or keep both sets. '
            'Manual and imported captions are kept.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Back to review'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Keep both'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Replace overlaps'),
            ),
          ],
        ),
      );
      if (replace == null || !mounted) return;
      Navigator.of(context).pop((
        layers: revised,
        replacedIds: replace ? overlaps : <String>{},
      ));
      return;
    }
    Navigator.of(context).pop((layers: revised, replacedIds: <String>{}));
  }

  Set<String> _overlappingAutomaticCaptions(List<TextLayerItem> revised) {
    final byStart = [...revised]..sort((a, b) => a.startMs.compareTo(b.startMs));
    final byEnd = widget.existingLayers
        .where((item) => item.isCaption && item.generatedCaptionBatch != null)
        .toList()
      ..sort((a, b) => a.endMs.compareTo(b.endMs));
    final overlaps = <String>{};
    var next = 0;
    var furthestEnd = 0;
    // Scan each new cue only once as the existing cue end times advance.
    for (final item in byEnd) {
      while (next < byStart.length && byStart[next].startMs < item.endMs) {
        final cue = byStart[next++];
        if (cue.endMs > furthestEnd) furthestEnd = cue.endMs;
      }
      if (furthestEnd > item.startMs) overlaps.add(item.id);
    }
    return overlaps;
  }

  String _time(int ms) {
    final seconds = (ms ~/ 1000 % 60).toString().padLeft(2, '0');
    return '${ms ~/ 60000}:$seconds.${(ms % 1000).toString().padLeft(3, '0')}';
  }

  Widget _styleSample() {
    final first = widget.layers.first;
    final caption = _styled(first.copyWith(text: _words[first.id] ?? first.text));
    return Container(
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: CP.bg,
        border: Border.all(color: CP.border),
        borderRadius: BorderRadius.circular(CP.radiusS),
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: caption.backgroundColor,
          borderRadius: BorderRadius.circular(5),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: Text(
            caption.text.trim().isEmpty ? first.text : caption.text,
            textDirection: TextOverlayLayout.directionFor(caption),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: caption.textColor, fontWeight: caption.fontWeight),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Review captions')),
    body: SafeArea(
      top: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
            child: Text(
              widget.data.phraseFallbacks == 0
                  ? '${widget.layers.length} timed captions'
                  : '${widget.layers.length} captions · ${widget.data.phraseFallbacks} with phrase timing',
              style: Theme.of(context).textTheme.titleSmall,
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Text('Edit the text or tap its clock to adjust timing. Clear a line to omit it.'),
          ),
          if (widget.data.estimatedWordTimings > 0)
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 5, 16, 0),
              child: Text('Some captions share a timing or use estimated word boundaries.'),
            ),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: widget.layers.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final item = widget.layers[index];
                final timing = _timingFor(item);
                return TextFormField(
                  key: ValueKey(item.id),
                  initialValue: _words[item.id] ?? item.text,
                  maxLength: 4000,
                  minLines: 1,
                  maxLines: 3,
                  textDirection: TextOverlayLayout.directionFor(item),
                  decoration: InputDecoration(
                    labelText: '${_time(timing.startMs)} – ${_time(timing.endMs)}',
                    suffixIcon: IconButton(
                      key: ValueKey('caption-timing-${item.id}'),
                      tooltip: 'Edit caption timing',
                      icon: const Icon(Icons.schedule_outlined),
                      onPressed: () => _editTiming(item),
                    ),
                    counterText: '',
                  ),
                  onChanged: (value) => _edit(item, value),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Style', style: Theme.of(context).textTheme.titleSmall),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final style in AutomaticCaptionStyle.values)
                      ChoiceChip(
                        label: Text(style.label),
                        selected: _template == null && _style == style,
                        onSelected: (_) => setState(() {
                          _style = style;
                          _template = null;
                        }),
                      ),
                    ActionChip(
                      avatar: const Icon(Icons.subtitles_outlined, size: 16),
                      label: Text(_template?.label ?? 'More templates'),
                      onPressed: () async {
                        final template = await CaptionTemplate.pick(context, current: _template);
                        if (mounted && template != null) setState(() => _template = template);
                      },
                    ),
                  ],
                ),
                if (widget.layers.isNotEmpty && MediaQuery.viewInsetsOf(context).bottom == 0 &&
                    MediaQuery.sizeOf(context).height >= 600) ...[
                  const SizedBox(height: 6),
                  _styleSample(),
                ],
                const SizedBox(height: 6),
                BrandButton(
                  onPressed: _emptyCount < widget.layers.length ? _apply : null,
                  child: Text('Apply captions (${widget.layers.length - _emptyCount})'),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
