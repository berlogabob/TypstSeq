import 'package:material_ui/material_ui.dart';
import 'package:tylog_core/table.dart';

/// A flat card showing a record title and its fields.
class RecordCard extends StatelessWidget {
  const RecordCard({
    super.key,
    required this.title,
    required this.fields,
    this.locked = false,
    this.selected = false,
    this.onTap,
    this.onLongPress,
  });

  final String title;
  final List<({TableColumn column, String value})> fields;
  final bool locked;
  final bool selected;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) => throw UnimplementedError();
}
