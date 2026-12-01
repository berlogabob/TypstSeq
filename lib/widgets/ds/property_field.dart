import 'package:material_ui/material_ui.dart';
import 'package:tylog_core/table.dart';

/// A typed editor row for displaying and editing one table property.
class PropertyField extends StatefulWidget {
  const PropertyField({
    super.key,
    required this.column,
    required this.value,
    this.onChanged,
    this.readOnly = false,
    this.lockedReason,
    this.interactive = true,
  });

  final TableColumn column;
  final String value;
  final ValueChanged<String>? onChanged;
  final bool readOnly;
  final String? lockedReason;
  final bool interactive;

  @override
  State<PropertyField> createState() => _PropertyFieldState();
}

class _PropertyFieldState extends State<PropertyField> {
  @override
  Widget build(BuildContext context) => throw UnimplementedError();
}
