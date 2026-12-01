import 'package:material_ui/material_ui.dart';
import 'package:tylog_core/table.dart';

import 'property_field.dart';

/// Displays the editable properties of a table record, excluding its title.
class RecordProperties extends StatelessWidget {
  const RecordProperties({
    super.key,
    required this.columns,
    required this.values,
    required this.onChanged,
    this.lockedReason,
    this.readOnly = false,
    this.onOpenUrl,
    this.includeFirst = false,
    this.columnValues,
  });

  final List<TableColumn> columns;
  final List<String> values;
  final void Function(int column, String text) onChanged;
  final String? lockedReason;
  final bool readOnly;
  final void Function(String url)? onOpenUrl;
  final bool includeFirst;
  final Iterable<String> Function(int column)? columnValues;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (var index = 1; index < columns.length; index++)
        PropertyField(
          column: columns[index],
          value: index < values.length ? values[index] : '',
          onChanged: (text) => onChanged(index, text),
          readOnly: readOnly || columns[index].readOnly || lockedReason != null,
          lockedReason: lockedReason,
          onOpen: onOpenUrl == null
              ? null
              : () {
                  final value = index < values.length ? values[index] : '';
                  onOpenUrl!(
                    columns[index].type == ColumnType.email
                        ? 'mailto:$value'
                        : value,
                  );
                },
        ),
    ],
  );
}
