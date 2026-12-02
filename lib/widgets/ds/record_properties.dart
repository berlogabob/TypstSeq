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
    this.onCopy,
    this.onPickLink,
    this.fixedLinks,
  });

  final List<TableColumn> columns;
  final List<String> values;
  final void Function(int column, String text) onChanged;
  final String? lockedReason;
  final bool readOnly;
  final void Function(String url)? onOpenUrl;
  final bool includeFirst;
  final Iterable<String> Function(int column)? columnValues;

  /// Tapping a read-only value calls this with it (the peek of a file table).
  final void Function(String value)? onCopy;

  final Future<({String id, String title})?> Function(int column)? onPickLink;
  final Set<String> Function(int column)? fixedLinks;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (var index = includeFirst ? 0 : 1; index < columns.length; index++)
        // An empty link field stays when it can be filled through the picker.
        if (!hidesEmptyField(
              columns[index],
              index < values.length ? values[index] : '',
              readOnly:
                  readOnly || columns[index].readOnly || lockedReason != null,
            ) ||
            (onPickLink != null &&
                columns[index].type == ColumnType.entity &&
                !(readOnly || columns[index].readOnly || lockedReason != null)))
          PropertyField(
            column: columns[index],
            columnValues: columnValues?.call(index),
            onCopy: onCopy,
            value: index < values.length ? values[index] : '',
            onChanged: (text) => onChanged(index, text),
            readOnly:
                readOnly || columns[index].readOnly || lockedReason != null,
            lockedReason: lockedReason,
            onPickLink: onPickLink == null ? null : () => onPickLink!(index),
            fixedLinks: fixedLinks?.call(index) ?? const {},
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
