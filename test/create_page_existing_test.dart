import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tylog/database/tylog_database.dart';
import 'package:tylog/scanner.dart';
import 'package:tylog/task_scheduler.dart';
import 'package:tylog/vault_registry.dart';
import 'package:tylog/vault_storage.dart';
import 'package:tylog/workspace_controller.dart';
import 'support/temp_dir.dart';

class _Inspector implements TypstInspector {
  @override
  Future<List<TypstMetadataRecord>> inspect(TypstDocumentInput input) async {
    final note = scanNote(input.path, input.source);
    return [
      TypstMetadataRecord(
        label: '<tylog-note>',
        value: {
          'schema': 1,
          'entity': 'note',
          'id': note.id,
          'title': note.title,
          'kind': note.kind,
          'aliases': note.aliases,
        },
      ),
    ];
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'opens folded indexed pages and preserves unindexed exact paths',
    () async {
      final root = await Directory.systemTemp.createTemp('tylog-existing-');
      addTearDown(() => deleteTempDir(root));
      final storage = LocalVaultStorage(root);
      final database = TyLogDatabase(NativeDatabase.memory());
      final controller = WorkspaceController(
        taskScheduler: TaskScheduler(),
        inspector: _Inspector(),
        reconcileTasks: (_) async {},
        database: Future.value(database),
      );
      addTearDown(database.close);
      addTearDown(controller.dispose);
      await controller.openVault(
        VaultEntry(id: 'existing', name: 'Existing', path: root.path),
        storage: storage,
      );
      for (var i = 0; controller.index == null && i < 400; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      final path = await controller.createPage('Lighting');
      await controller.mutateNote(
        path,
        (source) => replaceNoteHeader(
          source,
          NoteMetadataDraft(
            id: scanNote(path, source).id,
            title: 'Lighting',
            aliases: const ['Lights'],
          ),
        ),
      );
      await controller.refreshIndex(always: true);
      final bytes = await storage.readBytes(path);
      expect(await controller.openOrCreatePage('lighting'), (
        path: path,
        existed: true,
      ));
      expect(await controller.openOrCreatePage('lights'), (
        path: path,
        existed: true,
      ));
      expect(await storage.list(path: 'notes'), hasLength(1));
      expect(await storage.readBytes(path), orderedEquals(bytes));

      final created = await controller.openOrCreatePage('Darkness');
      expect(created, (path: 'notes/Darkness.typ', existed: false));

      const unindexed = 'notes/Unindexed.typ';
      const contents = 'keep these bytes exactly';
      await storage.writeText(unindexed, contents);
      final result = await controller.openOrCreatePage('Unindexed');
      expect(result, (path: unindexed, existed: true));
      expect(await storage.readText(unindexed), contents);
    },
  );
}
