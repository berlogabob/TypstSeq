import 'column_types.dart';
import 'table_settings.dart';

class TableColumn {
  const TableColumn(
    this.name,
    this.type, {
    this.options = const [],
    this.readOnly = false,
  });

  final String name;
  final ColumnType type;
  final List<String> options;

  /// Not editable on existing rows; a new row may still fill it in.
  final bool readOnly;
}

class TableData {
  const TableData({
    required this.title,
    required this.columns,
    required this.rows,
    this.readOnly = false,
    this.notice,
    this.canDeleteRows = true,
    this.fixedColumns = false,
  });

  final String title;
  final List<TableColumn> columns;
  final List<List<String>> rows;
  final bool readOnly;
  final String? notice;

  /// False hides Delete row: each row is a note, deleted on its own page.
  final bool canDeleteRows;

  /// True hides Rename / Add / Delete column: columns come from the source.
  final bool fixedColumns;
}

class TableChanges {
  const TableChanges({
    this.edited = const {},
    this.added = const [],
    this.deleted = const {},
    this.header,
    this.allRows,
  });

  final Map<int, List<String>> edited;
  final List<List<String>> added;
  final Set<int> deleted;
  final List<String>? header;
  final List<List<String>>? allRows;

  bool get isEmpty =>
      edited.isEmpty && added.isEmpty && deleted.isEmpty && header == null;
}

enum SaveResult { saved, changedOnDisk, readOnly, failed }

abstract interface class TableSource {
  Future<TableData> load();
  Future<SaveResult> save(TableChanges changes);
  Future<String?> saveCopy(TableChanges changes);
  TableSettings get settings;
  Future<void> saveSettings(TableSettings settings);
}

bool tableReadOnlyPath(String vaultPath) =>
    vaultPath.startsWith('articles/') ||
    vaultPath.startsWith('projects/') ||
    vaultPath.startsWith('screenshots/');

List<String> defaultListColumns(List<TableColumn> columns) => [
  ...columns
      .where((column) => column.type == ColumnType.text)
      .take(3)
      .map((column) => column.name),
  ...columns
      .where((column) => column.type == ColumnType.select)
      .take(1)
      .map((column) => column.name),
];
