import 'package:tylog_core/table.dart';
import 'package:tylog_core/tylog_core.dart' show NoteRef;

class EntityTableSource implements TableSource {
  EntityTableSource({
    required this.kind,
    this.partOfId,
    required this.notes,
    this.registry,
    required this.mutateNote,
    required this.createEntity,
  });

  final String kind;
  final String? partOfId;
  final List<NoteRef> Function() notes;
  final Map<String, dynamic>? registry;
  final Future<bool> Function(
    String path,
    String Function(String source) mutate,
  )
  mutateNote;
  final Future<NoteRef?> Function(String name, Map<String, String> fields)
  createEntity;

  @override
  Future<TableData> load() => throw UnimplementedError();

  @override
  Future<SaveResult> save(TableChanges changes) => throw UnimplementedError();

  @override
  Future<String?> saveCopy(TableChanges changes) => throw UnimplementedError();

  @override
  TableSettings get settings => throw UnimplementedError();

  @override
  Future<void> saveSettings(TableSettings settings) =>
      throw UnimplementedError();
}
