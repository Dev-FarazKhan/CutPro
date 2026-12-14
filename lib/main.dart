import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'auth_screen.dart';
import 'registration_service.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'editor_models.dart';
import 'project_store.dart'; // CHANGE: safe save/load of projects
import 'theme.dart'; // CHANGE: central CutPro theme / design tokens
import 'timeline_editor_screen.dart';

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
  // CHANGE: hero card gradient colors (teal/cyan family instead of purple).
  static const Color _heroA = Color(0xFF0891B2);
  static const Color _heroB = Color(0xFF0E7490);
  static const Color _heroC = Color(0xFF083344);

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

  // CHANGE: all saving/loading now goes through ProjectStore, which writes
  // EVERY project field (overlays, audio, color adjustments, keyframes...),
  // uses atomic writes and keeps a backup file.
  late final ProjectStore _store = ProjectStore(widget.user.id);

  Future<void> _loadSavedProjects() async {
    final loaded = await _store.loadAll();
    if (!mounted) return;
    setState(() {
      _projects
        ..clear()
        ..addAll(loaded);
    });
  }

  Future<void> _persistProjects() => _store.saveAll(_projects);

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

  Future<void> _createProjectFromVideo({
    TimelineTool initialTool = TimelineTool.edit,
  }) async {
    if (_isCreating) return;
    setState(() => _isCreating = true);

    try {
      final result = await FilePicker.pickFiles(type: FileType.video);
      // CHANGE: check `mounted` separately so we never call setState on a
      // disposed widget.
      if (!mounted) return;
      if (result.isEmpty) {
        setState(() => _isCreating = false);
        return;
      }

      final picked = result.first;
      final path = picked.path ?? '';
      int durationMs = 15000;

      if (path.isNotEmpty) {
        final file = File(path);
        if (await file.exists()) {
          final probe = VideoPlayerController.file(file);
          try {
            await probe.initialize();
            final d = probe.value.duration.inMilliseconds;
            if (d > 0) durationMs = d;
          } catch (_) {}
          await probe.dispose();
        }
      }

      final cleanTitle = picked.name.contains('.')
          ? picked.name.substring(0, picked.name.lastIndexOf('.'))
          : picked.name;

      final newProject = EditorProjectState(
        id: 'proj_${DateTime.now().millisecondsSinceEpoch}',
        title: cleanTitle.trim().isEmpty ? 'New CutPro Edit' : cleanTitle.trim(),
        videoPath: path,
        rawVideoDurationMs: durationMs,
        aspectRatioLabel: _selectedRatio.label,
        resolution: '1080p',
        fps: 60,
        clips: [
          VideoClipSegment(
            id: 'clip_${DateTime.now().millisecondsSinceEpoch}',
            label: cleanTitle.trim().isEmpty ? 'Clip 1' : cleanTitle.trim(),
            sourceStartMs: 0,
            sourceEndMs: durationMs,
          ),
        ],
        lastModified: DateTime.now(),
        createdAt: DateTime.now(),
      );

      if (!mounted) return;
      setState(() {
        _projects.insert(0, newProject);
        _isCreating = false;
      });
      await _persistProjects();

      if (!mounted) return;
      await _openEditor(newProject, initialTool: initialTool);
    } catch (_) {
      if (!mounted) return;
      setState(() => _isCreating = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not select the video file.')),
      );
    }
  }

  Future<void> _openEditor(
      EditorProjectState project, {
        TimelineTool initialTool = TimelineTool.edit,
      }) async {
    // CHANGE: warn instead of opening a broken editor when the source video
    // was moved or deleted.
    if (project.videoPath.isNotEmpty && !File(project.videoPath).existsSync()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              'Source video not found. It may have been moved or deleted.'),
        ),
      );
      return;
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

  Widget _buildStudioTab() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 96),
      children: [
        // ---- Hero card: create new project ----
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [_heroA, _heroB, _heroC],
            ),
            boxShadow: [
              BoxShadow(
                color: CP.primary.withValues(alpha: 0.28),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text(
                        'CUTPRO STUDIO',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Create New Project',
                      style:
                      TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Ratio ${_selectedRatio.label} • ${_selectedRatio.subtitle}',
                      style:
                      const TextStyle(fontSize: 12, color: Colors.white70),
                    ),
                    const SizedBox(height: 14),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: _heroB,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: _isCreating
                          ? null
                          : () => _createProjectFromVideo(),
                      icon: _isCreating
                          ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                          : const Icon(Icons.add_circle_outline, size: 18),
                      label: Text(
                        _isCreating ? 'Opening...' : 'Import Video',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Image.asset(
                  'assets/cutpro.png',
                  width: 78,
                  height: 78,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Container(
                    width: 78,
                    height: 78,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Icon(Icons.movie_filter,
                        size: 38, color: Colors.white),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // ---- Quick actions ----
        Row(
          children: [
            Expanded(
              child: _quickActionCard(
                icon: Icons.closed_caption,
                title: 'Captions',
                subtitle: 'Voice & text',
                onTap: () => _createProjectFromVideo(
                    initialTool: TimelineTool.captions),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _quickActionCard(
                icon: Icons.auto_awesome,
                title: 'Filters & FX',
                subtitle: 'Color & motion',
                onTap: () => _createProjectFromVideo(
                    initialTool: TimelineTool.filters),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _quickActionCard(
                icon: Icons.audiotrack,
                title: 'Audio Mix',
                subtitle: 'Track & extract',
                onTap: () =>
                    _createProjectFromVideo(initialTool: TimelineTool.audio),
              ),
            ),
          ],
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
                backgroundColor: CP.surface,
                side: BorderSide(color: selected ? CP.primary : CP.border),
                labelStyle: TextStyle(
                  // Dark text on the bright cyan chip, white on dark chips.
                  color: selected ? Colors.black : Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                ),
                onSelected: (_) => setState(() => _selectedRatio = preset),
              );
            },
          ),
        ),
        const SizedBox(height: 18),

        // ---- Project list ----
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Your Projects',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            ),
            Text(
              '${_projects.length} saved',
              style: const TextStyle(fontSize: 12, color: CP.textLow),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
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
        if (_visibleProjects.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 28),
            child: Center(
              child: Text(
                'No projects found.',
                style: TextStyle(color: CP.textLow, fontSize: 13),
              ),
            ),
          ),
        ..._visibleProjects.map((p) {
          final sec = (p.totalTimelineMs / 1000).toStringAsFixed(1);
          final missing =
              p.videoPath.isNotEmpty && !File(p.videoPath).existsSync();
          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            decoration: BoxDecoration(
              color: CP.surface,
              borderRadius: BorderRadius.circular(CP.radiusM + 2),
              border: Border.all(color: missing ? CP.warning : CP.border),
            ),
            child: ListTile(
              contentPadding:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              leading: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: CP.surfaceHigh,
                  borderRadius: BorderRadius.circular(CP.radiusM),
                ),
                child: Icon(
                  missing ? Icons.warning_amber_rounded : Icons.movie_edit,
                  color: missing ? CP.warning : CP.primary,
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
                    : '${sec}s • ${p.aspectRatioLabel} • ${p.filterPreset}${p.savedGalleryPath != null ? ' • Saved to Gallery' : ''}',
                style: TextStyle(
                  fontSize: 11.5,
                  color: missing ? CP.warning : CP.textMed,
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

  Widget _quickActionCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(CP.radiusM + 2),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: CP.surface,
          borderRadius: BorderRadius.circular(CP.radiusM + 2),
          border: Border.all(color: CP.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: CP.primary, size: 20),
            const SizedBox(height: 8),
            Text(title,
                style:
                const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
            Text(subtitle,
                style: const TextStyle(fontSize: 10.5, color: CP.textLow)),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: CP.surface,
            borderRadius: BorderRadius.circular(CP.radiusL),
            border: Border.all(color: CP.border),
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
                      style: const TextStyle(fontSize: 12, color: CP.textMed),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        ListTile(
          tileColor: CP.surface,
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
    return Scaffold(
      backgroundColor: CP.bg,
      appBar: AppBar(
        backgroundColor: CP.bg,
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
                    color: CP.primary, size: 24),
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
      floatingActionButton: _bottomTabIndex == 0
          ? FloatingActionButton.extended(
        backgroundColor: CP.primary,
        foregroundColor: Colors.black,
        onPressed: _isCreating ? null : () => _createProjectFromVideo(),
        icon: _isCreating
            ? const SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(
            strokeWidth: 2.2,
            color: Colors.black,
          ),
        )
            : const Icon(Icons.add),
        label: Text(
          _isCreating ? 'Loading...' : 'New Project',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      )
          : null,
      bottomNavigationBar: NavigationBar(
        backgroundColor: CP.panel,
        indicatorColor: CP.primary.withValues(alpha: 0.22),
        selectedIndex: _bottomTabIndex,
        onDestinationSelected: (i) => setState(() => _bottomTabIndex = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home, color: CP.primary),
            label: 'Studio',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person, color: CP.primary),
            label: 'Account',
          ),
        ],
      ),
      body: _bottomTabIndex == 0 ? _buildStudioTab() : _buildProfileTab(),
    );
  }
}
