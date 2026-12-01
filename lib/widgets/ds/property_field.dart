import 'package:material_ui/material_ui.dart';
import 'package:tylog_core/table.dart';

import '../app_icons.dart';
import '../constants.dart';
import 'field_type_icons.dart';
import 'property_pill.dart';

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
    this.showLock = true,
    this.onOpen,
    this.columnValues,
    this.onCopy,
  });

  final TableColumn column;
  final String value;
  final ValueChanged<String>? onChanged;
  final bool readOnly;
  final String? lockedReason;
  final bool interactive;

  /// False when a parent already shows one lock, as a locked record card does.
  final bool showLock;
  final VoidCallback? onOpen;
  final Iterable<String>? columnValues;

  /// Makes a value that cannot be edited tappable; called with that value.
  final void Function(String value)? onCopy;

  @override
  State<PropertyField> createState() => _PropertyFieldState();
}

/// An empty field that cannot be edited (machine-owned, locked, or a relation
/// that is read-only for now) has nothing to show or to add.
bool hidesEmptyField(
  TableColumn column,
  String value, {
  required bool readOnly,
}) =>
    value.trim().isEmpty &&
    (readOnly ||
        column.type == ColumnType.entity ||
        column.type == ColumnType.relation);

String _stripLink(String v) =>
    v.startsWith('[[') && v.endsWith(']]') ? v.substring(2, v.length - 2) : v;

/// The spelling a checkbox column already uses for [checked], else `Yes`/`No`.
String _spelling(Iterable<String> values, bool checked) {
  final candidates = checked ? ['yes', 'true'] : ['no', 'false'];
  for (final v in values) {
    if (candidates.contains(v.toLowerCase())) return v;
  }
  final usesBool = values.any(
    (v) => ['true', 'false'].contains(v.toLowerCase()),
  );
  return usesBool ? (checked ? 'true' : 'false') : (checked ? 'Yes' : 'No');
}

class _PropertyFieldState extends State<PropertyField> {
  late String _value = widget.value;
  final _controller = TextEditingController();
  final _focus = FocusNode();
  final _valueKey = GlobalKey();
  bool _editing = false;

  bool get _editable =>
      !widget.readOnly &&
      widget.interactive &&
      widget.onChanged != null &&
      widget.column.type != ColumnType.entity &&
      widget.column.type != ColumnType.relation;

  @override
  void initState() {
    super.initState();
    _focus.addListener(_onFocusChange);
  }

  @override
  void didUpdateWidget(PropertyField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != oldWidget.value || widget.column != oldWidget.column) {
      _value = widget.value;
    }
    if (!_editable) _editing = false;
  }

  @override
  void dispose() {
    _focus.removeListener(_onFocusChange);
    _focus.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _onFocusChange() {
    if (!_focus.hasFocus && _editing) _commitText();
  }

  void _change(String value) {
    if (value == _value) return;
    setState(() => _value = value);
    widget.onChanged?.call(value);
  }

  void _commitText() {
    if (!_editing) return;
    final value = _controller.text;
    setState(() => _editing = false);
    _change(value);
  }

  Future<String?> _newValue() {
    var value = '';
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('New value'),
        content: TextField(
          autofocus: true,
          decoration: const InputDecoration(border: kFieldBorder),
          onChanged: (text) => value = text,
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

  Future<void> _selectValue() async {
    // The menu opens at the value, not over the field names at the left edge.
    final box =
        (_valueKey.currentContext ?? context).findRenderObject()! as RenderBox;
    final overlay =
        Overlay.of(context).context.findRenderObject()! as RenderBox;
    final position = RelativeRect.fromRect(
      Rect.fromPoints(
        box.localToGlobal(Offset.zero, ancestor: overlay),
        box.localToGlobal(box.size.bottomRight(Offset.zero), ancestor: overlay),
      ),
      Offset.zero & overlay.size,
    );
    final choice = await showMenu<int>(
      context: context,
      position: position,
      items: [
        for (var i = 0; i < widget.column.options.length; i++)
          PopupMenuItem(value: i, child: Text(widget.column.options[i])),
        PopupMenuItem(
          value: widget.column.options.length,
          child: const Text('New value…'),
        ),
      ],
    );
    if (!mounted || choice == null) return;
    final value = choice == widget.column.options.length
        ? await _newValue()
        : widget.column.options[choice];
    if (!mounted || value == null || value.isEmpty || !_editable) return;
    if (widget.column.type == ColumnType.multiSelect) {
      final selected = splitMultiSelect(_value);
      if (selected.contains(value)) {
        selected.remove(value);
      } else {
        selected.add(value);
      }
      _change(joinMultiSelect(selected));
    } else {
      _change(value);
    }
  }

  Future<void> _activate() async {
    switch (widget.column.type) {
      case ColumnType.text:
      case ColumnType.number:
      case ColumnType.email:
      case ColumnType.url:
        _controller.text = _value;
        setState(() => _editing = true);
      case ColumnType.date:
        final date = await showDatePicker(
          context: context,
          initialDate: parseTableDate(_value) ?? DateTime.now(),
          firstDate: DateTime(1),
          lastDate: DateTime(9999),
        );
        if (mounted && date != null && _editable) {
          final others = widget.columnValues;
          _change(
            others == null
                ? date.toIso8601String().substring(0, 10)
                : formatTableDate(date, others.toList()),
          );
        }
      case ColumnType.select:
      case ColumnType.multiSelect:
        await _selectValue();
      case ColumnType.checkbox:
      case ColumnType.entity:
      case ColumnType.relation:
        break;
    }
  }

  Widget _valueWidget(ThemeData theme) {
    final type = widget.column.type;
    if (_editing) {
      return TextField(
        key: const Key('property-edit'),
        controller: _controller,
        focusNode: _focus,
        autofocus: true,
        keyboardType: switch (type) {
          ColumnType.number => const TextInputType.numberWithOptions(
            decimal: true,
            signed: true,
          ),
          ColumnType.email => TextInputType.emailAddress,
          ColumnType.url => TextInputType.url,
          _ => TextInputType.text,
        },
        textInputAction: TextInputAction.done,
        decoration: InputDecoration(
          border: kFieldBorder,
          labelText: widget.column.title,
        ),
        onSubmitted: (_) => _commitText(),
      );
    }
    if (type == ColumnType.checkbox) {
      final lower = _value.toLowerCase();
      final checked = lower == 'true' || lower == 'yes';
      return Align(
        alignment: Alignment.centerLeft,
        child: Checkbox(
          value: checked,
          onChanged: !_editable
              ? null
              : (next) {
                  final on = next == true;
                  final others = widget.columnValues;
                  if (others != null) {
                    _change(_spelling(others, on));
                    return;
                  }
                  final pair = switch (_value) {
                    'yes' || 'no' => ('yes', 'no'),
                    'Yes' || 'No' => ('Yes', 'No'),
                    _ => ('true', 'false'),
                  };
                  _change(on ? pair.$1 : pair.$2);
                },
        ),
      );
    }
    if (_value.isEmpty && !widget.readOnly && type != ColumnType.entity) {
      return Text(
        '+ add',
        key: const Key('property-add'),
        style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
      );
    }
    if (type == ColumnType.select ||
        type == ColumnType.multiSelect ||
        type == ColumnType.entity ||
        type == ColumnType.relation) {
      final values = type == ColumnType.select
          ? [_value]
          : splitMultiSelect(_value);
      return Wrap(
        spacing: kSpace4,
        runSpacing: kSpace4,
        children: [
          for (final value in values.where((value) => value.isNotEmpty))
            PropertyPill(
              type == ColumnType.entity ? _stripLink(value) : value,
              tone: type == ColumnType.select || type == ColumnType.multiSelect
                  ? PropertyPillTone.tertiary
                  : PropertyPillTone.neutral,
            ),
        ],
      );
    }
    return Text(
      _value,
      style: type == ColumnType.email || type == ColumnType.url
          ? TextStyle(color: theme.colorScheme.primary)
          : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Widget value = _valueWidget(theme);
    if (!_editable && widget.onCopy != null && _value.isNotEmpty) {
      value = InkWell(
        onTap: () => widget.onCopy!(_value),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: kMinTapTarget),
          child: Align(
            alignment: Alignment.centerLeft,
            heightFactor: 1,
            child: value,
          ),
        ),
      );
    }
    if (_editable && !_editing && widget.column.type != ColumnType.checkbox) {
      value = InkWell(
        onTap: _activate,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: kMinTapTarget),
          child: Align(
            alignment: Alignment.centerLeft,
            heightFactor: 1,
            child: value,
          ),
        ),
      );
    }
    Widget row = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: kMinTapTarget),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: kSpace4),
        child: Row(
          children: [
            Icon(
              fieldTypeIcon(
                widget.column.type,
                // Only machine-owned fields and locked records get a lock; Title,
                // Part of and Tags are merely read-only for now.
                locked:
                    widget.showLock &&
                    widget.readOnly &&
                    (widget.column.managed || widget.lockedReason != null),
              ),
              size: kIconSmall,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: kSpace4),
            Expanded(
              flex: 2,
              child: Text(
                widget.column.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            Expanded(key: _valueKey, flex: 3, child: value),
            if (widget.onOpen != null &&
                (widget.column.type == ColumnType.url ||
                    widget.column.type == ColumnType.email) &&
                _value.isNotEmpty)
              IconButton(
                key: Key('property-open-${widget.column.name}'),
                tooltip: 'Open link',
                constraints: const BoxConstraints.tightFor(
                  width: kMinTapTarget,
                  height: kMinTapTarget,
                ),
                icon: const Icon(AppIcons.link),
                onPressed: widget.onOpen,
              ),
          ],
        ),
      ),
    );
    if (widget.readOnly && widget.lockedReason != null) {
      row = Tooltip(message: widget.lockedReason!, child: row);
    }
    return row;
  }
}
