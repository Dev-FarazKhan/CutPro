import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'editor_models.dart';

/// Saves and loads the project list of ONE user.
///
/// Safety features:
///  - Atomic write: data goes to a .tmp file first, then replaces the real
///    file, so a crash mid-save can never leave a half-written project file.
///  - Backup: the previous good file is kept as .bak and used automatically
///    if the main file is ever corrupted.
///  - Serialized writes: overlapping save calls run one after another.
///  - Reads both the new format (schema 2) and the old plain-list format.
class ProjectStore {
  ProjectStore(String userId)
      : _safeUserId = userId.replaceAll(RegExp(r'[^A-Za-z0-9_\-]'), '_');

  final String _safeUserId;
  Future<void> _writeQueue = Future<void>.value();

  Future<File> _mainFile() async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}/cutpro_projects_$_safeUserId.json');
  }

  /// Returns all saved projects. Never throws: returns an empty list if
  /// nothing valid could be read.
  Future<List<EditorProjectState>> loadAll() async {
    final main = await _mainFile();
    final fromMain = await _tryRead(main);
    if (fromMain != null) return fromMain;

    final backup = File('${main.path}.bak');
    final fromBackup = await _tryRead(backup);
    return fromBackup ?? <EditorProjectState>[];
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
      return projects;
    } catch (_) {
      return null;
    }
  }

  /// Saves the whole list. Calls are queued so they never overlap.
  Future<void> saveAll(List<EditorProjectState> projects) {
    // Snapshot now, so later edits to the list do not affect this write.
    final snapshot = projects.map((p) => p.toJson()).toList();
    _writeQueue = _writeQueue.then((_) => _write(snapshot)).catchError((_) {});
    return _writeQueue;
  }

  Future<void> _write(List<Map<String, dynamic>> snapshot) async {
    final main = await _mainFile();
    final tmp = File('${main.path}.tmp');
    final bak = File('${main.path}.bak');

    final payload = jsonEncode({
      'schemaVersion': kProjectSchemaVersion,
      'projects': snapshot,
    });

    // 1) write the new data to a temporary file
    await tmp.writeAsString(payload, flush: true);

    // 2) keep the previous good file as a backup
    if (await main.exists()) {
      try {
        await main.copy(bak.path);
      } catch (_) {}
    }

    // 3) swap the temporary file in
    await tmp.rename(main.path);
  }
}
