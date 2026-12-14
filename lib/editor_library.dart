import 'package:flutter/material.dart';

import 'theme.dart';

Future<String?> openEditorLibrary(
  BuildContext context, {
  required String title,
  required List<String> options,
  required String selected,
  IconData icon = Icons.auto_awesome_outlined,
  bool fonts = false,
  Widget Function(String)? preview,
}) => showModalBottomSheet<String>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  useSafeArea: true,
  builder: (context) => _EditorLibrary(
    title: title,
    options: options,
    selected: selected,
    icon: icon,
    fonts: fonts,
    preview: preview,
  ),
);

class _EditorLibrary extends StatefulWidget {
  const _EditorLibrary({
    required this.title,
    required this.options,
    required this.selected,
    required this.icon,
    required this.fonts,
    required this.preview,
  });
  final String title, selected;
  final List<String> options;
  final IconData icon;
  final bool fonts;
  final Widget Function(String)? preview;

  @override
  State<_EditorLibrary> createState() => _EditorLibraryState();
}

class _EditorLibraryState extends State<_EditorLibrary> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final options = widget.options
        .where((value) => value.toLowerCase().contains(_query))
        .toList();
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * .65,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Text(
              widget.title,
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              onChanged: (value) =>
                  setState(() => _query = value.trim().toLowerCase()),
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Search',
              ),
            ),
          ),
          if (options.isEmpty)
            const Expanded(child: Center(child: Text('No matches')))
          else
            Expanded(
              child: GridView.builder(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 16),
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 200,
                  mainAxisExtent: 96,
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 8,
                ),
                itemCount: options.length,
                itemBuilder: (context, index) {
                  final name = options[index];
                  final active = name == widget.selected;
                  return Material(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(CP.radiusM),
                      side: BorderSide(color: active ? CP.primary : CP.border),
                    ),
                    color: CP.panel,
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => Navigator.pop(context, name),
                      child: Padding(
                        padding: const EdgeInsets.all(6),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (widget.preview case final showPreview?)
                              ClipRRect(borderRadius: BorderRadius.circular(5), child: showPreview(name))
                            else if (widget.fonts)
                              Text(
                                'Aa',
                                style: TextStyle(
                                  fontFamily: name,
                                  fontSize: 23,
                                  color: CP.primary,
                                ),
                              )
                            else
                              Icon(
                                active
                                    ? Icons.check_circle_outline
                                    : widget.icon,
                                size: 24,
                                color: CP.secondary,
                              ),
                            const SizedBox(height: 6),
                            Text(
                              name,
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}
