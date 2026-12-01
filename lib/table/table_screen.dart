import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tylog_core/table.dart';

import '../widgets/constants.dart';
import '../widgets/ds/app_empty_state.dart';
import '../widgets/ds/app_sheet.dart';
import '../widgets/ds/library_toolbar.dart';
import '../widgets/snack.dart';
import 'csv_table_source.dart';
import 'row_page.dart';
import 'table_grid.dart';

class TableScreen extends StatefulWidget {
  const TableScreen({
    super.key,
    required this.source,
    this.initialGrid = false,
    this.initialEditing = false,
  });

  final TableSource source;
  final bool initialGrid;

  /// Start with the Edit switch on (a new, empty data table).
  final bool initialEditing;

  @override
  State<TableScreen> createState() => _TableScreenState();
}

class _TableScreenState extends State<TableScreen> {
  final _search = TextEditingController();
  late Future<TableData> _data;
  late TableSource _source;
  late TableSettings _settings;
  late bool _grid;
  late bool _editing = widget.initialEditing;
  bool _undoing = false;
  final _undo = <(int, List<String>)>[];
  Future<void> _pendingSave = Future.value();

  @override
  void initState() {
    super.initState();
    _loadSource();
  }

  @override
  void didUpdateWidget(covariant TableScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.source != widget.source) {
      _undo.clear();
      _editing = widget.initialEditing;
      _loadSource();
    }
  }

  void _loadSource() {
    _source = widget.source;
    _grid = widget.initialGrid;
    _settings = _source.settings;
    _data = _source.load().then((data) {
      _settings = _source.settings;
      return TableData(
        title: data.title,
        columns: List.of(data.columns),
        rows: data.rows.map((row) => List<String>.of(row)).toList(),
        readOnly: data.readOnly,
        notice: data.notice,
        canDeleteRows: data.canDeleteRows,
        fixedColumns: data.fixedColumns,
      );
    });
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _saveSettings(TableSettings settings) {
    setState(() => _settings = settings);
    _pendingSave = _pendingSave.then((_) => _source.saveSettings(settings));
  }

  Future<SaveResult> _commit(TableData data, TableChanges changes) async {
    SaveResult result;
    try {
      result = await _source.save(changes);
    } catch (_) {
      return SaveResult.failed;
    }
    if (result != SaveResult.changedOnDisk || !mounted) return result;
    final choice = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('File changed on another device'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Reload drops your unsaved edits.'),
            TextButton(
              onPressed: () => Navigator.pop(context, 'reload'),
              child: const Text('Reload'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, 'copy'),
            child: const Text('Save as copy'),
          ),
        ],
      ),
    );
    if (!mounted || choice == null) return SaveResult.changedOnDisk;
    if (choice == 'reload') {
      setState(() {
        _undo.clear();
        _data = _source.load().then((loaded) {
          _settings = _source.settings;
          return TableData(
            title: loaded.title,
            columns: List.of(loaded.columns),
            rows: loaded.rows.map((row) => List<String>.of(row)).toList(),
            readOnly: loaded.readOnly,
            notice: loaded.notice,
            canDeleteRows: loaded.canDeleteRows,
            fixedColumns: loaded.fixedColumns,
          );
        });
      });
      return SaveResult.readOnly;
    }
    try {
      final path = await _source.saveCopy(changes);
      if (path == null || !mounted) return SaveResult.failed;
      if (_source is CsvTableSource) {
        final csv = _source as CsvTableSource;
        final copy = CsvTableSource(storage: csv.storage, path: path);
        final loaded = await copy.load();
        if (!mounted) return SaveResult.failed;
        setState(() {
          _source = copy;
          _undo.clear();
          _settings = _source.settings;
          _data = Future.value(
            TableData(
              title: loaded.title,
              columns: List.of(loaded.columns),
              rows: loaded.rows.map((row) => List<String>.of(row)).toList(),
              readOnly: loaded.readOnly,
              notice: loaded.notice,
              canDeleteRows: loaded.canDeleteRows,
              fixedColumns: loaded.fixedColumns,
            ),
          );
        });
        return SaveResult.readOnly;
      }
      final filename = path.split('/').last;
      final rows = (changes.allRows ?? data.rows)
          .map((row) => List<String>.of(row))
          .toList();
      if (changes.allRows == null) {
        for (final entry in changes.edited.entries) {
          rows[entry.key] = List.of(entry.value);
        }
        for (final index
            in changes.deleted.toList()..sort((a, b) => b.compareTo(a))) {
          rows.removeAt(index);
        }
        rows.addAll(changes.added.map((row) => List<String>.of(row)));
      }
      setState(() {
        _undo.clear();
        _data = Future.value(
          TableData(
            title: filename.endsWith('.csv')
                ? filename.substring(0, filename.length - 4)
                : filename,
            columns: changes.header == null
                ? List.of(data.columns)
                : [
                    for (final name in changes.header!)
                      TableColumn(name, ColumnType.text),
                  ],
            rows: rows,
            readOnly: data.readOnly,
            notice: data.notice,
            canDeleteRows: data.canDeleteRows,
            fixedColumns: data.fixedColumns,
          ),
        );
      });
      return SaveResult.readOnly;
    } catch (_) {
      return SaveResult.failed;
    }
  }

  Future<void> _columnMenu(TableData data, int index) async {
    final column = data.columns[index];
    final action = await showAppSheet<String>(
      context,
      builder: (context) => AppSheet(
        title: column.name,
        children: [
          if (_editing && !data.readOnly && !data.fixedColumns) ...[
            ListTile(
              title: const Text('Rename column'),
              onTap: () => Navigator.pop(context, 'rename'),
            ),
            ListTile(
              title: const Text('Add column'),
              onTap: () => Navigator.pop(context, 'add'),
            ),
            ListTile(
              title: const Text('Delete column'),
              onTap: () => Navigator.pop(context, 'delete'),
            ),
          ],
          ListTile(
            title: const Text('Change type'),
            onTap: () => Navigator.pop(context, 'type'),
          ),
          if (!_editing || data.readOnly)
            ListTile(
              title: const Text('Show in list'),
              onTap: () => Navigator.pop(context, 'list'),
            ),
        ],
      ),
    );
    if (!mounted || action == null) return;
    if (action == 'type') {
      final type = await showDialog<ColumnType>(
        context: context,
        builder: (context) => SimpleDialog(
          title: const Text('Change type'),
          children: [
            for (final type in ColumnType.values.where(
              (type) => type != ColumnType.entity,
            ))
              SimpleDialogOption(
                onPressed: () => Navigator.pop(context, type),
                child: Text(switch (type) {
                  ColumnType.multiSelect => 'Multi select',
                  _ => '${type.name[0].toUpperCase()}${type.name.substring(1)}',
                }),
              ),
          ],
        ),
      );
      if (type == null || !mounted) return;
      _saveSettings(
        _settings.copyWith(types: {..._settings.types, column.name: type}),
      );
      setState(
        () => data.columns[index] = TableColumn(
          column.name,
          type,
          options: column.options,
          readOnly: column.readOnly,
        ),
      );
      return;
    }
    if (action == 'list') {
      final names = List<String>.of(
        _settings.listColumns.isEmpty
            ? defaultListColumns(data.columns)
            : _settings.listColumns,
      );
      if (names.contains(column.name)) {
        names.remove(column.name);
      } else {
        names.add(column.name);
      }
      _saveSettings(_settings.copyWith(listColumns: names));
      return;
    }
    var name = action == 'rename' ? column.name : '';
    if (action == 'delete') {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Delete column?'),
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
      if (confirmed != true || !mounted) return;
    } else {
      final entered = await showDialog<String>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(action == 'rename' ? 'Rename column' : 'Add column'),
          content: TextFormField(
            initialValue: name,
            autofocus: true,
            onChanged: (value) => name = value,
            decoration: const InputDecoration(border: kFieldBorder),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, name.trim()),
              child: const Text('Save'),
            ),
          ],
        ),
      );
      if (entered == null || entered.isEmpty || !mounted) return;
      name = entered;
      if (data.columns.any(
        (c) => c.name == name && (action != 'rename' || c != column),
      )) {
        return;
      }
    }
    final header = data.columns.map((c) => c.name).toList();
    final rows = [for (final row in data.rows) List<String>.of(row)];
    if (action != 'rename') {
      for (final row in rows) {
        while (row.length < data.columns.length) {
          row.add('');
        }
      }
    }
    if (action == 'rename') {
      header[index] = name;
    }
    if (action == 'add') {
      header.add(name);
      for (final row in rows) {
        row.insert(data.columns.length, '');
      }
    }
    if (action == 'delete') {
      header.removeAt(index);
      for (final row in rows) {
        row.removeAt(index);
      }
    }
    final result = await _commit(
      data,
      TableChanges(header: header, allRows: rows),
    );
    if (!mounted || result != SaveResult.saved) return;
    setState(() {
      if (action == 'rename') {
        data.columns[index] = TableColumn(
          name,
          column.type,
          options: column.options,
        );
      }
      if (action == 'add') data.columns.add(TableColumn(name, ColumnType.text));
      if (action == 'delete') data.columns.removeAt(index);
      data.rows
        ..clear()
        ..addAll(rows);
      _undo.clear();
    });
  }

  void _filter(TableColumn column) {
    showAppSheet<void>(
      context,
      builder: (context) => AppSheet(
        title: column.name,
        children: [
          for (final option in column.options)
            ListTile(
              title: Text(option),
              selected: (_settings.filters[column.name] ?? []).contains(option),
              trailing: (_settings.filters[column.name] ?? []).contains(option)
                  ? const Icon(Icons.check)
                  : null,
              onTap: () {
                final filters = Map<String, List<String>>.from(
                  _settings.filters,
                );
                final selected = List<String>.from(filters[column.name] ?? []);
                if (selected.contains(option)) {
                  selected.remove(option);
                } else {
                  selected.add(option);
                }
                if (selected.isEmpty) {
                  filters.remove(column.name);
                } else {
                  filters[column.name] = selected;
                }
                _saveSettings(_settings.copyWith(filters: filters));
                Navigator.pop(context);
              },
            ),
        ],
      ),
    );
  }

  void _sort(TableData data) {
    showAppSheet<void>(
      context,
      isScrollControlled: true,
      builder: (context) => StatefulBuilder(
        builder: (context, refresh) => AppSheet(
          title: 'Sort',
          children: [
            Wrap(
              spacing: kSpace8,
              children: [
                for (final column in data.columns)
                  ChoiceChip(
                    label: Text(column.name),
                    selected: _settings.sortColumn == column.name,
                    onSelected: (_) {
                      _saveSettings(
                        _settings.copyWith(sortColumn: column.name),
                      );
                      refresh(() {});
                    },
                  ),
              ],
            ),
            for (final ascending in [true, false])
              ListTile(
                title: Text(ascending ? 'Ascending' : 'Descending'),
                selected: _settings.sortAscending == ascending,
                trailing: _settings.sortAscending == ascending
                    ? const Icon(Icons.check)
                    : null,
                onTap: () {
                  _saveSettings(_settings.copyWith(sortAscending: ascending));
                  Navigator.pop(context);
                },
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<TableData>(
    future: _data,
    builder: (context, snapshot) {
      final data = snapshot.data;
      if (data == null) {
        return Scaffold(
          appBar: AppBar(),
          body: snapshot.hasError
              ? AppEmptyState.error(
                  title: 'Could not load table',
                  hint: 'Try opening the table again.',
                  details: '${snapshot.error}',
                )
              : const AppEmptyState(
                  icon: Icons.table_chart_outlined,
                  title: 'Loading table',
                  hint: '',
                  loading: true,
                ),
        );
      }
      final rows = visibleRows(
        data,
        query: _search.text,
        filters: _settings.filters,
        sortColumn: _settings.sortColumn,
        ascending: _settings.sortAscending,
      );
      final total = data.rows.length;
      final count = rows.length == total
          ? '$total'
          : '${rows.length} of $total';
      final names = _settings.listColumns.isEmpty
          ? defaultListColumns(data.columns)
          : _settings.listColumns;
      final indices = names
          .map(
            (name) => data.columns.indexWhere((column) => column.name == name),
          )
          .where((index) => index >= 0)
          .toList();
      void openRow(int position, {bool isNew = false}) {
        Navigator.push<void>(
          context,
          MaterialPageRoute(
            builder: (_) => TableRowPage(
              data: data,
              order: rows,
              position: position,
              isNew: isNew,
              listColumns: names,
              editing: _editing && !data.readOnly,
              onSave: (changes) async {
                final previous = changes.edited.isEmpty
                    ? null
                    : List<String>.of(data.rows[changes.edited.keys.single]);
                final result = await _commit(data, changes);
                if (result == SaveResult.saved) {
                  if (changes.edited.isNotEmpty) {
                    final index = changes.edited.keys.single;
                    data.rows[index] = List.of(changes.edited[index]!);
                    _undo.add((index, previous!));
                  }
                  if (changes.added.isNotEmpty) {
                    data.rows.addAll(
                      changes.added.map((row) => List<String>.of(row)),
                    );
                  }
                  if (changes.deleted.isNotEmpty) {
                    for (final index
                        in changes.deleted.toList()
                          ..sort((a, b) => b.compareTo(a))) {
                      data.rows.removeAt(index);
                    }
                    _undo.clear();
                  }
                  if (mounted) setState(() {});
                }
                return result;
              },
            ),
          ),
        );
      }

      return Scaffold(
        appBar: AppBar(
          title: KeyedSubtree(
            key: const Key('table-title'),
            child: Text(
              '${data.title} · $count ${total == 1 ? 'row' : 'rows'}',
            ),
          ),
          actions: [
            if (_editing && !data.readOnly)
              IconButton(
                key: const Key('table-add-row'),
                tooltip: 'Add row',
                icon: const Icon(Icons.add),
                onPressed: () => openRow(0, isNew: true),
              ),
            IconButton(
              key: const Key('table-columns'),
              tooltip: 'Columns',
              icon: const Icon(Icons.view_column),
              onPressed: data.columns.isEmpty
                  ? null
                  : () async {
                      final index = await showAppSheet<int>(
                        context,
                        builder: (context) => AppSheet(
                          title: 'Columns',
                          children: [
                            for (var i = 0; i < data.columns.length; i++)
                              ListTile(
                                title: Text(data.columns[i].name),
                                onTap: () => Navigator.pop(context, i),
                              ),
                          ],
                        ),
                      );
                      if (index != null && mounted) _columnMenu(data, index);
                    },
            ),
            if (!data.readOnly) const Text('Edit'),
            if (!data.readOnly)
              Tooltip(
                message: 'Edit',
                child: Switch(
                  key: const Key('table-edit-switch'),
                  value: _editing,
                  onChanged: (value) => setState(() => _editing = value),
                ),
              ),
            if (_undo.isNotEmpty)
              IconButton(
                key: const Key('table-undo'),
                tooltip: 'Undo',
                icon: const Icon(Icons.undo),
                onPressed: _undoing
                    ? null
                    : () async {
                        setState(() => _undoing = true);
                        final (index, previous) = _undo.last;
                        SaveResult result;
                        try {
                          result = await _commit(
                            data,
                            TableChanges(edited: {index: previous}),
                          );
                        } catch (_) {
                          result = SaveResult.failed;
                        }
                        if (!mounted) return;
                        setState(() {
                          _undoing = false;
                          if (result == SaveResult.saved) {
                            data.rows[index] = List.of(previous);
                            _undo.removeLast();
                          }
                        });
                        if (result == SaveResult.failed && context.mounted) {
                          showSnack(context, 'Could not undo row edit.');
                        }
                      },
              ),
          ],
        ),
        body: Column(
          children: [
            LibraryToolbar(
              controller: _search,
              hintText: 'Search rows',
              searchKey: const Key('table-search'),
              onChanged: (_) => setState(() {}),
              trailing: [
                IconButton(
                  key: const Key('table-grid-toggle'),
                  tooltip: _grid ? 'List view' : 'Grid view',
                  icon: Icon(_grid ? Icons.view_list : Icons.grid_view),
                  onPressed: () => setState(() => _grid = !_grid),
                ),
                IconButton(
                  key: const Key('table-sort'),
                  tooltip: 'Sort',
                  icon: const Icon(Icons.sort),
                  onPressed: () => _sort(data),
                ),
              ],
              chips: [
                for (final column in data.columns)
                  if (column.type == ColumnType.select ||
                      column.type == ColumnType.multiSelect ||
                      column.type == ColumnType.checkbox)
                    LibraryFilterChip(
                      key: Key('table-filter-${column.name}'),
                      label: column.name,
                      selected:
                          (_settings.filters[column.name] ?? []).isNotEmpty,
                      onSelected: (_) => _filter(column),
                    ),
              ],
            ),
            if (data.notice != null)
              Padding(
                key: const Key('table-notice'),
                padding: const EdgeInsets.fromLTRB(
                  kSpace16,
                  kSpace4,
                  kSpace16,
                  kSpace8,
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.info_outline,
                      size: kIconDense,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: kSpace8),
                    Expanded(
                      child: Text(
                        data.notice!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            Expanded(
              child: rows.isEmpty && !_grid
                  ? const AppEmptyState(
                      icon: Icons.search_off,
                      title: 'No rows match',
                      hint: 'Try a different search or filter.',
                    )
                  : _grid
                  ? TableGrid(
                      data: data,
                      order: rows,
                      onCellTap: (row, _) => openRow(rows.indexOf(row)),
                      onHeaderLongPress: (column) => _columnMenu(data, column),
                    )
                  : ListView.builder(
                      itemCount: rows.length,
                      itemBuilder: (context, index) {
                        final dataIndex = rows[index];
                        final row = data.rows[dataIndex];
                        final values = indices
                            .map((i) => i < row.length ? row[i] : '')
                            .toList();
                        return ListTile(
                          key: Key('table-row-$dataIndex'),
                          onTap: () => openRow(index),
                          onLongPress: () async {
                            await Clipboard.setData(
                              ClipboardData(
                                text: rowsToTsv(
                                  data.columns
                                      .map((column) => column.name)
                                      .toList(),
                                  [row],
                                ),
                              ),
                            );
                            if (!context.mounted) return;
                            showSnack(context, 'Row copied');
                          },
                          title: Text(
                            values.take(2).join(' '),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: values.length <= 2
                              ? null
                              : Text(
                                  values.skip(2).join(' · '),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                        );
                      },
                    ),
            ),
          ],
        ),
      );
    },
  );
}
