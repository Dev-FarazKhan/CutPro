import 'dart:io';

import 'package:cutpro/editor_models.dart';
import 'package:cutpro/project_store.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('queued saves retain their input snapshots and commit in order', () async {
    final dir = await Directory.systemTemp.createTemp('cutpro_queue_');
    addTearDown(() => dir.delete(recursive: true));
    final store = ProjectStore('u', documents: () async => dir);
    const a = EditorProjectState(id: 'a', title: 'First',
      videoPath: 'a.mp4', rawVideoDurationMs: 1000);
    const b = EditorProjectState(id: 'b', title: 'Second',
      videoPath: 'b.mp4', rawVideoDurationMs: 2000);
    final projects = [a];
    final first = store.saveAll(projects);
    projects[0] = b;
    final second = store.saveAll(projects);
    await Future.wait([first, second]);
    expect((await store.loadAll()).single.id, 'b');
    await File('${dir.path}/cutpro_projects_u.json').writeAsString('bad');
    expect((await store.loadAll()).single.id, 'a');
  });
}
