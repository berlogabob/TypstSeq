import 'package:tylog_core/table.dart';

import '../controlled_editor.dart';
import '../rich_editor.dart';

class NoteTableSource implements TableSource {
  NoteTableSource({
    required this.controller,
    required this.blockId,
    required this.notePath,
  });

  final TyLogEditingController controller;
  final String blockId;
  final String notePath;
  String? _loadedSource;
  List<String>? _header;
  List<List<String>> _rows = [];
  bool _readOnly = false;
  TableSettings _settings = const TableSettings();

  @override
  Future<TableData> load() async {
    final source = controller.protectedSource(blockId);
    final editableCells = typstTableCells(source);
    final cells = editableCells ?? typstTableDisplayCells(source);
    _loadedSource = source;
    _readOnly = editableCells == null || tableReadOnlyPath(notePath);
    _header = cells?.first.map((cell) => cell.$1).toList();
    _rows =
        cells
            ?.skip(1)
            .map((row) => row.map((cell) => cell.$1).toList())
            .toList() ??
        [];
    return TableData(
      title: notePath.split('/').last.replaceFirst(RegExp(r'\.typ$'), ''),
      columns: [
        for (final name in _header ?? <String>[])
          TableColumn(name, ColumnType.text),
      ],
      rows: _rows,
      readOnly: _readOnly,
      notice: cells == null
          ? 'This table has formatting: edit its source'
          : editableCells == null
          ? 'Shown read-only: this table uses Typst formatting. Edit its source to change it.'
          : null,
    );
  }

  @override
  Future<SaveResult> save(TableChanges changes) async {
    if (_readOnly) return SaveResult.readOnly;
    final header = _header;
    if (_loadedSource == null || header == null) return SaveResult.failed;
    String currentSource;
    try {
      currentSource = controller.protectedSource(blockId);
    } on StateError {
      return SaveResult.changedOnDisk;
    }
    if (currentSource != _loadedSource) {
      return SaveResult.changedOnDisk;
    }
    final rows =
        changes.allRows ??
        [
          for (var i = 0; i < _rows.length; i++)
            if (!changes.deleted.contains(i)) changes.edited[i] ?? _rows[i],
          ...changes.added,
        ];
    final newHeader = changes.header ?? header;
    final source = typstTableFromRows(newHeader, rows);
    controller.replaceProtected(blockId, source);
    _loadedSource = source;
    _header = newHeader;
    _rows = rows;
    return SaveResult.saved;
  }

  @override
  Future<String?> saveCopy(TableChanges changes) async => null;

  @override
  TableSettings get settings => _settings;

  @override
  Future<void> saveSettings(TableSettings settings) async {
    _settings = settings;
  }
}
