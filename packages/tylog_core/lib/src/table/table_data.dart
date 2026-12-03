import 'column_types.dart';
import 'table_settings.dart';

class TableMerge {
  const TableMerge({
    required int row,
    required int column,
    required int rowSpan,
    required int colSpan,
  });

  int get row => throw UnimplementedError();
  int get column => throw UnimplementedError();
  int get rowSpan => throw UnimplementedError();
  int get colSpan => throw UnimplementedError();
}

class TableColumn {
  const TableColumn(
    this.name,
    this.type, {
    this.options = const [],
    this.readOnly = false,
    this.managed = false,
    this.label,
    this.multiple = false,
    this.range,
  });

  final String name;
  final ColumnType type;
  final List<String> options;
  final String? label;
  final bool multiple;
  final String? range;

  String get title => label ?? name;

  /// Not editable on existing rows; a new row may still fill it in.
  final bool readOnly;

  /// Owned by a machine (a `managed` slot): the only column a lock mark means.
  final bool managed;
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
    this.rowPaths = const [],
    this.lockedRows = const {},
    this.fixedLinks = const {},
    this.rowModified = const [],
    List<TableMerge> merges = const [],
    Map<int, String> fixedRows = const {},
    int namesRow = 0,
    Map<int, Map<int, String>> richSources = const {},
  });

  final String title;
  final List<TableColumn> columns;
  final List<List<String>> rows;
  final List<String> rowPaths;
  final Map<int, String> lockedRows;

  /// Links the table cannot remove: row index -> column name -> link targets.
  /// (A parent that comes from a note's `project` field or from its text.)
  final Map<int, Map<String, Set<String>>> fixedLinks;

  /// When each row's note last changed on this device, in milliseconds since
  /// the epoch (null when unknown); empty when the source has no such time.
  final List<int?> rowModified;

  bool isLocked(int row) => lockedRows.containsKey(row);
  final bool readOnly;
  final String? notice;

  /// False hides Delete row: each row is a note, deleted on its own page.
  final bool canDeleteRows;

  /// True hides Rename / Add / Delete column: columns come from the source.
  final bool fixedColumns;

  List<TableMerge> get merges => throw UnimplementedError();
  Map<int, String> get fixedRows => throw UnimplementedError();
  int get namesRow => throw UnimplementedError();
  Map<int, Map<int, String>> get richSources => throw UnimplementedError();
  int gridRow(int row) => throw UnimplementedError();
}

class TableChanges {
  const TableChanges({
    this.edited = const {},
    this.added = const [],
    this.deleted = const {},
    this.header,
    this.allRows,
    this.addedColumn,
    this.deletedColumn,
  });

  final Map<int, List<String>> edited;
  final List<List<String>> added;
  final Set<int> deleted;
  final List<String>? header;
  final List<List<String>>? allRows;
  final int? addedColumn;
  final int? deletedColumn;

  bool get isEmpty =>
      edited.isEmpty &&
      added.isEmpty &&
      deleted.isEmpty &&
      header == null &&
      addedColumn == null &&
      deletedColumn == null;
}

enum SaveResult { saved, changedOnDisk, readOnly, failed }

abstract interface class RefusingTableSource {
  String? get lastRefusal;
}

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
