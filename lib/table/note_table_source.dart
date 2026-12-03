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
  // Per cell: whole-cell bold, plus the text it was loaded with and its
  // source, so a cell that did not change is written back as it was.
  List<_Cell> _headerCells = [];
  List<List<_Cell>> _rowCells = [];
  bool _saveLocked = false;
  TableSettings _settings = const TableSettings();

  void _remember(String source, List<List<(String, bool, String)>>? cells) {
    _loadedSource = source;
    _header = cells?.first.map((cell) => cell.$1).toList();
    _headerCells = [...?cells?.first.map(_Cell.of)];
    _rowCells = [...?cells?.skip(1).map((row) => row.map(_Cell.of).toList())];
    _rows = [
      ...?cells?.skip(1).map((row) => row.map((cell) => cell.$1).toList()),
    ];
  }

  // The model of the last load; the save row builds on it.
  // ignore: unused_field
  TypstTableModel? _model;

  @override
  Future<TableData> load() async {
    final source = controller.protectedSource(blockId);
    // The old plain-cell reader still feeds `save` until W58.18b.
    final editableCells = typstTableSourceCells(source);
    _remember(source, editableCells);
    _saveLocked = editableCells == null || tableReadOnlyPath(notePath);
    final title = notePath.split('/').last.replaceFirst(RegExp(r'\.typ$'), '');
    final loaded = loadTypstTable(source);
    final model = _model = loaded.model;
    if (model == null) {
      return TableData(
        title: title,
        columns: const [],
        rows: const [],
        readOnly: true,
        notice: loaded.reason,
      );
    }
    final grid = model.grid;
    final text = model.table.source;
    String body(PlacedCell cell) {
      final range = cell.child?.body;
      return range == null ? '' : text.substring(range.start, range.end);
    }

    PlacedCell? covering(int row, int column) {
      for (final cell in grid.cells) {
        if (cell.child != null &&
            cell.row <= row &&
            row < cell.row + cell.rowSpan &&
            cell.column <= column &&
            column < cell.column + cell.colSpan) {
          return cell;
        }
      }
      return null;
    }

    String shown(int row, int column) {
      final cell = covering(row, column);
      return cell == null ? '' : typstCellText(body(cell)).text;
    }

    bool allIn(int row, TypstGroup group) {
      final starting = grid.cells.where((c) => c.row == row).toList();
      return starting.isNotEmpty && starting.every((c) => c.group == group);
    }

    final rows = <List<String>>[];
    final fixedRows = <int, String>{};
    final rich = <int, Map<int, String>>{};
    for (var gridRow = 0; gridRow < grid.rows; gridRow++) {
      if (gridRow == grid.namesRow) continue;
      final index = rows.length;
      rows.add([for (var c = 0; c < grid.columns; c++) shown(gridRow, c)]);
      if (allIn(gridRow, TypstGroup.header)) fixedRows[index] = 'Header';
      if (allIn(gridRow, TypstGroup.footer)) fixedRows[index] = 'Footer';
      for (final cell in grid.cells) {
        if (cell.row == gridRow &&
            cell.child != null &&
            !typstCellText(body(cell)).plain) {
          (rich[index] ??= {})[cell.column] = body(cell);
        }
      }
    }
    final merges = [
      for (final cell in grid.cells)
        if (cell.child != null && (cell.rowSpan > 1 || cell.colSpan > 1))
          TableMerge(
            row: cell.row,
            column: cell.column,
            rowSpan: cell.rowSpan,
            colSpan: cell.colSpan,
          ),
    ];
    final folderLocked = tableReadOnlyPath(notePath);
    return TableData(
      title: title,
      columns: [
        for (var c = 0; c < grid.columns; c++)
          TableColumn(shown(grid.namesRow, c), ColumnType.text),
      ],
      rows: rows,
      readOnly: folderLocked,
      notice: folderLocked
          ? 'Tables in ${notePath.split('/').first}/ are read-only.'
          : merges.any((m) => m.rowSpan > 1 && m.row != grid.namesRow)
          ? 'Shown in file order: a cell in this table spans rows.'
          : null,
      merges: merges,
      fixedRows: fixedRows,
      namesRow: grid.namesRow,
      richSources: rich,
    );
  }

  @override
  Future<SaveResult> save(TableChanges changes) async {
    if (_saveLocked) return SaveResult.readOnly;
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
    final headerCells = List<_Cell>.of(_headerCells);
    final rowCells = changes.allRows != null
        ? [for (final cells in _rowCells) List<_Cell>.of(cells)]
        : [
            for (var i = 0; i < _rowCells.length; i++)
              if (!changes.deleted.contains(i)) List<_Cell>.of(_rowCells[i]),
            for (final _ in changes.added) <_Cell>[],
          ];
    if (changes.allRows != null && newHeader.length == header.length + 1) {
      headerCells.add(_Cell(bold: _headerCells.every((cell) => cell.bold)));
      for (final cells in rowCells) {
        cells.add(const _Cell());
      }
    } else if (changes.allRows != null &&
        newHeader.length == header.length - 1) {
      var removed = 0;
      while (removed < newHeader.length &&
          newHeader[removed] == header[removed]) {
        removed++;
      }
      if (removed < headerCells.length) headerCells.removeAt(removed);
      for (final cells in rowCells) {
        if (removed < cells.length) cells.removeAt(removed);
      }
    }
    List<_Cell> fit(List<_Cell> cells) => [
      for (var i = 0; i < newHeader.length; i++)
        i < cells.length ? cells[i] : const _Cell(),
    ];
    List<String?> raw(List<_Cell> cells, List<String> values) => [
      for (var i = 0; i < cells.length; i++)
        cells[i].keptFor(i < values.length ? values[i] : ''),
    ];
    final fittedHeader = fit(headerCells);
    final fittedRows = [
      for (var i = 0; i < rows.length; i++)
        fit(i < rowCells.length ? rowCells[i] : []),
    ];
    final source = typstTableFromRows(
      newHeader,
      rows,
      headerBold: [for (final cell in fittedHeader) cell.bold],
      rowBold: [
        for (final cells in fittedRows) [for (final cell in cells) cell.bold],
      ],
      headerRaw: raw(fittedHeader, newHeader),
      rowRaw: [
        for (var i = 0; i < rows.length; i++) raw(fittedRows[i], rows[i]),
      ],
    );
    controller.replaceProtected(blockId, source);
    final written = typstTableSourceCells(source);
    if (written == null) {
      // Kept source that no longer parses as a plain table: reload decides.
      _loadedSource = source;
      return SaveResult.saved;
    }
    _remember(source, written);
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

class _Cell {
  const _Cell({this.bold = false}) : text = null, source = null;

  _Cell.of((String, bool, String) cell)
    : text = cell.$1,
      bold = cell.$2,
      source = cell.$3;

  final bool bold;

  /// The text the cell was loaded with, and how it is written in the note.
  final String? text;
  final String? source;

  /// The source to write back when [value] is what was loaded, else null.
  String? keptFor(String value) => text == value ? source : null;
}
