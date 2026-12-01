import 'package:tylog_core/storage.dart';
import 'package:tylog_core/table.dart';

enum ViewSaveResult { saved, unchanged, blocked, changedOnDisk, failed }

class DatabaseViewStore {
  DatabaseViewStore(this.storage, this.name);

  final VaultStorage storage;
  final String name;

  static String pathFor(String name) =>
      '_system/databases/$name.views.json';

  DatabaseViews get views => throw UnimplementedError();
  bool get blocked => throw UnimplementedError();

  Future<DatabaseViews> load() => throw UnimplementedError();

  Future<ViewSaveResult> save(DatabaseViews next) =>
      throw UnimplementedError();
}
