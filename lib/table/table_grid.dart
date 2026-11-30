import 'package:material_ui/material_ui.dart';
import 'package:tylog_core/table.dart';

class TableGrid extends StatelessWidget {
  const TableGrid({
    super.key,
    required this.data,
    required this.order,
    this.onCellTap,
    this.onHeaderLongPress,
  });

  final TableData data;
  final List<int> order;
  final void Function(int row, int column)? onCellTap;
  final void Function(int column)? onHeaderLongPress;

  @override
  Widget build(BuildContext context) => throw UnimplementedError();
}
