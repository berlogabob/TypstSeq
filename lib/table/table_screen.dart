import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tylog_core/table.dart';

import '../widgets/constants.dart';
import '../widgets/ds/app_empty_state.dart';
import '../widgets/ds/app_sheet.dart';
import '../widgets/ds/library_toolbar.dart';
import 'row_page.dart';
import 'table_grid.dart';

class TableScreen extends StatefulWidget {
  const TableScreen({
    super.key,
    required this.source,
    this.initialGrid = false,
  });

  final TableSource source;
  final bool initialGrid;

  @override
  State<TableScreen> createState() => _TableScreenState();
}

class _TableScreenState extends State<TableScreen> {
  final _search = TextEditingController();
  late Future<TableData> _data;
  late TableSettings _settings;
  late bool _grid;
  bool _editing = false;
  bool _undoing = false;
  final _undo = <(int, List<String>)>[];
  Future<void> _pendingSave = Future.value();

  @override
  void initState() {
    super.initState();
    _grid = widget.initialGrid;
    _settings = widget.source.settings;
    _data = widget.source.load().then((data) {
      _settings = widget.source.settings;
      return TableData(
        title: data.title,
        columns: data.columns,
        rows: data.rows.map((row) => List<String>.of(row)).toList(),
        readOnly: data.readOnly,
        notice: data.notice,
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
    _pendingSave = _pendingSave.then(
      (_) => widget.source.saveSettings(settings),
    );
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
      void openRow(int position) {
        Navigator.push<void>(
          context,
          MaterialPageRoute(
            builder: (_) => TableRowPage(
              data: data,
              order: rows,
              position: position,
              listColumns: names,
              editing: _editing && !data.readOnly,
              onSave: (changes) async {
                final index = changes.edited.keys.single;
                final previous = List<String>.of(data.rows[index]);
                final result = await widget.source.save(changes);
                if (result == SaveResult.saved) {
                  data.rows[index] = List.of(changes.edited[index]!);
                  _undo.add((index, previous));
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
            child: Text('${data.title} · $count rows'),
          ),
          actions: [
            if (!data.readOnly)
              Switch(
                key: const Key('table-edit-switch'),
                value: _editing,
                onChanged: (value) => setState(() => _editing = value),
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
                          result = await widget.source.save(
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
                        if (result != SaveResult.saved && context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Could not undo row edit.'),
                            ),
                          );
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
            Expanded(
              child: rows.isEmpty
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
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Row copied')),
                            );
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
