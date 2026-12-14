import 'package:flutter/material.dart';

import 'editor_library.dart';
import 'editor_models.dart';
import 'text_overlay_renderer.dart';
import 'theme.dart';

enum CaptionTemplate {
  clean('Clean White'),
  outline('Bold White Outline', weight: FontWeight.w900, stroke: 2.5),
  yellow('Yellow Highlight', ink: Color(0xFFFFDA65), stroke: 1.6, highlight: Color(0x665AA530)),
  cyan('Cyan Word Highlight', stroke: 1.4, highlight: Color(0xAA006E7A)),
  podcast('Podcast Bold', size: 28, weight: FontWeight.w900, background: Color(0xE6141414)),
  minimal('Minimal Subtitle', size: 18, weight: FontWeight.w500, stroke: 0, background: Color(0xAD000000)),
  karaoke('Karaoke Highlight', weight: FontWeight.w800, highlight: Color(0xAA8D5600), stroke: 1.8),
  cinematic('Cinematic Subtitle', family: 'serif', size: 20, ink: Color(0xFFF3E6CC), spacing: 1, background: Color(0xA0000000)),
  pop('Word Pop', animation: 'Soft pulse', size: 26, weight: FontWeight.w900, stroke: 2),
  soft('Soft Background', weight: FontWeight.w600, background: Color(0xEC303030), stroke: 0),
  social('Social Media Bold', size: 30, weight: FontWeight.w900, stroke: 2, animation: 'Slide Up'),
  urdu('Urdu Elegant', size: 26, sizeUrdu: true, weight: FontWeight.w600, background: Color(0xB0000000), ink: Color(0xFFF3E6CC));

  const CaptionTemplate(this.label, {
    this.family = 'sans-serif', this.size = 22, this.weight = FontWeight.w700,
    this.ink = Colors.white, this.stroke = 1, this.background = Colors.transparent,
    this.highlight = const Color(0x6600C9DE), this.spacing = 0,
    this.animation = 'None', this.sizeUrdu = false,
  });

  final String label, family, animation;
  final double size, stroke, spacing;
  final bool sizeUrdu;
  final FontWeight weight;
  final Color ink, background, highlight;

  TextLayerItem apply(TextLayerItem item) => item.copyWith(
    fontFamily: family, customFontPath: '', fontSize: size, fontWeight: weight,
    textColor: ink, strokeColor: CP.bg, strokeWidth: stroke,
    backgroundColor: background, highlightColor: highlight, letterSpacing: spacing,
    paragraphAlign: 'Center', animationType: animation,
  );

  static Future<CaptionTemplate?> pick(BuildContext context, {CaptionTemplate? current}) async {
    final label = await openEditorLibrary(
      context, title: 'Caption templates', icon: Icons.subtitles_outlined,
      options: values.map((style) => style.label).toList(), selected: current?.label ?? '',
      preview: (label) {
        final template = values.firstWhere((style) => style.label == label);
        final sample = template.apply(TextLayerItem(
          id: 'sample', text: template.sizeUrdu ? 'خوبصورت لمحے' : 'Caption preview',
          startMs: 0, endMs: 1000, isCaption: true,
          highlightedWord: const ['cyan', 'karaoke', 'yellow'].contains(template.name) ? 0 : -1,
        )).copyWith(scale: 2.4);
        return _preview(sample);
      },
    );
    if (label == null) return null;
    return values.firstWhere((style) => style.label == label);
  }
}

Widget _preview(TextLayerItem sample) => SizedBox(
    height: 42, width: double.infinity,
    child: ColoredBox(color: CP.bg, child: Center(
      child: LayoutBuilder(builder: (_, constraints) {
        final canvas = Size(constraints.maxWidth, constraints.maxWidth);
        final layout = TextOverlayLayout(sample, canvas);
        final size = layout.bounds.size;
        layout.dispose();
        return FittedBox(fit: BoxFit.scaleDown, child: CustomPaint(
          size: size, painter: TextOverlayPainter(sample, canvas, false),
        ));
      }),
    )),
  );
