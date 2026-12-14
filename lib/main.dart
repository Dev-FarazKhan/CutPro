import 'dart:io';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'auth_screen.dart';
import 'registration_service.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'editor_models.dart';
import 'project_store.dart'; // CHANGE: safe save/load of projects
import 'theme.dart'; // CHANGE: central CutPro theme / design tokens
import 'timeline_editor_screen.dart';
import 'media_import_screen.dart';
import 'timeline_media.dart';
import 'video_timeline.dart';
import 'starter_templates.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp();
  } catch (_) {
    runApp(const MaterialApp(home: Scaffold(body: Center(child: Text('Firebase initialization failed. Check your original Android Firebase configuration.')))));
    return;
  }
  runApp(const CutProApp());
}

class CutProApp extends StatelessWidget {
  const CutProApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CutPro',
      debugShowCheckedModeBanner: false,
      // CHANGE: use the central theme (see theme.dart) instead of the
      // old purple-based ThemeData.
      theme: CP.theme,
      home: const CutProRootGate(),
    );
  }
}

class CutProRootGate extends StatefulWidget {
  const CutProRootGate({super.key});

  @override
  State<CutProRootGate> createState() => _CutProRootGateState();
}

class _CutProRootGateState extends State<CutProRootGate> {
  CutProUser? _currentUser;

  CutProUser _fromFirebaseUser(User u) {
    final email = u.email?.trim() ?? '';
    final fallback =
    email.contains('@') ? email.split('@').first : 'CutPro Creator';
    final name = (u.displayName != null && u.displayName!.trim().isNotEmpty)
        ? u.displayName!.trim()
        : fallback;
    return CutProUser(
      id: u.uid,
      fullName: name,
      email: email,
      authProvider: u.providerData.any((p) => p.providerId == 'google.com')
          ? 'Google'
          : 'Email',
    );
  }

  bool _restoring = true;

  @override
  void initState() {
    super.initState();
    _restoreSession();
  }

  Future<void> _restoreSession() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null && await RegistrationService.isRegistered(user)) {
        _currentUser = _fromFirebaseUser(user);
      } else {
        await FirebaseAuth.instance.signOut();
      }
    } catch (_) {
      try { await FirebaseAuth.instance.signOut(); } catch (_) {}
    } finally {
      if (mounted) setState(() => _restoring = false);
    }
  }

  Future<void> _signOut() async {
    try {
      await FirebaseAuth.instance.signOut();
      try { await GoogleSignIn().signOut(); } catch (_) {}
      if (mounted) setState(() => _currentUser = null);
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Sign out failed. Please retry.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_restoring) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (_currentUser != null) {
      return ProjectsHomeScreen(user: _currentUser!, onSignOut: _signOut);
    }
    return AuthScreen(onAuthenticated: (user) {
      if (mounted) setState(() => _currentUser = user);
    });
  }
}

enum _ProjectSort { recent, name, duration }

class ProjectsHomeScreen extends StatefulWidget {
  const ProjectsHomeScreen({
    super.key,
    required this.user,
    required this.onSignOut,
  });

  final CutProUser user;
  final VoidCallback onSignOut;

  @override
  State<ProjectsHomeScreen> createState() => _ProjectsHomeScreenState();
}

class _ProjectsHomeScreenState extends State<ProjectsHomeScreen> {
  final _projectMedia = TimelineMedia();
  bool _projectsLoading = true;

  final List<EditorProjectState> _projects = [];

  AspectRatioPreset _selectedRatio = AspectRatioPreset.ratio9x16;
  bool _isCreating = false;
  int _bottomTabIndex = 0;
  String _searchQuery = '';
  _ProjectSort _sortMode = _ProjectSort.recent;

  @override
  void initState() {
    super.initState();
    _loadSavedProjects();
  }

  @override
  void dispose() {
    _projectMedia.dispose();
    super.dispose();
  }

  // CHANGE: all saving/loading now goes through ProjectStore, which writes
  // EVERY project field (overlays, audio, color adjustments, keyframes...),
  // uses atomic writes and keeps a backup file.
  late final ProjectStore _store = ProjectStore(widget.user.id);

  Future<void> _loadSavedProjects() async {
    final loaded = await _store.loadAll();
    if (!mounted) return;
    setState(() {
      _projectsLoading = false;
      _projects
        ..clear()
        ..addAll(loaded);
    });
  }

  Future<void> _persistProjects() async {
    try {
      await _store.saveAll(_projects);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Project save failed. Check available storage.')),
      );
      }
    }
  }

  /// Called by the editor while the user edits (autosave).
  void _onEditorAutoSave(EditorProjectState state) {
    final updated = state.copyWith(lastModified: DateTime.now());
    final idx = _projects.indexWhere((p) => p.id == updated.id);
    if (idx >= 0) {
      _projects[idx] = updated;
    } else {
      _projects.insert(0, updated);
    }
    _persistProjects();
  }

  // ---- Project management: rename / duplicate / delete ----

  Future<void> _renameProject(EditorProjectState p) async {
    final ctrl = TextEditingController(text: p.title);
    final newName = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Rename Project'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          maxLength: 60,
          decoration: const InputDecoration(hintText: 'Project name'),
          onSubmitted: (v) => Navigator.pop(ctx, v),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    final name = newName?.trim() ?? '';
    if (!mounted || name.isEmpty || name == p.title) return;
    setState(() {
      final idx = _projects.indexWhere((x) => x.id == p.id);
      if (idx >= 0) {
        _projects[idx] =
            _projects[idx].copyWith(title: name, lastModified: DateTime.now());
      }
    });
    await _persistProjects();
  }

  Future<void> _duplicateProject(EditorProjectState p) async {
    final now = DateTime.now();
    final copy = p.copyWith(
      id: 'proj_${now.millisecondsSinceEpoch}',
      title: '${p.title} copy',
      clearSavedGalleryPath: true,
      lastModified: now,
      createdAt: now,
    );
    setState(() => _projects.insert(0, copy));
    await _persistProjects();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Project duplicated.')),
    );
  }

  Future<void> _deleteProject(EditorProjectState p) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete project?'),
        content: Text('"${p.title}" will be removed from CutPro. '
            'Your original video file is not deleted.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: CP.danger,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final index = _projects.indexWhere((x) => x.id == p.id);
    if (index < 0) return;
    setState(() => _projects.removeAt(index));
    await _persistProjects();
    if (!mounted) return;

    // Undo option right after deleting.
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Deleted "${p.title}".'),
        action: SnackBarAction(
          label: 'UNDO',
          onPressed: () {
            if (!mounted) return;
            setState(() => _projects.insert(
                index.clamp(0, _projects.length).toInt(), p));
            _persistProjects();
          },
        ),
      ),
    );
  }

  // ---- Search + sort for the project list ----

  List<EditorProjectState> get _recentProjects {
    final sorted = List<EditorProjectState>.of(_projects);
    final epoch = DateTime.fromMillisecondsSinceEpoch(0);
    sorted.sort((a, b) {
      final byDate = (b.lastModified ?? b.createdAt ?? epoch)
          .compareTo(a.lastModified ?? a.createdAt ?? epoch);
      return byDate == 0 ? a.id.compareTo(b.id) : byDate;
    });
    return sorted;
  }

  List<EditorProjectState> get _visibleProjects {
    final q = _searchQuery.trim().toLowerCase();
    final list = _projects
        .where((p) => q.isEmpty || p.title.toLowerCase().contains(q))
        .toList();
    switch (_sortMode) {
      case _ProjectSort.recent:
        list.sort((a, b) {
          final ad = a.lastModified ?? DateTime.fromMillisecondsSinceEpoch(0);
          final bd = b.lastModified ?? DateTime.fromMillisecondsSinceEpoch(0);
          return bd.compareTo(ad);
        });
        break;
      case _ProjectSort.name:
        list.sort(
                (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
        break;
      case _ProjectSort.duration:
        list.sort((a, b) => b.totalTimelineMs.compareTo(a.totalTimelineMs));
        break;
    }
    return list;
  }

  Future<void> _createProjectFromVideo({TimelineTool initialTool = TimelineTool.edit}) async {
    if (_isCreating) return;
    setState(() => _isCreating = true);
    try {
      final clips = await pickCutProClips(context);
      if (!mounted || clips == null || clips.isEmpty) return;
      final now = DateTime.now();
      final id = now.microsecondsSinceEpoch;
      final first = clips.first;
      final title = first.name.replaceFirst(RegExp(r'\.[a-zA-Z0-9]{1,8}$'), '').trim();
      final project = EditorProjectState(
        id: 'proj_$id', title: title.isEmpty ? 'Untitled project' : title,
        videoPath: first.path, rawVideoDurationMs: first.durationMs,
        aspectRatioLabel: _selectedRatio.label, resolution: '1080p', fps: 60,
        clips: [
          for (final (index, item) in clips.indexed)
            VideoClipSegment(id: 'clip_${id}_$index', label: item.name, sourcePath: item.path,
              sourceStartMs: 0, sourceEndMs: item.durationMs),
        ],
        lastModified: now, createdAt: now,
      );
      setState(() => _projects.insert(0, project));
      await _persistProjects();
      if (mounted) await _openEditor(project, initialTool: initialTool);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not create the project.')),
      );
      }
    } finally {
      if (mounted) setState(() => _isCreating = false);
    }
  }

  Future<void> _createTemplateProject(EditorProjectState project) async {
    setState(() => _projects.insert(0, project));
    await _persistProjects();
    if (mounted) await _openEditor(project);
  }

  Future<void> _openEditor(
      EditorProjectState project, {
        TimelineTool initialTool = TimelineTool.edit,
      }) async {
    final missingSource = VideoTimeline(project).spans.any((span) =>
        span.path.isEmpty || !File(span.path).existsSync());
    if (missingSource) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('A source is missing. Select its clip and use Replace.')),
      );
    }

    final updated = await Navigator.of(context).push<EditorProjectState>(
      MaterialPageRoute(
        builder: (_) => TimelineEditorScreen(
          initialState: project,
          initialTool: initialTool,
          onAutoSave: _onEditorAutoSave, // CHANGE: autosave while editing
        ),
      ),
    );
    if (!mounted || updated == null) return;

    setState(() {
      final idx = _projects.indexWhere((p) => p.id == updated.id);
      if (idx >= 0) {
        _projects[idx] = updated.copyWith(lastModified: DateTime.now());
      } else {
        _projects.insert(0, updated.copyWith(lastModified: DateTime.now()));
      }
    });
    await _persistProjects();
  }

  Widget _buildStudioTab({bool projectsOnly = false}) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 96),
      children: [
        if (!projectsOnly) ...[
        DecoratedBox(
          decoration: BoxDecoration(
            color: CP.libraryPanel,
            borderRadius: BorderRadius.circular(CP.radiusL),
            border: Border.all(color: CP.libraryBorder),
          ),
          child: Padding(padding: const EdgeInsets.all(12), child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(width: double.infinity, child: BrandButton(
                onPressed: _isCreating ? null : () => _createProjectFromVideo(),
                icon: Icons.add, child: const Text('New project'),
              )),
              const SizedBox(height: 9),
              Wrap(spacing: 6, runSpacing: -6, children: [
                TextButton.icon(onPressed: _isCreating ? null : () => _createProjectFromVideo(initialTool: TimelineTool.captions),
                  icon: const Icon(Icons.subtitles_outlined), label: const Text('Auto Captions')),
                TextButton.icon(
                  onPressed: () => setState(() => _bottomTabIndex = 1),
                  icon: const Icon(Icons.dashboard_outlined),
                  label: const Text('Templates'),
                ),
                TextButton.icon(onPressed: _isCreating ? null : () => _createProjectFromVideo(initialTool: TimelineTool.effects),
                  icon: const Icon(Icons.auto_awesome_outlined), label: const Text('Effects')),
                TextButton.icon(onPressed: _isCreating ? null : () => _createProjectFromVideo(initialTool: TimelineTool.audio),
                  icon: const Icon(Icons.graphic_eq), label: const Text('Audio')),
              ]),
            ],
          )),
        ),
        const SizedBox(height: 16),

        // ---- Aspect ratio chips ----
        const Text(
          'Canvas Aspect Ratio',
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 40,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: AspectRatioPreset.values.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (ctx, i) {
              final preset = AspectRatioPreset.values[i];
              final selected = preset == _selectedRatio;
              return ChoiceChip(
                label: Text(preset.label),
                selected: selected,
                showCheckmark: false,
                selectedColor: CP.primary,
                backgroundColor: CP.libraryPanel,
                side: BorderSide(color: selected ? CP.primary : CP.libraryBorder),
                labelStyle: TextStyle(
                  color: CP.libraryInk,
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                ),
                onSelected: (_) => setState(() => _selectedRatio = preset),
              );
            },
          ),
        ),
        const SizedBox(height: 18),

        ],
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(projectsOnly ? 'Projects' : 'Recent projects',
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
            if (projectsOnly)
              Text('${_projects.length} saved',
                style: const TextStyle(fontSize: 12, color: CP.librarySecondaryInk))
            else
              TextButton(onPressed: () => setState(() => _bottomTabIndex = 2),
                child: const Text('All projects')),
          ],
        ),
        const SizedBox(height: 10),
        if (projectsOnly) Row(
          children: [
            Expanded(
              child: TextField(
                onChanged: (v) => setState(() => _searchQuery = v),
                style: const TextStyle(fontSize: 13),
                decoration: const InputDecoration(
                  isDense: true,
                  hintText: 'Search projects',
                  prefixIcon: Icon(Icons.search, size: 18),
                  contentPadding:
                  EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                ),
              ),
            ),
            const SizedBox(width: 8),
            PopupMenuButton<_ProjectSort>(
              tooltip: 'Sort',
              icon: const Icon(Icons.sort, size: 22),
              initialValue: _sortMode,
              onSelected: (v) => setState(() => _sortMode = v),
              itemBuilder: (_) => const [
                PopupMenuItem(
                    value: _ProjectSort.recent, child: Text('Last modified')),
                PopupMenuItem(value: _ProjectSort.name, child: Text('Name')),
                PopupMenuItem(
                    value: _ProjectSort.duration, child: Text('Duration')),
              ],
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (_projectsLoading) const LinearProgressIndicator(),
        if (!_projectsLoading && (projectsOnly ? _visibleProjects.isEmpty : _projects.isEmpty))
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 28),
            child: Center(
              child: Text(
                'No projects found.',
                style: TextStyle(color: CP.librarySecondaryInk, fontSize: 13),
              ),
            ),
          ),
        ...(projectsOnly ? _visibleProjects : _recentProjects.take(4)).map((p) {
          final sec = (p.totalTimelineMs / 1000).toStringAsFixed(1);
          final missing = VideoTimeline(p).spans.any((span) =>
              span.path.isEmpty || !File(span.path).existsSync());
          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            decoration: BoxDecoration(
              color: CP.libraryCard,
              borderRadius: BorderRadius.circular(CP.radiusM + 2),
              border: Border.all(color: missing ? CP.warning : CP.libraryBorder),
            ),
            child: ListTile(
              contentPadding:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              leading: ClipRRect(
                borderRadius: BorderRadius.circular(CP.radiusS),
                child: SizedBox(width: 72, height: 48,
                  child: missing || p.clips.isEmpty
                    ? const ColoredBox(color: CP.libraryPanel, child: Icon(Icons.warning_amber_outlined, color: CP.warning))
                    : FutureBuilder(
                        future: _projectMedia.thumbnail(VideoTimeline(p).spans.first),
                        builder: (context, result) => result.data == null
                          ? const ColoredBox(color: CP.libraryPanel, child: Icon(Icons.movie_outlined, color: CP.primary))
                          : Image.memory(result.data!, fit: BoxFit.cover, gaplessPlayback: true),
                      ),
                ),
              ),
              title: Text(
                p.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style:
                const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
              ),
              subtitle: Text(
                missing
                    ? 'Source video missing'
                    : '${sec}s • ${p.aspectRatioLabel}${p.filterPreset == 'None' ? '' : ' • ${p.filterPreset}'}${p.savedGalleryPath != null ? ' • Saved to Gallery' : ''}',
                style: TextStyle(
                  fontSize: 11.5,
                  color: missing ? CP.warning : CP.librarySecondaryInk,
                ),
              ),
              trailing: PopupMenuButton<String>(
                tooltip: 'Project options',
                icon: const Icon(Icons.more_vert, size: 20),
                onSelected: (action) {
                  switch (action) {
                    case 'rename':
                      _renameProject(p);
                      break;
                    case 'duplicate':
                      _duplicateProject(p);
                      break;
                    case 'delete':
                      _deleteProject(p);
                      break;
                  }
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'rename', child: Text('Rename')),
                  PopupMenuItem(value: 'duplicate', child: Text('Duplicate')),
                  PopupMenuItem(value: 'delete', child: Text('Delete')),
                ],
              ),
              onTap: () => _openEditor(p),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildProfileTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: CP.libraryCard,
            borderRadius: BorderRadius.circular(CP.radiusL),
            border: Border.all(color: CP.libraryBorder),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 26,
                backgroundColor: CP.primary,
                child: Text(
                  widget.user.fullName.isNotEmpty
                      ? widget.user.fullName[0].toUpperCase()
                      : 'C',
                  style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.black),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(widget.user.fullName,
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w700)),
                    Text(
                      widget.user.email.isNotEmpty
                          ? widget.user.email
                          : '${widget.user.authProvider} Session',
                      style: const TextStyle(fontSize: 12, color: CP.librarySecondaryInk),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        ListTile(
          tileColor: CP.libraryCard,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(CP.radiusM + 2)),
          leading: const Icon(Icons.logout, color: CP.danger),
          title: const Text('Sign Out'),
          onTap: widget.onSignOut,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Theme(data: CP.libraryTheme, child: Scaffold(
      backgroundColor: CP.libraryBackground,
      appBar: AppBar(
        backgroundColor: CP.libraryBackground,
        elevation: 0,
        title: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.asset(
                'assets/cutpro.png',
                width: 28,
                height: 28,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const Icon(Icons.movie_filter,
                    color: CP.libraryInk, size: 24),
              ),
            ),
            const SizedBox(width: 10),
            const Text(
              'CutPro',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Sign Out',
            icon: const Icon(Icons.logout, size: 20),
            onPressed: widget.onSignOut,
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        backgroundColor: CP.libraryBackground,
        indicatorColor: CP.libraryPanel,
        selectedIndex: _bottomTabIndex,
        onDestinationSelected: (i) => setState(() => _bottomTabIndex = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home, color: CP.libraryInk),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard, color: CP.libraryInk),
            label: 'Templates',
          ),
          NavigationDestination(
            icon: Icon(Icons.folder_outlined),
            selectedIcon: Icon(Icons.folder, color: CP.libraryInk),
            label: 'Projects',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person, color: CP.libraryInk),
            label: 'Account',
          ),
        ],
      ),
      body: switch (_bottomTabIndex) {
        0 => _buildStudioTab(),
        1 => StarterTemplateLibrary(onCreate: _createTemplateProject),
        2 => _buildStudioTab(projectsOnly: true),
        _ => _buildProfileTab(),
      },
    ));
  }
}
