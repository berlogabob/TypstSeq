import 'package:material_ui/material_ui.dart';
import 'package:tylog_core/table.dart';

class TableRowPage extends StatefulWidget {
  const TableRowPage({
    super.key,
    required this.data,
    required this.order,
    required this.position,
    this.editing = false,
    this.onSave,
  });

  final TableData data;
  final List<int> order;
  final int position;
  final bool editing;
  final Future<SaveResult> Function(TableChanges changes)? onSave;

  @override
  State<TableRowPage> createState() => _TableRowPageState();
}

class _TableRowPageState extends State<TableRowPage> {
  @override
  Widget build(BuildContext context) => throw UnimplementedError();
}
