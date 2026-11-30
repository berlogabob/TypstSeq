import 'package:tylog_core/table.dart';

import '../rich_editor.dart';

class NoteTableSource implements TableSource {
  NoteTableSource({
    required TyLogEditingController controller,
    required String blockId,
    required String notePath,
  });

  @override
  Future<TableData> load() async => throw UnimplementedError();

  @override
  Future<SaveResult> save(TableChanges changes) async =>
      throw UnimplementedError();

  @override
  Future<String?> saveCopy(TableChanges changes) async =>
      throw UnimplementedError();

  @override
  TableSettings get settings => throw UnimplementedError();

  @override
  Future<void> saveSettings(TableSettings settings) async =>
      throw UnimplementedError();
}
