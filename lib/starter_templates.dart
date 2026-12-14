import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:video_player/video_player.dart';

import 'edited_playback_screen.dart';
import 'editor_models.dart';
import 'media_import_screen.dart';
import 'theme.dart';

class StarterTemplate {
  const StarterTemplate(
    this.name,
    this.category,
    this.ratio,
    this.title,
    this.slotMs,
    this.transition,
    this.filter,
    this.animation,
    this.icon, {
    required this.badge,
    required this.detail,
    required this.closing,
    required this.accent,
    required this.motion,
    this.serif = false,
  });

  final String name, category, ratio, title, transition, filter, animation;
  final int slotMs;
  final IconData icon;
  final String badge, detail, closing;
  final Color accent;
  final double motion;
  final bool serif;
  static const overlapMs = 400;
  String get sampleSlug => name.toLowerCase().replaceAll(' ', '-');

  static const library = [
    StarterTemplate(
      'Cinematic Travel Reel',
      'Travel',
      '9:16',
      'Somewhere new',
      3500,
      'Cross dissolve',
      'Warm',
      'Fade',
      Icons.landscape_outlined,
      badge: 'FIELD NOTES / 01', detail: 'The road between places', closing: 'UNTIL THE NEXT ROAD',
      accent: Color(0xFFFFD270), motion: .10, serif: false,
    ),
    StarterTemplate(
      'Modern YouTube Intro',
      'YouTube',
      '16:9',
      'Welcome to my channel',
      2500,
      'Slide Left',
      'Cool',
      'Slide Up',
      Icons.ondemand_video_outlined,
      badge: 'NOW PLAYING', detail: 'NEW VIDEOS WEEKLY', closing: 'LET’S GET INTO IT',
      accent: Color(0xFF72D7FF), motion: .19, serif: false,
    ),
    StarterTemplate(
      'Product Showcase',
      'Business',
      '16:9',
      'Meet the new collection',
      3500,
      'Zoom In',
      'Vivid',
      'Fade in',
      Icons.shopping_bag_outlined,
      badge: 'STUDIO COLLECTION', detail: 'THE DETAILS', closing: 'DISCOVER THE COLLECTION',
      accent: Color(0xFFE9BD92), motion: .07, serif: true,
    ),
    StarterTemplate(
      'Podcast Highlight',
      'Podcast',
      '9:16',
      'From this episode',
      4000,
      'Gray dissolve',
      'Matte',
      'Fade in',
      Icons.mic_none,
      badge: 'EPISODE / HIGHLIGHT', detail: 'One moment worth replaying', closing: 'HEAR THE FULL CONVERSATION',
      accent: Color(0xFFE09BFF), motion: .045, serif: false,
    ),
    StarterTemplate(
      'Educational Explainer',
      'Education',
      '16:9',
      'Letâ€™s break it down',
      4000,
      'Wipe Left',
      'None',
      'Slide Right',
      Icons.school_outlined,
      badge: 'LESSON / 01', detail: 'ONE IDEA AT A TIME', closing: 'TRY IT YOURSELF',
      accent: Color(0xFF91C9FF), motion: .035, serif: false,
    ),
    StarterTemplate(
      'Clean Outro',
      'YouTube',
      '16:9',
      'Thanks for watching',
      3000,
      'Soft slide',
      'B&W',
      'Fade out',
      Icons.movie_outlined,
      badge: 'THANK YOU', detail: '@YOURSTUDIO', closing: 'SEE YOU NEXT TIME',
      accent: Color(0xFFECE5D6), motion: .025, serif: true,
    ),
    StarterTemplate('Instagram Reel', 'Social', '9:16', 'Stop scrolling', 2500,
      'Pixel dissolve', 'Vivid', 'Slide Left', Icons.bolt, badge: '01 / THE HOOK', detail: 'Watch the switch',
      closing: 'SAVE FOR LATER', accent: Color(0xFFFBA4EF), motion: .17, serif: false),
    StarterTemplate('Business Promotion', 'Business', '16:9', 'Built for better work', 4000,
      'Soft slide', 'Cool', 'Slide Right', Icons.business_center_outlined, badge: 'OUR APPROACH', detail: 'Clear goals. Practical results.',
      closing: 'BOOK A CONSULTATION', accent: Color(0xFF9CD5D6), motion: .055, serif: false),
    StarterTemplate('Birthday Celebration', 'Celebration', '9:16', 'Make a wish', 3500,
      'Circle reveal', 'Warm', 'Fade', Icons.celebration_outlined, badge: 'TODAY IS YOUR DAY', detail: 'Here’s to more memories',
      closing: 'HAPPY BIRTHDAY', accent: Color(0xFFFFBDCD), motion: .12, serif: true),
    StarterTemplate('Minimal Slideshow', 'Slideshow', '1:1', 'A few quiet moments', 4000,
      'Cross dissolve', 'Matte', 'Fade in', Icons.photo_library_outlined, badge: 'A SMALL COLLECTION', detail: '02 / THE NEXT FRAME',
      closing: 'KEEP THE MEMORY', accent: Color(0xFFE0DBCD), motion: .045, serif: true),
    StarterTemplate('Dynamic Typography', 'Titles', '9:16', 'MAKE IT MOVE', 2500,
      'Horizontal squeeze', 'B&W', 'Slide Down', Icons.title, badge: 'TYPE / MOTION', detail: 'Words in motion',
      closing: 'MAKE AN IMPRESSION', accent: Color(0xFFCCAAFF), motion: .14, serif: false),
    StarterTemplate('Fashion Showcase', 'Fashion', '9:16', 'AFTER HOURS', 3500,
      'Diagonal wipe', 'Copper', 'Fade in', Icons.checkroom, badge: 'EDIT 01 / LOOKBOOK', detail: 'Texture. Shape. Light.',
      closing: 'THE EVENING EDIT', accent: Color(0xFFCFA993), motion: .08, serif: true),
  ];

  int get durationMs => 2 * slotMs - overlapMs;

  EditorProjectState create(
    List<ImportedClip> media,
    DateTime now, {
    bool sample = false,
    List<int>? sourceStarts,
  }) {
    if (media.length != 2 ||
        media.any((clip) => clip.path.isEmpty || clip.durationMs < slotMs) ||
        (sample && media.last.durationMs < 4000 + slotMs)) {
      throw FormatException(
        'Select two videos that are at least ${slotMs / 1000} seconds each.',
      );
    }
    final starts = sourceStarts ?? [0, sample ? 4000 : 0];
    if (starts.length != media.length ||
        starts.indexed.any((entry) => entry.$2 < 0 ||
            entry.$2 + slotMs > media[entry.$1].durationMs)) {
      throw const FormatException('A source range exceeds its video.');
    }
    final id = 'proj_${now.microsecondsSinceEpoch}';
    return EditorProjectState(
      id: id,
      title: name,
      videoPath: media.first.path,
      rawVideoDurationMs: media.first.durationMs,
      aspectRatioLabel: ratio,
      filterPreset: filter,
      fps: 30,
      resolution: '720p',
      createdAt: now,
      lastModified: now,
      clips: [
        for (final (index, clip) in media.indexed)
          VideoClipSegment(
            id: '${id}_clip_$index',
            label: clip.name,
            sourcePath: clip.path,
            sourceStartMs: starts[index],
            sourceEndMs: slotMs + starts[index],
            transitionIn: index == 0 ? 'None' : transition,
            transitionDurationMs: overlapMs,
            keyframes: [
              KeyframePoint(id: 'scale-start', property: 'scale', timeMs: 0,
                value: index == 0 ? 1.01 : 1 + motion),
              KeyframePoint(id: 'scale-end', property: 'scale', timeMs: slotMs,
                value: index == 0 ? 1 + motion : 1.01),
            ],
          ),
      ],
      textLayers: [
        _title(id, 'badge', badge, 160, slotMs - 200, -.38, 12, accent, 'Fade'),
        _title(id, 'title', title, 300, slotMs - 200, -.06, 32,
            Colors.white, animation),
        _title(id, 'detail', detail, slotMs + 180, durationMs - 1150, .36, 19,
            Colors.white, 'Fade in'),
        _title(id, 'closing', closing, durationMs - 1100, durationMs, .62, 14,
            accent, 'Fade'),
      ],
    );
  }
  TextLayerItem _title(String id, String role, String text, int start, int end,
      double y, double size, Color color, String animation) => TextLayerItem(
    id: '${id}_$role', text: text, startMs: start, endMs: end, y: y,
    fontFamily: serif ? 'serif' : 'sans-serif',
    fontSize: size, fontWeight: FontWeight.bold, textColor: color,
    strokeColor: CP.bg, strokeWidth: .8, animationType: animation,
    backgroundColor: const Color(0x50000000),
  );

}

class StarterTemplateLibrary extends StatefulWidget {
  const StarterTemplateLibrary({super.key, required this.onCreate});
  final Future<void> Function(EditorProjectState) onCreate;

  @override
  State<StarterTemplateLibrary> createState() => _StarterTemplateLibraryState();
}

class _StarterTemplateLibraryState extends State<StarterTemplateLibrary> {
  String _query = '';
  String _category = 'All';
  final _favorites = <String>{};
  final _recent = <String>[];
  Future<void> _saving = Future<void>.value();
  bool _ready = false;

  Future<File> _preferencesFile() async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}/cutpro_template_library.json');
  }

  @override
  void initState() {
    super.initState();
    unawaited(_restoreLibrary());
  }

  Future<void> _restoreLibrary() async {
    try {
      final file = await _preferencesFile();
      if (await file.exists()) {
        final data = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
        _favorites.addAll((data['favorites'] as List).whereType<String>());
        _recent.addAll((data['recent'] as List).whereType<String>());
      }
    } catch (_) {
      // A missing or unreadable preferences file does not affect projects.
    } finally {
      if (mounted) setState(() => _ready = true);
    }
  }

  void _saveLibrary() {
    final data = jsonEncode({'favorites': _favorites.toList(), 'recent': _recent});
    _saving = _saving.then((_) async {
      try {
        final file = await _preferencesFile();
        final staged = File('${file.path}.tmp');
        await staged.writeAsString(data, flush: true);
        await staged.rename(file.path);
      } catch (_) {
        _message('Template preferences could not be saved.');
      }
    });
  }

  void _toggleFavorite(StarterTemplate template) {
    setState(() {
      if (!_favorites.add(template.sampleSlug)) _favorites.remove(template.sampleSlug);
    });
    _saveLibrary();
  }

  bool _busy = false;

  void _message(String text) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
    }
  }

  Future<void> _use(StarterTemplate template) async {
    setState(() => _busy = true);
    try {
      final slots = await pickCutProSlots(context, count: 2, durationMs: template.slotMs);
      if (!mounted || slots == null) return;
      await widget.onCreate(template.create(
        slots.map((item) => item.clip).toList(), DateTime.now(),
        sourceStarts: slots.map((item) => item.sourceStartMs).toList(),
      ));
      if (mounted) {
        setState(() => _recent
            ..remove(template.sampleSlug)
            ..insert(0, template.sampleSlug));
        _saveLibrary();
      }
    } on FormatException catch (error) {
      _message(error.message);
    } catch (_) {
      _message('The template project could not be opened.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _preview(StarterTemplate template) async {
    setState(() => _busy = true);
    VideoPlayerController? player;
    try {
      final controller = VideoPlayerController.asset(
        'assets/templates/previews/${template.sampleSlug}.mp4',
      );
      player = controller;
      await controller.initialize();
      if (!mounted) return;
      await controller.play();
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<Duration>(
          builder: (_) => EditedPlaybackScreen(player: controller),
        ),
      );
    } catch (_) {
      _message('Could not play the template preview.');
    } finally {
      await player?.dispose();
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final categories = ['All', 'Favorites', 'Recent',
      ...StarterTemplate.library.map((template) => template.category).toSet()];
    final templates = StarterTemplate.library.where((template) {
      final slug = template.sampleSlug;
      final categoryMatches = switch (_category) {
        'All' => true,
        'Favorites' => _favorites.contains(slug),
        'Recent' => _recent.contains(slug),
        _ => template.category == _category,
      };
      return categoryMatches && '${template.name} ${template.category}'
          .toLowerCase().contains(_query.trim().toLowerCase());
    }).toList();
    if (_category == 'Recent') {
      templates.sort((a, b) => _recent.indexOf(a.sampleSlug).compareTo(_recent.indexOf(b.sampleSlug)));
    }
    return SafeArea(child: CustomScrollView(slivers: [
      SliverToBoxAdapter(child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Templates', style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 12),
          TextField(
            decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Search templates'),
            onChanged: (value) => setState(() => _query = value),
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [
            for (final category in categories)
              Padding(padding: const EdgeInsets.only(right: 8), child: ChoiceChip(
                label: Text(category), selected: category == _category,
                onSelected: !_ready ? null : (_) => setState(() => _category = category),
              )),
          ])),
          if (_busy) const LinearProgressIndicator(),
        ]),
      )),
      if (templates.isEmpty)
        const SliverFillRemaining(hasScrollBody: false, child: Center(child: Text('No templates in this view.')))
      else
        SliverPadding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 16), sliver: SliverGrid.builder(
          itemCount: templates.length,
          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 210, mainAxisSpacing: 14, crossAxisSpacing: 12, mainAxisExtent: 290,
          ),
          itemBuilder: (context, index) {
            final template = templates[index];
            final favorite = _favorites.contains(template.sampleSlug);
            return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Expanded(child: ClipRRect(borderRadius: BorderRadius.circular(10), child: Stack(fit: StackFit.expand, children: [
                ColoredBox(
                  color: Colors.black,
                  child: Image.asset(
                    'assets/templates/posters/${template.sampleSlug}.jpg',
                    fit: BoxFit.contain,
                    errorBuilder: (_, _, _) => const Center(
                      child: Icon(Icons.movie_outlined, color: Colors.white70),
                    ),
                  ),
                ),
                Material(color: Colors.transparent, child: InkWell(
                  onTap: _busy ? null : () => _preview(template),
                  child: const Center(child: DecoratedBox(
                    decoration: BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
                    child: Padding(padding: EdgeInsets.all(9), child: Icon(Icons.play_arrow, color: Colors.white)),
                  )),
                )),
                Positioned(left: 8, bottom: 8, child: DecoratedBox(
                  decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(4)),
                  child: Padding(padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                    child: Text('${(template.durationMs / 1000).toStringAsFixed(1)} s',
                      style: const TextStyle(color: Colors.white, fontSize: 12))),
                )),
                Positioned(top: 2, right: 2, child: IconButton(
                  tooltip: favorite ? 'Remove favorite' : 'Save favorite',
                  icon: Icon(favorite ? Icons.favorite : Icons.favorite_border, color: Colors.white,
                    shadows: const [Shadow(blurRadius: 5, color: Colors.black)]),
                  onPressed: _ready ? () => _toggleFavorite(template) : null,
                )),
              ]))),
              const SizedBox(height: 6),
              Text(template.name, maxLines: 2, overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleSmall),
              const Text('2 videos', style: TextStyle(fontSize: 12)),
              TextButton(onPressed: _busy ? null : () => _use(template), child: const Text('Use template')),
            ]);
          },
        )),
    ]));
  }
}
