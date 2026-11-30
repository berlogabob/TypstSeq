import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tylog_core/table.dart';

class TableRowPage extends StatefulWidget {
  const TableRowPage({
    super.key,
    required this.data,
    required this.order,
    required this.position,
    this.listColumns,
    this.editing = false,
    this.onSave,
  });

  final TableData data;
  final List<int> order;
  final int position;
  final List<String>? listColumns;
  final bool editing;
  final Future<SaveResult> Function(TableChanges changes)? onSave;

  @override
  State<TableRowPage> createState() => _TableRowPageState();
}

class _TableRowPageState extends State<TableRowPage> {
  late int _position = widget.position;

  @override
  Widget build(BuildContext context) {
    final row = widget.data.rows[widget.order[_position]];
    final columns = widget.data.columns;
    String valueAt(int index) {
      final value = index < row.length ? row[index] : '';
      return columns[index].type == ColumnType.relation
          ? parseRelation(value).name
          : value;
    }

    final names = widget.listColumns ?? defaultListColumns(columns);
    final title = names
        .map((name) => columns.indexWhere((column) => column.name == name))
        .where((index) => index >= 0)
        .take(2)
        .map(valueAt)
        .join(' ');

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          Semantics(
            key: const Key('row-prev'),
            container: true,
            enabled: _position > 0,
            child: IconButton(
              tooltip: 'Previous',
              icon: const Icon(Icons.chevron_left),
              onPressed: _position == 0
                  ? null
                  : () => setState(() => _position--),
            ),
          ),
          IconButton(
            key: const Key('row-next'),
            tooltip: 'Next',
            icon: const Icon(Icons.chevron_right),
            onPressed: _position == widget.order.length - 1
                ? null
                : () => setState(() => _position++),
          ),
        ],
      ),
      body: ListView(
        children: [
          for (var i = 0; i < columns.length; i++)
            ListTile(
              key: Key('row-field-${columns[i].name}'),
              title: Text(columns[i].name),
              subtitle: Text(valueAt(i)),
              onTap: () async {
                await Clipboard.setData(ClipboardData(text: valueAt(i)));
                if (!context.mounted) return;
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(const SnackBar(content: Text('Copied')));
              },
            ),
        ],
      ),
    );
  }
}
