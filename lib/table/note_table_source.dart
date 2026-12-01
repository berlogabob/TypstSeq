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
  List<bool> _headerBold = [];
  List<List<bool>> _rowBold = [];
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
    _headerBold = cells?.first.map((cell) => cell.$2).toList() ?? [];
    _rowBold =
        cells
            ?.skip(1)
            .map((row) => row.map((cell) => cell.$2).toList())
            .toList() ??
        [];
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
    final headerBold = List<bool>.of(_headerBold);
    final rowBold = changes.allRows != null
        ? [for (final flags in _rowBold) List<bool>.of(flags)]
        : [
            for (var i = 0; i < _rowBold.length; i++)
              if (!changes.deleted.contains(i)) List<bool>.of(_rowBold[i]),
            for (final _ in changes.added) <bool>[],
          ];
    if (changes.allRows != null && newHeader.length == header.length + 1) {
      headerBold.add(_headerBold.every((bold) => bold));
      for (final flags in rowBold) {
        flags.add(false);
      }
    } else if (changes.allRows != null &&
        newHeader.length == header.length - 1) {
      var removed = 0;
      while (removed < newHeader.length &&
          newHeader[removed] == header[removed]) {
        removed++;
      }
      if (removed < headerBold.length) headerBold.removeAt(removed);
      for (final flags in rowBold) {
        if (removed < flags.length) flags.removeAt(removed);
      }
    }
    List<bool> fit(List<bool> flags) => [
      for (var i = 0; i < newHeader.length; i++)
        i < flags.length ? flags[i] : false,
    ];
    final fittedHeaderBold = fit(headerBold);
    final fittedRowBold = [
      for (var i = 0; i < rows.length; i++)
        fit(i < rowBold.length ? rowBold[i] : []),
    ];
    final source = typstTableFromRows(
      newHeader,
      rows,
      headerBold: fittedHeaderBold,
      rowBold: fittedRowBold,
    );
    controller.replaceProtected(blockId, source);
    _loadedSource = source;
    _header = newHeader;
    _rows = rows;
    _headerBold = fittedHeaderBold;
    _rowBold = fittedRowBold;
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
