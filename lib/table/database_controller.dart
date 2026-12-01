import 'package:flutter/foundation.dart';
import 'package:tylog_core/table.dart';

class DatabaseController extends ChangeNotifier {
  DatabaseController(this.source);

  final TableSource source;
  TableData? get data => throw UnimplementedError();
  Object? get loadError => throw UnimplementedError();
  Future<void> load() => throw UnimplementedError();
  Future<void> reload() => throw UnimplementedError();
  DatabaseView get view => throw UnimplementedError();
  void setView(DatabaseView view) => throw UnimplementedError();
  String get search => throw UnimplementedError();
  void setSearch(String text) => throw UnimplementedError();
  List<int> get rows => throw UnimplementedError();
  List<RowGroup> get groups => throw UnimplementedError();
  int get queryComputations => throw UnimplementedError();
  Future<SaveResult> commitRow(int row, List<String> values) =>
      throw UnimplementedError();
  bool get canUndo => throw UnimplementedError();
  Future<SaveResult> undo() => throw UnimplementedError();
  bool get hasConflict => throw UnimplementedError();
  void clearConflict() => throw UnimplementedError();
  bool get busy => throw UnimplementedError();
}
