import 'dart:io';

import 'package:cutpro/editor_models.dart';
import 'package:cutpro/project_store.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a corrupted primary cannot overwrite a readable backup', () async {
    final dir = await Directory.systemTemp.createTemp('cutpro_backup_');
    addTearDown(() => dir.delete(recursive: true));
    final store = ProjectStore('u', documents: () async => dir);
    const first = EditorProjectState(id: 'one', title: 'First',
      videoPath: 'first.mp4', rawVideoDurationMs: 1000);
    const second = EditorProjectState(id: 'two', title: 'Second',
      videoPath: 'second.mp4', rawVideoDurationMs: 1000);
    await store.saveAll([first]);
    await store.saveAll([second]);
    final main = File('${dir.path}/cutpro_projects_u.json');
    await main.writeAsString('{broken');
    expect((await store.loadAll()).single.id, 'one');
    await store.saveAll([second]);
    await main.writeAsString('{broken again');
    expect((await store.loadAll()).single.id, 'one');
  });
}
