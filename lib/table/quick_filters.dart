import 'package:tylog_core/table.dart';

/// One automatic chip above the records.
class QuickFilter {
  const QuickFilter.recent(this.count) : field = null, label = 'Recent';
  const QuickFilter.noField(this.field, this.label, this.count);

  /// The column name of a `No <field>` chip; null for `Recent`.
  final String? field;

  /// What the chip shows before its count: `Recent`, or `No organization`.
  final String label;
  final int count;
}

/// The chips for [data]: "Recent" first when at least one row changed in the
/// last 7 days before [now], then `No <field>` chips in column order.
List<QuickFilter> quickFilters(TableData data, DateTime now) =>
    throw UnimplementedError();

/// The rows of [data] that [filter] keeps.
List<int> quickFilterRows(TableData data, QuickFilter filter, DateTime now) =>
    throw UnimplementedError();
