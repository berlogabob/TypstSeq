import 'package:material_ui/material_ui.dart';
import 'package:tylog_core/table.dart';

import '../widgets/app_icons.dart';
import '../widgets/constants.dart';
import '../widgets/ds/app_empty_state.dart';
import '../widgets/ds/app_search_field.dart';
import '../widgets/ds/library_toolbar.dart';
import '../widgets/ds/record_card.dart';
import '../widgets/loading.dart';
import 'database_controller.dart';
import 'database_view_store.dart';
import 'record_peek.dart';
import 'table_grid.dart';

/// A database destination embedded in the Library shell.
class DatabaseScreen extends StatefulWidget {
  const DatabaseScreen({
    super.key,
    required this.controller,
    required this.title,
    required this.icon,
    this.store,
    this.onOpenPath,
    this.onNew,
  });

  final DatabaseController controller;
  final String title;
  final IconData icon;
  final DatabaseViewStore? store;
  final void Function(String path)? onOpenPath;
  final VoidCallback? onNew;

  @override
  State<DatabaseScreen> createState() => _DatabaseScreenState();
}

class _DatabaseScreenState extends State<DatabaseScreen> {
  static const _cards = 'Cards';
  static const _table = 'Table';
  static const _maxFields = 4;

  String _layout = _cards;
  bool _searching = false;
  final _search = TextEditingController();

  DatabaseController get _c => widget.controller;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _toggleSearch() {
    setState(() => _searching = !_searching);
    if (!_searching) {
      _search.clear();
      _c.setSearch('');
    }
  }

  void _peek(int row) => showRecordPeek(
    context,
    controller: _c,
    row: row,
    onOpenPath: widget.onOpenPath,
  );

  List<TableColumn> _fieldsFor(TableData data) {
    final named = _c.view.fields;
    if (named.isNotEmpty) {
      return [
        for (final name in named)
          for (final col in data.columns)
            if (col.name == name) col,
      ];
    }
    return data.columns
        .skip(1)
        .where((col) => col.name != 'Tags')
        .take(_maxFields)
        .toList();
  }

  Widget _card(TableData data, List<TableColumn> cols, int row) => RecordCard(
    key: Key('record-card-$row'),
    title: data.rows[row].first,
    fields: [
      for (final col in cols)
        (column: col, value: data.rows[row][data.columns.indexOf(col)]),
    ],
    locked: data.isLocked(row),
    onTap: () => _peek(row),
    // Inert for now: without a handler a long press falls through to onTap.
    onLongPress: () {},
  );

  Widget _header(ThemeData theme) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: kSpace16),
    child: Row(
      children: [
        Icon(widget.icon, color: theme.colorScheme.primary),
        const SizedBox(width: kSpace8),
        Text(
          '${widget.title} · ${_c.data?.rows.length ?? 0}',
          key: const Key('database-title'),
          style: theme.textTheme.titleLarge,
        ),
        const Spacer(),
        IconButton(
          key: const Key('database-search'),
          tooltip: 'Search',
          icon: const Icon(Icons.search),
          onPressed: _toggleSearch,
        ),
        PopupMenuButton<String>(
          key: const Key('database-more'),
          tooltip: 'More',
          icon: const Icon(AppIcons.overflow),
          onSelected: (_) => _c.reload(),
          itemBuilder: (_) => const [
            PopupMenuItem(enabled: false, child: Text('Display…')),
            PopupMenuItem(value: 'refresh', child: Text('Refresh')),
          ],
        ),
      ],
    ),
  );

  Widget _chips() {
    final views = widget.store?.views.views ?? [_c.view];
    final all = views.where((v) => v.id == 'all');
    final allView = all.isEmpty ? const DatabaseView(id: 'all', name: 'All') : all.first;
    return SizedBox(
      height: kMinTapTarget,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: kSpace16),
        children: [
          for (final v in [allView, ...views.where((v) => v.id != 'all')])
            Padding(
              padding: const EdgeInsets.only(right: kSpace8),
              child: LibraryFilterChip(
                key: Key('database-chip-${v.id}'),
                label: v.name,
                count: v.id == 'all' ? _c.data?.rows.length : null,
                selected: _c.view.id == v.id,
                onSelected: (_) => _c.setView(v),
              ),
            ),
        ],
      ),
    );
  }

  Widget _list(TableData data) {
    final cols = _fieldsFor(data);
    final groups = _c.groups;
    final grouped = _c.view.group != null;
    final items = <Object>[
      if (grouped)
        for (final g in groups) ...[g, ...g.rows]
      else
        ..._c.rows,
    ];
    final theme = Theme.of(context);
    return ListView.separated(
      padding: const EdgeInsets.only(bottom: kMinTapTarget + kSpace16 * 2),
      itemCount: items.length,
      separatorBuilder: (_, _) => const Divider(height: 1),
      itemBuilder: (_, i) {
        final item = items[i];
        if (item is RowGroup) {
          return Padding(
            padding: const EdgeInsets.all(kSpace16),
            child: Text(
              '${item.name.isEmpty ? 'No value' : item.name} · ${item.rows.length}',
              style: theme.textTheme.labelLarge,
            ),
          );
        }
        return _card(data, cols, item as int);
      },
    );
  }

  Widget _content(ThemeData theme) {
    final data = _c.data;
    if (data == null) {
      if (_c.loadError == null) return const Center(child: LoadingIndicator());
      return AppEmptyState.error(
        title: 'Could not load records',
        hint: 'The records could not be read. Check the vault, then retry.',
        details: '${_c.loadError}',
        primaryAction: FilledButton(
          onPressed: _c.reload,
          child: const Text('Retry'),
        ),
      );
    }
    return Column(
      children: [
        _header(theme),
        if (_searching)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: kSpace16),
            child: AppSearchField(
              hintText: 'Search records',
              controller: _search,
              autofocus: true,
              onChanged: _c.setSearch,
            ),
          ),
        Padding(
          padding: const EdgeInsets.all(kSpace8),
          child: SegmentedButton<String>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(
                value: _cards,
                icon: Icon(Icons.view_agenda),
                label: Text(_cards),
              ),
              ButtonSegment(
                value: _table,
                icon: Icon(Icons.table_chart),
                label: Text(_table),
              ),
            ],
            selected: {_layout},
            onSelectionChanged: (s) => setState(() => _layout = s.first),
          ),
        ),
        _chips(),
        if (data.notice != null)
          Container(
            margin: const EdgeInsets.all(kSpace16),
            padding: const EdgeInsets.all(kSpace12),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(kRadiusMedium),
            ),
            child: Text(data.notice!),
          ),
        Expanded(
          child: _c.rows.isEmpty
              ? const AppEmptyState(
                  icon: Icons.inbox,
                  title: 'No records',
                  hint: 'Nothing matches here yet.',
                )
              : _layout == _table
              ? TableGrid(data: data, order: _c.rows, onCellTap: (row, _) => _peek(row))
              : _list(data),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListenableBuilder(
      listenable: _c,
      builder: (context, _) => Stack(
        children: [
          Positioned.fill(child: _content(theme)),
          if (widget.onNew != null)
            Positioned(
              right: kSpace16,
              bottom: kSpace16,
              child: FloatingActionButton.extended(
                key: const Key('database-new'),
                onPressed: widget.onNew,
                icon: const Icon(Icons.add),
                label: const Text('New'),
              ),
            ),
        ],
      ),
    );
  }
}
