import 'dart:convert';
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
  test('a recovered interrupted save becomes the next durable backup', () async {
    final scratch = await Directory.systemTemp.createTemp('cutpro_pending_');
    addTearDown(() => scratch.delete(recursive: true));
    final store = ProjectStore('pending', documents: () async => scratch);
    const recovered = EditorProjectState(
      id: 'recovered',
      title: 'Recovered draft',
      videoPath: 'source.mp4',
      rawVideoDurationMs: 2400,
    );
    const newer = EditorProjectState(
      id: 'newer',
      title: 'Newer draft',
      videoPath: 'source.mp4',
      rawVideoDurationMs: 3000,
    );
    final primary = File('${scratch.path}/cutpro_projects_pending.json');
    final pending = File('${primary.path}.tmp');
    await primary.writeAsString('{ interrupted primary');
    await pending.writeAsString(jsonEncode({
      'schemaVersion': kProjectSchemaVersion,
      'projects': [recovered.toJson()],
    }));

    expect((await store.loadAll()).single.title, 'Recovered draft');
    expect((await store.loadAll()).single.title, 'Recovered draft');
    expect(jsonDecode(await primary.readAsString())['projects'].single['title'],
        'Recovered draft');

    await store.saveAll([newer]);
    await primary.writeAsString('{ damaged after next save');
    expect((await store.loadAll()).single.title, 'Recovered draft');
  });

}
