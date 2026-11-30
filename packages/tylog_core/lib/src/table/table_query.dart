import 'column_types.dart';
import 'table_data.dart';

String _fold(String text) {
  const accented = 'áàâãäçéêèíóôõúüñ';
  const plain = 'aaaaaceeeiooouun';
  return text.toLowerCase().split('').map((character) {
    final index = accented.indexOf(character);
    return index < 0 ? character : plain[index];
  }).join();
}

List<int> visibleRows(
  TableData data, {
  String query = '',
  Map<String, List<String>> filters = const {},
  String? sortColumn,
  bool ascending = true,
}) {
  final words = _fold(query).split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
  final indexedFilters = <int, List<String>>{};
  for (final entry in filters.entries) {
    final index = data.columns.indexWhere((column) => column.name == entry.key);
    if (index >= 0 && entry.value.isNotEmpty) {
      indexedFilters[index] = entry.value;
    }
  }

  final result = <int>[];
  for (var i = 0; i < data.rows.length; i++) {
    final row = data.rows[i];
    final text = _fold(row.join(' '));
    if (!words.every(text.contains)) continue;
    if (!indexedFilters.entries.every((entry) {
      final value = row[entry.key];
      final values = data.columns[entry.key].type == ColumnType.multiSelect
          ? splitMultiSelect(value)
          : [value];
      return entry.value.any(values.contains);
    })) {
      continue;
    }
    result.add(i);
  }

  final sortIndex = data.columns.indexWhere(
    (column) => column.name == sortColumn,
  );
  if (sortIndex >= 0) {
    result.sort((a, b) {
      final left = data.rows[a][sortIndex];
      final right = data.rows[b][sortIndex];
      final comparison = compareCells(
        left,
        right,
        data.columns[sortIndex].type,
      );
      if (comparison == 0) return a.compareTo(b);
      if (left.isEmpty || right.isEmpty || ascending) return comparison;
      return -comparison;
    });
  }
  return result;
}

String rowsToTsv(List<String> header, List<List<String>> rows) {
  String cell(String value) => value.contains(RegExp(r'[\t\r\n"]'))
      ? '"${value.replaceAll('"', '""')}"'
      : value;
  return [header, ...rows].map((row) => row.map(cell).join('\t')).join('\n');
}
