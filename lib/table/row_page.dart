import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tylog_core/table.dart';

import '../widgets/app_icons.dart';
import '../widgets/constants.dart';
import '../widgets/snack.dart';

const _newValueItem = '\u0000new';

class TableRowPage extends StatefulWidget {
  const TableRowPage({
    super.key,
    required this.data,
    required this.order,
    required this.position,
    this.listColumns,
    this.editing = false,
    this.onSave,
    this.isNew = false,
  });

  final TableData data;
  final List<int> order;
  final int position;
  final List<String>? listColumns;
  final bool editing;
  final bool isNew;
  final Future<SaveResult> Function(TableChanges changes)? onSave;

  @override
  State<TableRowPage> createState() => _TableRowPageState();
}

class _TableRowPageState extends State<TableRowPage> {
  late int _position = widget.position;
  late List<String> _original = List.of(
    widget.isNew
        ? List.filled(widget.data.columns.length, '')
        : widget.data.rows[widget.order[_position]],
  );
  late List<String> _draft = List.of(_original);
  bool _saving = false;
  bool _sourceChanged = false;

  String _value(int index) => index < _draft.length ? _draft[index] : '';

  void _change(int index, String value) {
    setState(() {
      while (_draft.length <= index) {
        _draft.add('');
      }
      _draft[index] = value;
    });
  }

  bool _changed(int index) =>
      _value(index) != (index < _original.length ? _original[index] : '');

  Future<bool> _save() async {
    if (_saving) return false;
    if (!List.generate(widget.data.columns.length, _changed).contains(true)) {
      return true;
    }
    _saving = true;
    SaveResult result;
    try {
      result = await widget.onSave!(
        widget.isNew
            ? TableChanges(added: [List.of(_draft)])
            : TableChanges(edited: {widget.order[_position]: List.of(_draft)}),
      );
    } catch (_) {
      result = SaveResult.failed;
    } finally {
      _saving = false;
    }
    if (!mounted) return false;
    if (result == SaveResult.readOnly) {
      _sourceChanged = true;
      return true;
    }
    if (result != SaveResult.saved) {
      showSnack(
        context,
        result == SaveResult.changedOnDisk
            ? 'Table changed on disk. Your edits have not been saved.'
            : 'Could not save row.',
      );
      return false;
    }
    _original = List.of(_draft);
    return true;
  }

  Future<void> _move(int offset) async {
    if (!await _save() || !mounted) return;
    if (_sourceChanged) {
      Navigator.of(context).pop();
      return;
    }
    setState(() {
      _position += offset;
      _original = List.of(widget.data.rows[widget.order[_position]]);
      _draft = List.of(_original);
    });
  }

  Future<String?> _newValue() async {
    var value = '';
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('New value'),
        content: TextField(
          autofocus: true,
          onChanged: (text) => value = text,
          decoration: const InputDecoration(border: kFieldBorder),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, value.trim()),
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  Widget _control(int i) {
    final column = widget.data.columns[i];
    final value = _value(i);
    final values = widget.data.rows
        .map((row) => i < row.length ? row[i] : '')
        .toList();
    switch (column.type) {
      case ColumnType.entity:
        return Text(value);
      case ColumnType.relation:
        return Text(parseRelation(value).name);
      case ColumnType.select:
        final options = <String>{
          ...column.options,
          if (value.isNotEmpty) value,
        };
        return DropdownButton<String>(
          value: value.isEmpty ? null : value,
          isExpanded: true,
          hint: const Text('Select'),
          items: [
            for (final option in options)
              DropdownMenuItem(value: option, child: Text(option)),
            const DropdownMenuItem(
              value: _newValueItem,
              child: Text('New value…'),
            ),
          ],
          onChanged: (selected) async {
            final next = selected == _newValueItem
                ? await _newValue()
                : selected;
            if (next != null && next.isNotEmpty && mounted) _change(i, next);
          },
        );
      case ColumnType.multiSelect:
        final selected = splitMultiSelect(value);
        return Wrap(
          spacing: kSpace8,
          children: [
            for (final option in selected)
              InputChip(
                label: Text(option),
                onDeleted: () => _change(
                  i,
                  joinMultiSelect(selected.where((v) => v != option).toList()),
                ),
              ),
            ActionChip(
              label: const Text('Add'),
              onPressed: () async {
                final available = column.options
                    .where((v) => !selected.contains(v))
                    .toList();
                final choice = await showDialog<String>(
                  context: context,
                  builder: (context) => SimpleDialog(
                    title: const Text('Add value'),
                    children: [
                      for (final option in available)
                        SimpleDialogOption(
                          onPressed: () => Navigator.pop(context, option),
                          child: Text(option),
                        ),
                      SimpleDialogOption(
                        onPressed: () => Navigator.pop(context, ''),
                        child: const Text('New value…'),
                      ),
                    ],
                  ),
                );
                if (!mounted || choice == null) return;
                final next = choice.isEmpty ? await _newValue() : choice;
                if (mounted &&
                    next != null &&
                    next.isNotEmpty &&
                    !selected.contains(next)) {
                  _change(i, joinMultiSelect([...selected, next]));
                }
              },
            ),
          ],
        );
      case ColumnType.date:
        final initial = parseTableDate(value) ?? DateTime.now();
        return TextButton(
          onPressed: () async {
            final date = await showDatePicker(
              context: context,
              initialDate: initial,
              firstDate: DateTime(1),
              lastDate: DateTime(9999),
            );
            if (date != null && mounted) {
              _change(i, formatTableDate(date, values));
            }
          },
          child: Text(value.isEmpty ? 'Choose date' : value),
        );
      case ColumnType.checkbox:
        final truth =
            value.toLowerCase() == 'yes' || value.toLowerCase() == 'true';
        String spelling(bool checked) {
          final candidates = checked ? ['yes', 'true'] : ['no', 'false'];
          final existing = values
              .where((v) => candidates.contains(v.toLowerCase()))
              .toList();
          if (existing.isNotEmpty) return existing.first;
          final usesBool = values.any(
            (v) => ['true', 'false'].contains(v.toLowerCase()),
          );
          return usesBool
              ? (checked ? 'true' : 'false')
              : (checked ? 'Yes' : 'No');
        }
        return Checkbox(
          value: truth,
          onChanged: (checked) => _change(i, spelling(checked ?? false)),
        );
      case ColumnType.text:
      case ColumnType.number:
      case ColumnType.email:
      case ColumnType.url:
        return TextFormField(
          key: ValueKey('${widget.isNew ? -1 : widget.order[_position]}-$i'),
          initialValue: value,
          decoration: const InputDecoration(border: kFieldBorder),
          maxLines: column.type == ColumnType.text ? null : 1,
          keyboardType: switch (column.type) {
            ColumnType.number => const TextInputType.numberWithOptions(
              decimal: true,
              signed: true,
            ),
            ColumnType.email => TextInputType.emailAddress,
            ColumnType.url => TextInputType.url,
            _ => TextInputType.multiline,
          },
          onChanged: (text) => _change(i, text),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final columns = widget.data.columns;
    String valueAt(int index) => columns[index].type == ColumnType.relation
        ? parseRelation(_value(index)).name
        : _value(index);
    final names = widget.listColumns ?? defaultListColumns(columns);
    final title = names
        .map((name) => columns.indexWhere((column) => column.name == name))
        .where((index) => index >= 0)
        .take(2)
        .map(valueAt)
        .join(' ');

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (!didPop && await _save() && context.mounted) {
          Navigator.of(context).pop(result);
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(title),
          actions: [
            if (widget.editing && !widget.isNew && widget.data.canDeleteRows)
              IconButton(
                key: const Key('row-delete'),
                tooltip: 'Delete row',
                icon: const Icon(AppIcons.delete),
                onPressed: () async {
                  final confirmed = await showDialog<bool>(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: const Text('Delete this row?'),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context, false),
                          child: const Text('Cancel'),
                        ),
                        FilledButton(
                          onPressed: () => Navigator.pop(context, true),
                          child: const Text('Delete'),
                        ),
                      ],
                    ),
                  );
                  if (confirmed != true || !context.mounted) return;
                  SaveResult result;
                  try {
                    result = await widget.onSave!(
                      TableChanges(deleted: {widget.order[_position]}),
                    );
                  } catch (_) {
                    result = SaveResult.failed;
                  }
                  if (!context.mounted) return;
                  if (result == SaveResult.saved ||
                      result == SaveResult.readOnly) {
                    Navigator.pop(context);
                  } else if (result != SaveResult.changedOnDisk) {
                    showSnack(context, 'Could not delete row.');
                  }
                },
              ),
            if (!widget.isNew)
              Semantics(
                key: const Key('row-prev'),
                container: true,
                enabled: _position > 0,
                child: IconButton(
                  tooltip: 'Previous',
                  icon: const Icon(Icons.chevron_left),
                  onPressed: _position == 0 ? null : () => _move(-1),
                ),
              ),
            if (!widget.isNew)
              IconButton(
                key: const Key('row-next'),
                tooltip: 'Next',
                icon: const Icon(Icons.chevron_right),
                onPressed: _position == widget.order.length - 1
                    ? null
                    : () => _move(1),
              ),
          ],
        ),
        body: ListView(
          children: [
            for (var i = 0; i < columns.length; i++)
              ListTile(
                key: Key('row-field-${columns[i].name}'),
                title: Row(
                  children: [
                    Expanded(child: Text(columns[i].name)),
                    if (widget.editing && _changed(i))
                      Icon(
                        AppIcons.edit,
                        key: Key('row-unsaved-${columns[i].name}'),
                        size: kIconInline,
                      ),
                  ],
                ),
                subtitle:
                    widget.editing && (widget.isNew || !columns[i].readOnly)
                    ? _control(i)
                    : valueAt(i).isEmpty
                    ? Text(
                        '—',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      )
                    : Text(valueAt(i)),
                onTap: widget.editing && (widget.isNew || !columns[i].readOnly)
                    ? null
                    : () async {
                        await Clipboard.setData(
                          ClipboardData(text: valueAt(i)),
                        );
                        if (!context.mounted) return;
                        showSnack(context, 'Copied');
                      },
              ),
          ],
        ),
      ),
    );
  }
}
