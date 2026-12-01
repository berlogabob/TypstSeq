import 'package:tylog_core/table.dart';

List<FilterOp> filterOpsFor(ColumnType type) => throw UnimplementedError();

String filterOpLabel(FilterOp op) => throw UnimplementedError();

bool filterOpNeedsValue(FilterOp op) => throw UnimplementedError();

String describeCondition(FilterCondition condition, TableData data) =>
    throw UnimplementedError();

List<FilterCondition> conditionsOf(RowFilter? filter) =>
    throw UnimplementedError();

bool isEditableFilter(RowFilter? filter) => throw UnimplementedError();

RowFilter? filterFrom(List<FilterCondition> conditions) =>
    throw UnimplementedError();

String describeSort(List<SortKey> sort, TableData data) =>
    throw UnimplementedError();
