import 'package:material_ui/material_ui.dart';
import 'package:tylog_core/tylog_core.dart';

/// Opens the dialog used to add a field to a database kind.
Future<void> showAddFieldDialog(
  BuildContext context, {
  required String kind,
  required Future<AddFieldStatus> Function({
    required String key,
    required String type,
    String? label,
    List<String> options,
    bool multiple,
    String? range,
  }) onAdd,
}) async {
  throw UnimplementedError();
}
