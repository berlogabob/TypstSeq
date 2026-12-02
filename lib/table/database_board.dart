import 'package:material_ui/material_ui.dart';
import 'package:tylog_core/table.dart';

import '../widgets/constants.dart';
import '../widgets/ds/app_empty_state.dart';
import '../widgets/ds/record_card.dart';

/// The records of a database as columns: one per group of the view's group
/// field, in the given order.
class DatabaseBoard extends StatelessWidget {
  const DatabaseBoard({
    super.key,
    required this.data,
    required this.groups,
    required this.fields,
    required this.onOpen,
    this.onChooseGroup,
    this.canMove,
    this.onMove,
  });

  final TableData data;

  /// One column per group; null when the view has no group field.
  final List<RowGroup>? groups;

  /// The fields a card shows under its title (the first column is the title).
  final List<TableColumn> fields;

  /// A tap on the card of this row.
  final ValueChanged<int> onOpen;

  /// Opens the choice of a group field: the button of the empty state.
  final VoidCallback? onChooseGroup;

  /// Whether the card of [row] may be dragged to another column. Null: no card moves.
  final bool Function(int row)? canMove;

  /// The card of [row] was dropped on another column.
  final void Function(int row, RowGroup from, RowGroup to)? onMove;

  @override
  Widget build(BuildContext context) {
    final groups = this.groups;
    if (groups == null) {
      return AppEmptyState(
        key: const Key('database-board'),
        icon: Icons.view_week,
        title: 'Choose a field to group by',
        hint: 'Pick any field: each of its values becomes a column.',
        primaryAction: onChooseGroup == null
            ? null
            : FilledButton(
                onPressed: onChooseGroup,
                child: const Text('Group by'),
              ),
      );
    }
    return SingleChildScrollView(
      key: const Key('database-board'),
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: kSpace16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [for (final g in groups) _column(context, g)],
      ),
    );
  }

  Widget _column(BuildContext context, RowGroup group) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.only(right: kSpace8, bottom: kSpace8),
      child: SizedBox(
        key: Key('board-column-${group.key}'),
        width: kBoardColumnWidth,
        child: DragTarget<_Drag>(
          onWillAcceptWithDetails: (d) =>
              onMove != null && d.data.from.key != group.key,
          onAcceptWithDetails: (d) =>
              onMove?.call(d.data.row, d.data.from, group),
          builder: (context, candidates, _) => DecoratedBox(
            decoration: BoxDecoration(
              color: candidates.isEmpty
                  ? scheme.surfaceContainerHigh
                  : scheme.primaryContainer,
              borderRadius: const BorderRadius.all(
                Radius.circular(kRadiusLarge),
              ),
            ),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(kSpace12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          group.name.isEmpty ? 'No value' : group.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelLarge,
                        ),
                      ),
                      DecoratedBox(
                        key: Key('board-count-${group.key}'),
                        decoration: BoxDecoration(
                          color: scheme.secondaryContainer,
                          borderRadius: const BorderRadius.all(
                            Radius.circular(kRadiusLarge),
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: kSpace8,
                            vertical: kSpace4,
                          ),
                          child: Text(
                            '${group.rows.length}',
                            style: theme.textTheme.labelSmall,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    // Room for the floating New button.
                    padding: const EdgeInsets.fromLTRB(
                      kSpace8,
                      0,
                      kSpace8,
                      kMinTapTarget + kSpace16 * 2,
                    ),
                    itemCount: group.rows.length,
                    itemBuilder: (_, i) => _card(context, group, group.rows[i]),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _card(BuildContext context, RowGroup group, int row) {
    final card = _cardBody(context, group, row);
    if (onMove == null || canMove?.call(row) != true) return card;
    return LongPressDraggable<_Drag>(
      data: _Drag(row, group),
      feedback: SizedBox(
        key: const Key('board-drag-feedback'),
        width: kBoardColumnWidth - kSpace8 * 2,
        child: _cardBody(context, group, row, feedback: true),
      ),
      childWhenDragging: Visibility(
        visible: false,
        maintainSize: true,
        maintainAnimation: true,
        maintainState: true,
        child: card,
      ),
      child: card,
    );
  }

  Widget _cardBody(
    BuildContext context,
    RowGroup group,
    int row, {
    bool feedback = false,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: kSpace8),
      child: Material(
        color: scheme.surface,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.all(Radius.circular(kRadiusMedium)),
          side: BorderSide(color: scheme.outlineVariant),
        ),
        child: RecordCard(
          key: feedback ? null : Key('board-card-${group.key}-$row'),
          title: data.rows[row].first,
          fields: [
            for (final col in fields)
              (column: col, value: data.rows[row][data.columns.indexOf(col)]),
          ],
          locked: data.isLocked(row),
          onTap: () => onOpen(row),
        ),
      ),
    );
  }
}

/// What a dragged card carries: its row and the column it came from.
class _Drag {
  const _Drag(this.row, this.from);
  final int row;
  final RowGroup from;
}
