import 'package:material_ui/material_ui.dart';
import 'package:tylog_core/table.dart';

class TableScreen extends StatefulWidget {
  const TableScreen({
    super.key,
    required this.source,
    this.initialGrid = false,
  });

  final TableSource source;
  final bool initialGrid;

  @override
  State<TableScreen> createState() => _TableScreenState();
}

class _TableScreenState extends State<TableScreen> {
  @override
  Widget build(BuildContext context) => throw UnimplementedError();
}
