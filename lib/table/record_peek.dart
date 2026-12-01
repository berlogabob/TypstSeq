import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tylog_core/table.dart';

import '../widgets/app_icons.dart';
import '../widgets/constants.dart';
import '../widgets/dialogs.dart';
import '../widgets/ds/app_sheet.dart';
import '../widgets/ds/record_properties.dart';
import '../widgets/snack.dart';
import 'database_controller.dart';

Future<void> showRecordPeek(
  BuildContext context, {
  required DatabaseController controller,
  int row = -1,
  bool isNew = false,
  void Function(String path)? onOpenPath,
  void Function(String url)? onOpenUrl,
}) async {
  _PeekState? peek;
  final path =
      await showAppSheet<String>(
        context,
        isScrollControlled: true,
        // Lifts the sheet above the keyboard, so the edited field stays in
        // sight (it was hidden behind it on a phone).
        builder: (sheet) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(sheet).bottom,
          ),
          child: _Peek(
            controller: controller,
            row: isNew ? -1 : row,
            snackContext: context,
            onOpenUrl: onOpenUrl,
            onReady: (state) => peek = state,
          ),
        ),
      ).whenComplete(() async {
        await peek?._commitOnClose();
      });
  if (path != null) onOpenPath?.call(path);
}

String lockReasonText(String code) => switch (code) {
  'ext' => 'Imported file',
  'pack' => 'Installed pack',
  'openlabtwin' => 'Lab record',
  _ => 'Read-only',
};

class _Peek extends StatefulWidget {
  const _Peek({
    required this.controller,
    required this.row,
    required this.snackContext,
    required this.onReady,
    this.onOpenUrl,
  });

  final DatabaseController controller;
  final int row;
  final BuildContext snackContext;
  final void Function(_PeekState) onReady;
  final void Function(String url)? onOpenUrl;

  @override
  State<_Peek> createState() => _PeekState();
}

class _PeekState extends State<_Peek> {
  late int _row;
  late int _loadedRow;
  late List<String> _draft;
  late List<String> _loaded; // values as opened or last saved
  late final TableData
  _opened; // a reload makes the controller's data another instance
  bool _closingCommitted = false;
  bool _busy = false;
  Future<void>? _pendingCommit;

  @override
  void initState() {
    super.initState();
    _row = widget.controller.rows.indexOf(widget.row);
    _loadedRow = widget.row;
    final data = _opened = widget.controller.data!;
    // A negative row is a new, empty draft that is added on close.
    _draft = _loadedRow < 0
        ? List.filled(data.columns.length, '')
        : List.of(data.rows[_loadedRow]);
    _loaded = List.of(_draft);
    widget.onReady(this);
  }

  Future<void> _commit() {
    final pending = _pendingCommit;
    if (pending != null) return pending;
    final future = _save();
    _pendingCommit = future;
    return future.whenComplete(() => _pendingCommit = null);
  }

  /// Unfocusing hands the focused field's text over in a microtask.
  Future<void> _unfocus() async {
    FocusManager.instance.primaryFocus?.unfocus();
    await Future<void>.microtask(() {});
  }

  bool get _stale => !identical(widget.controller.data, _opened);

  Future<void> _save() async {
    final controller = widget.controller;
    final data = controller.data!;
    if (_stale) return;
    final sent = List<String>.of(_draft);
    if (data.readOnly || (_loadedRow >= 0 && data.isLocked(_loadedRow))) return;
    if (_loadedRow < 0) {
      if (sent.every((v) => v.isEmpty)) return;
      final added = await controller.addRow(sent);
      if (added == SaveResult.saved) {
        _loadedRow = controller.data!.rows.length - 1;
        _loaded = sent;
      }
      if (!widget.snackContext.mounted) return;
      ScaffoldMessenger.of(widget.snackContext).clearSnackBars();
      switch (added) {
        case SaveResult.saved:
          showSnack(
            widget.snackContext,
            'Row added',
            bottomInset: kSnackAboveFab,
          );
        case SaveResult.failed:
          showSnack(
            widget.snackContext,
            'Could not save.',
            bottomInset: kSnackAboveFab,
          );
        case SaveResult.changedOnDisk || SaveResult.readOnly:
          break;
      }
      return;
    }
    final original = _loaded;
    final count = List.generate(
      _draft.length,
      (i) => i,
    ).where((i) => i >= original.length || sent[i] != original[i]).length;
    if (count == 0 && sent.length == original.length) return;
    final result = await controller.commitRow(_loadedRow, sent);
    if (result == SaveResult.saved) _loaded = sent;
    if (!widget.snackContext.mounted) return;
    // A new message replaces the old one instead of queueing behind it.
    ScaffoldMessenger.of(widget.snackContext).clearSnackBars();
    switch (result) {
      case SaveResult.saved:
        showSnack(
          widget.snackContext,
          'Saved $count ${count == 1 ? 'change' : 'changes'}',
          action: SnackBarAction(label: 'Undo', onPressed: controller.undo),
          persist: false,
          duration: const Duration(seconds: 6),
          bottomInset: kSnackAboveFab,
        );
      case SaveResult.failed:
        showSnack(
          widget.snackContext,
          'Could not save.',
          bottomInset: kSnackAboveFab,
        );
      // The screen's conflict dialog reports a refused save.
      case SaveResult.changedOnDisk || SaveResult.readOnly:
        break;
    }
  }

  Future<void> _commitOnClose() async {
    if (!_closingCommitted) {
      await _unfocus();
      await _commit();
    }
  }

  Future<void> _delete() async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete row?',
      message: 'The row is removed from the file.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    final result = await widget.controller.deleteRow(_loadedRow);
    if (!mounted) return;
    if (result == SaveResult.saved) {
      _closingCommitted = true;
      Navigator.of(context).pop();
    } else if (result != SaveResult.changedOnDisk &&
        widget.snackContext.mounted) {
      showSnack(
        widget.snackContext,
        'Could not delete row.',
        bottomInset: kSnackAboveFab,
      );
    }
  }

  Future<void> _copy(String value) async {
    await Clipboard.setData(ClipboardData(text: value));
    if (!widget.snackContext.mounted) return;
    ScaffoldMessenger.of(widget.snackContext).clearSnackBars();
    showSnack(widget.snackContext, 'Copied', bottomInset: kSnackAboveFab);
  }

  Future<void> _move(int direction) async {
    if (_busy) return;
    _busy = true;
    await _unfocus();
    await _commit();
    if (!mounted || _stale) {
      _busy = false;
      return;
    }
    final rows = widget.controller.rows;
    final position = rows.indexOf(_loadedRow);
    final next = position + direction;
    if (position >= 0 && next >= 0 && next < rows.length) {
      setState(() {
        _row = next;
        _loadedRow = rows[_row];
        _draft = List.of(widget.controller.data!.rows[_loadedRow]);
        _loaded = List.of(_draft);
      });
    }
    _busy = false;
  }

  Future<void> _openPage() async {
    if (_busy) return;
    _busy = true;
    await _unfocus();
    await _commit();
    if (mounted && !_stale) {
      _closingCommitted = true;
      Navigator.of(context).pop(widget.controller.data!.rowPaths[_loadedRow]);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.controller,
    builder: (context, _) {
      if (_stale) {
        // The rows were reloaded under the sheet: drop the draft unsaved.
        if (!_closingCommitted) {
          _closingCommitted = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) Navigator.of(context).pop();
          });
        }
        return const SizedBox.shrink();
      }
      final data = widget.controller.data!;
      final rows = widget.controller.rows;
      final position = rows.indexOf(_loadedRow);
      final reason = data.lockedRows[_loadedRow];
      final file = !data.fixedColumns;
      final isNew = _loadedRow < 0;
      return AppSheet(
        title: _draft[0].isEmpty && _loadedRow < 0 ? 'New row' : _draft[0],
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: 'Previous record',
              onPressed: position > 0 ? () => _move(-1) : null,
              icon: const Icon(Icons.chevron_left),
            ),
            IconButton(
              tooltip: 'Next record',
              onPressed: position >= 0 && position < rows.length - 1
                  ? () => _move(1)
                  : null,
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
        children: [
          RecordProperties(
            columns: data.columns,
            values: _draft,
            readOnly: data.readOnly,
            includeFirst: file,
            columnValues: file
                ? (i) => [
                    for (final row in data.rows) i < row.length ? row[i] : '',
                  ]
                : null,
            onCopy: file ? _copy : null,
            onOpenUrl: widget.onOpenUrl,
            lockedReason: reason == null ? null : lockReasonText(reason),
            onChanged: (index, text) => setState(() => _draft[index] = text),
          ),
          if (file &&
              !isNew &&
              !data.readOnly &&
              data.canDeleteRows &&
              reason == null)
            TextButton.icon(
              key: const Key('record-delete'),
              onPressed: _delete,
              icon: const Icon(AppIcons.delete),
              label: const Text('Delete row'),
            ),
          if (!isNew && data.rowPaths.isNotEmpty)
            OutlinedButton.icon(
              key: const Key('peek-open-page'),
              onPressed: _openPage,
              icon: const Icon(Icons.open_in_new),
              label: const Text('Open page'),
            ),
        ],
      );
    },
  );
}
