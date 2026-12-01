import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:tylog_core/table.dart';

class DatabaseController extends ChangeNotifier {
  DatabaseController(this.source);

  final TableSource source;
  TableData? _data;
  Object? _loadError;
  DatabaseView _view = const DatabaseView(id: 'all', name: 'All');
  String _search = '';
  int _dataVersion = 0;
  int _queryComputations = 0;
  (int, String, String)? _rowsKey;
  (int, String, String)? _groupsKey;
  List<int> _rows = const [];
  List<RowGroup> _groups = const [];
  final _undoStack = <(int, List<String>)>[];
  bool _hasConflict = false;
  bool _busy = false;

  TableData? get data => _data;
  Object? get loadError => _loadError;

  Future<void> load() async {
    try {
      final loaded = await source.load();
      _data = TableData(
        title: loaded.title,
        columns: List.of(loaded.columns),
        rows: loaded.rows.map(List<String>.of).toList(),
        readOnly: loaded.readOnly,
        notice: loaded.notice,
        canDeleteRows: loaded.canDeleteRows,
        fixedColumns: loaded.fixedColumns,
        rowPaths: loaded.rowPaths,
        lockedRows: loaded.lockedRows,
      );
      _loadError = null;
      _undoStack.clear();
      _hasConflict = false;
      _dataVersion++;
    } catch (error) {
      _loadError = error;
    } finally {
      notifyListeners();
    }
  }

  Future<void> reload() => load();
  DatabaseView get view => _view;

  void setView(DatabaseView view) {
    if (jsonEncode(_view.toJson()) == jsonEncode(view.toJson())) return;
    _view = view;
    notifyListeners();
  }

  String get search => _search;

  void setSearch(String text) {
    if (_search == text) return;
    _search = text;
    notifyListeners();
  }

  (int, String, String) get _key =>
      (_dataVersion, jsonEncode(_view.toJson()), _search);

  List<int> get rows {
    final data = _data;
    if (data == null) return const [];
    final key = _key;
    if (_rowsKey != key) {
      _rows = queryRows(
        data,
        search: _search,
        filter: _view.filter,
        sort: _view.sort,
      );
      _queryComputations++;
      _rowsKey = key;
    }
    return _rows;
  }

  List<RowGroup> get groups {
    final data = _data;
    if (data == null || _view.group == null) return const [];
    final key = _key;
    if (_groupsKey != key) {
      _groups = groupRows(data, rows, _view.group!);
      _groupsKey = key;
    }
    return _groups;
  }

  int get queryComputations => _queryComputations;

  Future<SaveResult> commitRow(int row, List<String> values) async {
    final data = _data;
    if (data == null ||
        row < 0 ||
        row >= data.rows.length ||
        values.length != data.columns.length) {
      return SaveResult.failed;
    }
    if (data.isLocked(row)) return SaveResult.readOnly;
    if (_busy) return SaveResult.failed;
    if (listEquals(values, data.rows[row])) return SaveResult.saved;
    final previous = List<String>.of(data.rows[row]);
    return _save(row, values, () => _undoStack.add((row, previous)));
  }

  /// Pending changes refused by the source after a disk conflict.
  TableChanges? get pendingChanges => throw UnimplementedError();

  /// Adds a row to the table.
  Future<SaveResult> addRow(List<String> values) => throw UnimplementedError();

  /// Deletes a row from the table.
  Future<SaveResult> deleteRow(int row) => throw UnimplementedError();

  /// Renames a column.
  Future<SaveResult> renameColumn(int index, String name) => throw UnimplementedError();

  /// Adds a column.
  Future<SaveResult> addColumn(String name) => throw UnimplementedError();

  /// Deletes a column.
  Future<SaveResult> deleteColumn(int index) => throw UnimplementedError();

  /// Changes a column's type in its settings.
  Future<bool> setColumnType(int index, ColumnType type) => throw UnimplementedError();

  /// Saves refused changes as a copy.
  Future<String?> saveCopy() => throw UnimplementedError();

  bool get canUndo => _undoStack.isNotEmpty;

  Future<SaveResult> undo() async {
    if (_undoStack.isEmpty || _busy) return SaveResult.failed;
    final (row, values) = _undoStack.last;
    return _save(row, values, () => _undoStack.removeLast());
  }

  Future<SaveResult> _save(
    int row,
    List<String> values,
    void Function() onSaved,
  ) async {
    _busy = true;
    final savedValues = List<String>.of(values);
    SaveResult result;
    try {
      result = await source.save(TableChanges(edited: {row: savedValues}));
      if (result == SaveResult.saved) {
        _data!.rows[row] = List.of(savedValues);
        _dataVersion++;
        onSaved();
      } else if (result == SaveResult.changedOnDisk) {
        _hasConflict = true;
      }
    } catch (_) {
      result = SaveResult.failed;
    } finally {
      _busy = false;
      notifyListeners();
    }
    return result;
  }

  bool get hasConflict => _hasConflict;

  void clearConflict() {
    if (!_hasConflict) return;
    _hasConflict = false;
    notifyListeners();
  }

  bool get busy => _busy;
}
