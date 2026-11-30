import 'column_types.dart';

class TableSettings {
  const TableSettings({
    this.types = const {},
    this.options = const {},
    this.listColumns = const [],
    this.sortColumn,
    this.sortAscending = true,
    this.filters = const {},
  });

  final Map<String, ColumnType> types;
  final Map<String, List<String>> options;
  final List<String> listColumns;
  final String? sortColumn;
  final bool sortAscending;
  final Map<String, List<String>> filters;

  factory TableSettings.fromJson(Object? json) => throw UnimplementedError();

  Map<String, Object?> toJson() => throw UnimplementedError();

  TableSettings copyWith({
    Map<String, ColumnType>? types,
    Map<String, List<String>>? options,
    List<String>? listColumns,
    String? sortColumn,
    bool? sortAscending,
    Map<String, List<String>>? filters,
  }) =>
      throw UnimplementedError();

  static String sidecarPath(String csvPath) => throw UnimplementedError();
}
