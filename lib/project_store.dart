import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'editor_models.dart';

/// Saves and loads the project list of ONE user.
///
/// Safety features:
///  - Atomic write: data goes to a .tmp file first, then replaces the real
///    file, so a crash mid-save cannot leave a half-written project file.
///  - Backup: the previous good file is kept as .bak and used automatically
///    if the main file is ever corrupted.
///  - Serialized writes: overlapping save calls run one after another.
///  - Recovery promotion: a valid interrupted .tmp save is promoted to the
///    primary file so the next save can preserve it as the backup.
///  - Reads both the new format (schema 2) and the old plain-list format.
class ProjectStore {
  ProjectStore(String userId, {Future<Directory> Function()? documents})
    : _safeUserId = userId.replaceAll(RegExp(r'[^A-Za-z0-9_\-]'), '_'),
      _documents = documents ?? getApplicationDocumentsDirectory;

  final String _safeUserId;
  final Future<Directory> Function() _documents;
  Future<void> _writeQueue = Future<void>.value();

  Future<File> _mainFile() async {
    final dir = await _documents();
    return File('${dir.path}/cutpro_projects_$_safeUserId.json');
  }

  /// Returns all saved projects. Never throws: returns an empty list if
  /// nothing valid could be read.
  Future<List<EditorProjectState>> loadAll() async {
    await _writeQueue;
    final main = await _mainFile();
    final fromMain = await _tryRead(main);
    if (fromMain != null) return fromMain;

    final pendingFile = File('${main.path}.tmp');
    final fromPending = await _tryRead(pendingFile);
    if (fromPending != null) {
      await _promoteRecoveredFile(main, pendingFile);
      return fromPending;
    }

    final backup = File('${main.path}.bak');
    final fromBackup = await _tryRead(backup);
    return fromBackup ?? <EditorProjectState>[];
  }

  /// Moves a validated interrupted save into the primary slot.
  ///
  /// Keep the damaged primary aside until the pending file has been moved.
  /// If promotion fails, restore the damaged file when possible; the caller
  /// can still use the already-decoded pending snapshot in memory.
  Future<void> _promoteRecoveredFile(File main, File pending) async {
    final displaced = File('${main.path}.corrupt');
    var movedPrimary = false;
    try {
      if (await displaced.exists()) await displaced.delete();
      if (await main.exists()) {
        await main.rename(displaced.path);
        movedPrimary = true;
      }
      await pending.rename(main.path);
      if (await displaced.exists()) await displaced.delete();
    } on FileSystemException {
      if (movedPrimary && !await main.exists() && await displaced.exists()) {
        try {
          await displaced.rename(main.path);
        } on FileSystemException {
          // The validated pending file remains available for this session.
        }
      }
    }
  }

  Future<List<EditorProjectState>?> _tryRead(File file) async {
    try {
      if (!await file.exists()) return null;
      final raw = await file.readAsString();
      if (raw.trim().isEmpty) return null;
      final decoded = jsonDecode(raw);

      // New format: { schemaVersion, projects: [...] }
      // Old format: [ ... ]
      final List list;
      if (decoded is Map && decoded['projects'] is List) {
        list = decoded['projects'] as List;
      } else if (decoded is List) {
        list = decoded;
      } else {
        return null;
      }

      final projects = <EditorProjectState>[];
      for (final item in list) {
        if (item is! Map) continue;
        try {
          projects.add(
            EditorProjectState.fromJson(Map<String, dynamic>.from(item)),
          );
        } catch (_) {
          // Skip one damaged project, keep all the others.
        }
      }
      return projects.isEmpty && list.isNotEmpty ? null : projects;
    } catch (_) {
      return null;
    }
  }

  /// Saves the whole list. Calls are queued so they never overlap.
  Future<void> saveAll(List<EditorProjectState> projects) {
    // Snapshot now, so later edits to the list do not affect this write.
    final snapshot = projects.map((p) => p.toJson()).toList();
    final queued = _writeQueue.then((_) => _write(snapshot));
    _writeQueue = queued.then<void>(
      (_) {},
      onError: (Object _, StackTrace _) {},
    );
    return queued;
  }

  Future<void> _write(List<Map<String, dynamic>> snapshot) async {
    final main = await _mainFile();
    await main.parent.create(recursive: true);
    final tmp = File('${main.path}.tmp');
    final bak = File('${main.path}.bak');

    final payload = jsonEncode({
      'schemaVersion': kProjectSchemaVersion,
      'projects': snapshot,
    });

    final backupTemp = File('${bak.path}.tmp');
    try {
      await tmp.writeAsString(payload, flush: true);
      // A damaged primary must never replace the last readable backup.
      if (await _tryRead(main) != null) {
        await main.copy(backupTemp.path);
        if (await bak.exists()) await bak.delete();
        await backupTemp.rename(bak.path);
      }
      if (await main.exists()) await main.delete();
      await tmp.rename(main.path);
    } finally {
      for (final file in [tmp, backupTemp]) {
        try {
          if (await file.exists()) await file.delete();
        } on FileSystemException {
          // The next save can reuse the temporary filenames.
        }
      }
    }
  }
}
