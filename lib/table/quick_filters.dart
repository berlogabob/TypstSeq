import 'package:tylog_core/table.dart';

/// One automatic chip above the records.
class QuickFilter {
  const QuickFilter.recent(this.count) : field = null, label = 'Recent';
  const QuickFilter.noField(this.field, this.label, this.count);

  /// The column name of a `No <field>` chip; null for `Recent`.
  final String? field;

  String get id => throw UnimplementedError();

  /// What the chip shows before its count: `Recent`, or `No organization`.
  final String label;
  final int count;
}

Set<String> hiddenQuickFilters(DatabaseViews views) =>
    throw UnimplementedError();

DatabaseViews withHiddenQuickFilters(
  DatabaseViews views,
  Set<String> hidden,
) =>
    throw UnimplementedError();

List<QuickFilter> visibleQuickFilters(
  List<QuickFilter> all,
  Set<String> hidden,
) =>
    throw UnimplementedError();

/// The chips for [data]: "Recent" first when at least one row changed in the
/// last 7 days before [now], then `No <field>` chips in column order.
List<QuickFilter> quickFilters(TableData data, DateTime now) {
  final filters = <QuickFilter>[];
  final recentCount = quickFilterRows(
    data,
    const QuickFilter.recent(0),
    now,
  ).length;
  if (recentCount > 0) filters.add(QuickFilter.recent(recentCount));

  var fieldCount = 0;
  for (final column in data.columns.skip(1)) {
    if (column.readOnly || column.type == ColumnType.checkbox) continue;
    final label = 'No ${column.title.toLowerCase()}';
    final filter = QuickFilter.noField(column.name, label, 0);
    final count = quickFilterRows(data, filter, now).length;
    if (count == 0 || count == data.rows.length) continue;
    filters.add(QuickFilter.noField(column.name, label, count));
    if (++fieldCount == 4) break;
  }
  return filters;
}

/// The rows of [data] that [filter] keeps.
List<int> quickFilterRows(TableData data, QuickFilter filter, DateTime now) {
  final field = filter.field;
  final column = field == null
      ? -1
      : data.columns.indexWhere((column) => column.name == field);
  if (field != null && column == -1) return [];

  final cutoff = now.subtract(const Duration(days: 7)).millisecondsSinceEpoch;
  final latest = now.millisecondsSinceEpoch;
  return [
    for (var i = 0; i < data.rows.length; i++)
      if (field == null
          ? i < data.rowModified.length &&
                data.rowModified[i] != null &&
                data.rowModified[i]! >= cutoff &&
                data.rowModified[i]! <= latest
          : column >= data.rows[i].length ||
                data.rows[i][column].trim().isEmpty)
        i,
  ];
}
