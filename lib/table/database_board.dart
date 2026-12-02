import 'package:material_ui/material_ui.dart';
import 'package:tylog_core/table.dart';

/// The records of a database as columns: one per group of the view's group
/// field, in the given order.
class DatabaseBoard extends StatelessWidget {
  const DatabaseBoard({
    super.key,
    required this.data,
    required this.groups,
    required this.fields,
    required this.onOpen,
    this.onChooseGroup,
  });

  final TableData data;

  /// One column per group; null when the view has no group field.
  final List<RowGroup>? groups;

  /// The fields a card shows under its title (the first column is the title).
  final List<TableColumn> fields;

  /// A tap on the card of this row.
  final ValueChanged<int> onOpen;

  /// Opens the choice of a group field: the button of the empty state.
  final VoidCallback? onChooseGroup;

  @override
  Widget build(BuildContext context) => throw UnimplementedError();
}
