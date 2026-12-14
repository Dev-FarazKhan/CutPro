import 'dart:convert';
import 'dart:io';

import 'package:cutpro/editor_models.dart';
import 'package:cutpro/project_store.dart';
import 'package:cutpro/render_job.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('storage reservation uses target bitrate and caps speculative scratch allowance', () {
    expect(RenderJob.reservation(1000, 8000), RenderJob.minimumBytes + 2000000);
    expect(
      RenderJob.reservation(3600000, 35000),
      RenderJob.minimumBytes + 1024 * 1024 * 1024,
    );
  });

  test(
    'loads a flushed interrupted save when the primary is unreadable',
    () async {
      final work = await Directory.systemTemp.createTemp(
        'cutpro-interrupted-save-',
      );
      addTearDown(() => work.delete(recursive: true));
      const first = EditorProjectState(
        id: 'timeline',
        title: 'Backup',
        videoPath: 'media',
        rawVideoDurationMs: 1000,
      );
      final store = ProjectStore('journal', documents: () async => work);
      await store.saveAll([first]);
      await store.saveAll([first.copyWith(title: 'Previous primary')]);
      final path = '${work.path}/cutpro_projects_journal.json';
      await File(path).writeAsString('corrupted');
      await File('$path.tmp').writeAsString(
        jsonEncode({
          'projects': [first.copyWith(title: 'Recovered journal').toJson()],
        }),
        flush: true,
      );
      expect((await store.loadAll()).single.title, 'Recovered journal');
      await File('$path.tmp').writeAsString('interrupted');
      expect((await store.loadAll()).single.title, 'Backup');
    },
  );
}
