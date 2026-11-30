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

  factory TableSettings.fromJson(Object? json) {
    if (json is! Map || json['version'] != 1) return const TableSettings();

    try {
      final typeNames = ColumnType.values.asNameMap();
      final rawTypes = json['types'];
      final types = <String, ColumnType>{};
      if (rawTypes is Map) {
        for (final entry in rawTypes.entries) {
          final type = typeNames[entry.value];
          if (entry.key is String && type != null) {
            types[entry.key as String] = type;
          }
        }
      }
      return TableSettings(
        types: types,
        options: _stringListMap(json['options']),
        listColumns: _stringList(json['listColumns']),
        sortColumn: json['sortColumn'] is String
            ? json['sortColumn'] as String
            : null,
        sortAscending: json['sortAscending'] is bool
            ? json['sortAscending'] as bool
            : true,
        filters: _stringListMap(json['filters']),
      );
    } catch (_) {
      return const TableSettings();
    }
  }

  Map<String, Object?> toJson() => {
    'version': 1,
    if (types.isNotEmpty)
      'types': types.map((key, value) => MapEntry(key, value.name)),
    if (options.isNotEmpty) 'options': options,
    if (listColumns.isNotEmpty) 'listColumns': listColumns,
    if (sortColumn != null && sortColumn!.isNotEmpty) 'sortColumn': sortColumn,
    if (!sortAscending) 'sortAscending': sortAscending,
    if (filters.isNotEmpty) 'filters': filters,
  };

  TableSettings copyWith({
    Map<String, ColumnType>? types,
    Map<String, List<String>>? options,
    List<String>? listColumns,
    String? sortColumn,
    bool? sortAscending,
    Map<String, List<String>>? filters,
  }) =>
      TableSettings(
        types: types ?? this.types,
        options: options ?? this.options,
        listColumns: listColumns ?? this.listColumns,
        sortColumn: sortColumn ?? this.sortColumn,
        sortAscending: sortAscending ?? this.sortAscending,
        filters: filters ?? this.filters,
      );

  static String sidecarPath(String csvPath) => '$csvPath.table.json';
}

List<String> _stringList(Object? value) => value is List
    ? value.whereType<String>().toList()
    : const [];

Map<String, List<String>> _stringListMap(Object? value) {
  if (value is! Map) return const {};
  return {
    for (final entry in value.entries)
      if (entry.key is String && entry.value is List)
        entry.key as String: _stringList(entry.value),
  };
}
