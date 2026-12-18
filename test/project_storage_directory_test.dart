import 'dart:io';

import 'package:cutpro/editor_models.dart';
import 'package:cutpro/project_store.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('saving creates a missing document directory and isolates user files', () async {
    final root = await Directory.systemTemp.createTemp('cutpro_store_');
    addTearDown(() => root.delete(recursive: true));
    final nested = Directory('${root.path}/new/drafts');
    final store = ProjectStore('first', documents: () async => nested);
    final other = ProjectStore('second', documents: () async => nested);
    const project = EditorProjectState(id: 'p', title: 'Draft',
      videoPath: 'fixture.mp4', rawVideoDurationMs: 1000);
    await store.saveAll([project]);
    expect(await nested.exists(), isTrue);
    expect((await store.loadAll()).single.id, 'p');
    expect(await other.loadAll(), isEmpty);
  });
}
