import 'dart:io';

import 'package:cutpro/editor_models.dart';
import 'package:cutpro/project_store.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('queued saves reload and a corrupt primary cannot destroy the last good backup', () async {
    final scratch = await Directory.systemTemp.createTemp('cutpro_recovery_');
    addTearDown(() => scratch.delete(recursive: true));
    final store = ProjectStore('fixture', documents: () async => scratch);
    const base = EditorProjectState(
      id: 'test',
      title: 'Before',
      videoPath: '',
      rawVideoDurationMs: 1000,
    );
    await Future.wait([
      store.saveAll([base.copyWith(title: 'First')]),
      store.saveAll([base.copyWith(title: 'Second')]),
    ]);
    expect((await store.loadAll()).single.title, 'Second');
    final primary = File('${scratch.path}/cutpro_projects_fixture.json');
    await primary.writeAsString('{ corrupt');
    expect((await store.loadAll()).single.title, 'First');
    await store.saveAll([base.copyWith(title: 'Recovered')]);
    expect((await store.loadAll()).single.title, 'Recovered');
    await primary.writeAsString('{ corrupt again');
    expect((await store.loadAll()).single.title, 'First');
  });
}
