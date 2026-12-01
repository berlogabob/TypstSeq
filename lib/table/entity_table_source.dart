import 'package:tylog_core/table.dart';
import 'package:tylog_core/tylog_core.dart'
    show Ontology, NoteRef, kCoreOntology, normalizeTag, scanNote, replaceNoteProperty;

import '../entity_kinds.dart';

class EntityTableSource implements TableSource {
  EntityTableSource({
    required this.kind,
    this.partOfId,
    required this.notes,
    this.registry,
    Ontology? ontology,
    required this.mutateNote,
    required this.createEntity,
  }) : ontology =
           ontology ?? Ontology([kCoreOntology, {'classes': registry}]);

  final String kind;
  final String? partOfId;
  final List<NoteRef> Function() notes;
  final Map<String, dynamic>? registry;
  final Ontology ontology;
  final Future<bool> Function(
    String path,
    String Function(String source) mutate,
  )
  mutateNote;
  final Future<NoteRef?> Function(String name, Map<String, String> fields)
  createEntity;

  TableSettings _settings = const TableSettings();
  List<String>? _paths;
  List<List<String>> _rows = [];
  List<TableColumn> _columns = [];

  @override
  Future<TableData> load() async {
    final matching =
        notes()
            .where(
              (note) =>
                  note.kind == kind &&
                  (partOfId == null || note.partOf.contains(partOfId)),
            )
            .toList()
          ..sort(
            (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
          );
    final fields = entityFieldsForKind(kind, registry)
        .where(
          (field) => field != 'part_of' && field != 'Title' && field != 'Tags',
        )
        .toSet()
        .toList();
    final extra = <String>{};
    for (final note in matching) {
      for (final entry in note.properties.entries) {
        final value = entry.value;
        if (entry.key != 'part_of' &&
            entry.key != 'Title' &&
            entry.key != 'Tags' &&
            !fields.contains(entry.key) &&
            (value is String || value is num || value is bool)) {
          extra.add(entry.key);
        }
      }
    }
    final names = ['Title', ...fields, ...(extra.toList()..sort()), 'Tags'];
    _paths = [for (final note in matching) note.path];
    _rows = [
      for (final note in matching)
        [
          note.title,
          for (final field in names.skip(1).take(names.length - 2))
            '${note.properties[field] ?? ''}',
          note.tags.where((tag) => tag != normalizeTag(note.kind)).join(', '),
        ],
    ];
    _columns = [
      for (var i = 0; i < names.length; i++)
        () {
          final name = names[i];
          final values = _rows.map((row) => row[i]).toList();
          final type = i == 0
              ? ColumnType.text
              : _settings.types[name] ?? detectColumnType(values);
          final choices = <String>{};
          for (final value in values) {
            choices.addAll(
              type == ColumnType.multiSelect
                  ? splitMultiSelect(value)
                  : value.isEmpty
                  ? const <String>[]
                  : [value],
            );
          }
          choices.addAll(_settings.options[name] ?? const []);
          return TableColumn(
            name,
            type,
            options: choices.toList(),
            readOnly: i == 0 || i == names.length - 1,
          );
        }(),
    ];
    return TableData(
      title: kind,
      columns: _columns,
      rows: [for (final row in _rows) List<String>.of(row)],
      canDeleteRows: false,
      fixedColumns: true,
    );
  }

  @override
  Future<SaveResult> save(TableChanges changes) async {
    final paths = _paths;
    if (paths == null ||
        changes.deleted.isNotEmpty ||
        changes.header != null ||
        changes.allRows != null) {
      return SaveResult.failed;
    }
    for (final entry in changes.edited.entries) {
      if (entry.key < 0 ||
          entry.key >= paths.length ||
          entry.value.length != _columns.length) {
        return SaveResult.failed;
      }
      if (tableReadOnlyPath(paths[entry.key])) return SaveResult.readOnly;
    }
    for (final row in changes.added) {
      if (row.length != _columns.length || row.first.trim().isEmpty) {
        return SaveResult.failed;
      }
    }
    for (final entry in changes.edited.entries) {
      final path = paths[entry.key];
      final loaded = _rows[entry.key];
      for (var i = 0; i < _columns.length; i++) {
        final column = _columns[i];
        final value = entry.value[i];
        if (column.readOnly || value == loaded[i]) continue;
        var conflict = false;
        final success = await mutateNote(path, (source) {
          if ('${scanNote(path, source).properties[column.name] ?? ''}' !=
              loaded[i]) {
            conflict = true;
            return source;
          }
          return replaceNoteProperty(source, column.name, value);
        });
        if (conflict || !success) return SaveResult.changedOnDisk;
        loaded[i] = value;
      }
    }
    for (final row in changes.added) {
      final fields = <String, String>{};
      for (var i = 0; i < _columns.length; i++) {
        if (!_columns[i].readOnly && row[i].isNotEmpty) {
          fields[_columns[i].name] = row[i];
        }
      }
      final created = await createEntity(row.first, fields);
      if (created == null) return SaveResult.failed;
      paths.add(created.path);
      _rows.add(List<String>.of(row));
    }
    return SaveResult.saved;
  }

  @override
  Future<String?> saveCopy(TableChanges changes) async => null;

  @override
  TableSettings get settings => _settings;

  // shortcut: table settings for entity tables are not persisted, add a sidecar under _system/ when asked
  @override
  Future<void> saveSettings(TableSettings settings) async {
    _settings = settings;
  }
}
