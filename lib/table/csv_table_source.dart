import 'package:tylog_core/storage.dart';
import 'package:tylog_core/table.dart';

class CsvTableSource implements TableSource {
  CsvTableSource({required this.storage, required this.path});

  final VaultStorage storage;
  final String path;

  @override
  Future<TableData> load() => throw UnimplementedError();

  @override
  Future<SaveResult> save(TableChanges changes) => throw UnimplementedError();

  @override
  Future<String?> saveCopy(TableChanges changes) => throw UnimplementedError();

  @override
  TableSettings get settings => throw UnimplementedError();

  @override
  Future<void> saveSettings(TableSettings settings) => throw UnimplementedError();
}
