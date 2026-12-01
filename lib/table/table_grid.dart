import 'package:material_ui/material_ui.dart';
import 'package:two_dimensional_scrollables/two_dimensional_scrollables.dart';
import 'package:tylog_core/table.dart';

import '../widgets/constants.dart';

class TableGrid extends StatelessWidget {
  const TableGrid({
    super.key,
    required this.data,
    required this.order,
    this.onCellTap,
    this.onHeaderLongPress,
    this.rowLines = 1,
  });

  final TableData data;
  final List<int> order;
  final void Function(int row, int column)? onCellTap;
  final void Function(int column)? onHeaderLongPress;
  final int rowLines;

  @override
  Widget build(BuildContext context) {
    if (data.columns.isEmpty) return const SizedBox.shrink();

    final style = DefaultTextStyle.of(context).style;
    final headerStyle = style.copyWith(fontWeight: FontWeight.bold);
    double width(String text, TextStyle textStyle) {
      final painter = TextPainter(
        text: TextSpan(text: text, style: textStyle),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
        maxLines: 1,
      )..layout();
      final result = painter.width;
      painter.dispose();
      return result;
    }

    final widths = List<double>.generate(data.columns.length, (column) {
      var maxWidth = width(data.columns[column].name, headerStyle);
      for (final index in order) {
        final row = data.rows[index];
        if (column < row.length) {
          final cellWidth = width(row[column], style);
          if (cellWidth > maxWidth) maxWidth = cellWidth;
        }
      }
      return (maxWidth + 24).clamp(96.0, 280.0);
    });

    return TableView.builder(
      // TableView.builder does not yet expose scrollCacheExtent.
      // ignore: deprecated_member_use
      cacheExtent: 560,
      pinnedRowCount: 1,
      pinnedColumnCount: 1,
      columnCount: data.columns.length,
      rowCount: order.length + 1,
      columnBuilder: (column) =>
          TableSpan(extent: FixedTableSpanExtent(widths[column])),
      rowBuilder: (_) => const TableSpan(extent: FixedTableSpanExtent(48)),
      cellBuilder: (context, vicinity) {
        final column = vicinity.column;
        final header = vicinity.row == 0;
        final rowIndex = header ? null : order[vicinity.row - 1];
        final row = rowIndex == null ? null : data.rows[rowIndex];
        final value = header
            ? data.columns[column].name
            : column < row!.length
            ? row[column]
            : '';
        return TableViewCell(
          child: InkWell(
            key: header
                ? Key('grid-header-${data.columns[column].name}')
                : Key('grid-cell-$rowIndex-$column'),
            onTap: header || onCellTap == null
                ? null
                : () => onCellTap!(rowIndex!, column),
            onLongPress: header && onHeaderLongPress != null
                ? () => onHeaderLongPress!(column)
                : null,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: kSpace12),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  value,
                  style: header ? headerStyle : style,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
