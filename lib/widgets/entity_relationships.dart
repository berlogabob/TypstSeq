import 'package:material_ui/material_ui.dart';
import 'package:tylog_core/tylog_core.dart' show Ontology;

import '../models.dart';
import 'constants.dart';
import 'app_icons.dart';
import 'ds/app_sheet.dart';

/// Parent chips and the reverse, grouped view of an entity's children.
class EntityRelationships extends StatefulWidget {
  const EntityRelationships({
    super.key,
    required this.note,
    required this.index,
    required this.onAdd,
    required this.onRemove,
    required this.onOpen,
    this.onOpenKindTable,
    this.ontology,
    this.kindTitle,
    this.onOpenRelationTable,
  });

  final NoteRef note;
  final VaultIndex? index;
  final VoidCallback onAdd;
  final ValueChanged<String> onRemove;
  final ValueChanged<String> onOpen;
  final ValueChanged<String>? onOpenKindTable;

  /// Needed for the incoming-link chips; without it none are shown.
  final Ontology? ontology;

  /// The plural name a kind's database shows, for the chips.
  final String Function(String kind)? kindTitle;

  /// Opens the kind's database filtered to the records that link here through the field.
  final void Function(String kind, String field)? onOpenRelationTable;

  @override
  State<EntityRelationships> createState() => _EntityRelationshipsState();
}

class _EntityRelationshipsState extends State<EntityRelationships> {
  Map<String, NoteRef> _byId = {};
  Map<String, NoteRef> _byName = {};
  Map<String, List<NoteRef>> _children = {};

  @override
  void initState() {
    super.initState();
    _indexNotes();
  }

  @override
  void didUpdateWidget(EntityRelationships oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.index, widget.index)) _indexNotes();
  }

  void _indexNotes() {
    final notes = widget.index?.notes ?? const <NoteRef>[];
    _byId = {for (final item in notes) item.id: item};
    _byName = {};
    for (final item in notes) {
      for (final name in [item.title, ...item.aliases]) {
        _byName.putIfAbsent(name.toLowerCase(), () => item);
      }
    }
    _children = childrenByParent(notes);
  }

  @override
  Widget build(BuildContext context) {
    final note = widget.note;
    final children = _children[note.id] ?? const <NoteRef>[];
    final groups = <String, List<NoteRef>>{};
    for (final child in children) {
      (groups[child.kind] ??= []).add(child);
    }
    final kinds = groups.keys.toList()..sort();
    return Wrap(
      spacing: kSpace8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        const Text('Part of'),
        for (final parentId in note.partOf)
          Builder(
            builder: (context) {
              final parent = _byId[parentId] ?? _byName[parentId.toLowerCase()];
              return InputChip(
                avatar: Icon(
                  iconForKind(parent?.kind ?? 'note'),
                  size: kIconDense,
                ),
                label: Text(
                  parent?.title ?? parentId,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                deleteIcon: const Icon(AppIcons.close, size: kIconDense),
                visualDensity: VisualDensity.compact,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                onPressed: parent == null
                    ? null
                    : () => widget.onOpen(parent.path),
                onDeleted: () => widget.onRemove(parentId),
              );
            },
          ),
        IconButton(
          tooltip: 'Add parent',
          visualDensity: VisualDensity.compact,
          onPressed: widget.onAdd,
          icon: const Icon(Icons.add),
        ),
        ActionChip(
          label: Text('Contains ${children.length}'),
          visualDensity: VisualDensity.compact,
          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          onPressed: () => showAppSheet<void>(
            context,
            builder: (sheetContext) => AppSheet(
              title: 'Contains',
              children: [
                for (final kind in kinds) ...[
                  ListTile(
                    dense: true,
                    leading: Icon(iconForKind(kind), size: kIconDense),
                    trailing: widget.onOpenKindTable == null
                        ? null
                        : IconButton(
                            key: Key('contains-table-$kind'),
                            tooltip: 'Open database',
                            icon: const Icon(Icons.table_chart_outlined),
                            onPressed: () {
                              Navigator.pop(sheetContext);
                              widget.onOpenKindTable!(kind);
                            },
                          ),
                    title: Text(
                      '${labelForKind(kind) == 'Entity' ? kind : labelForKind(kind)} (${groups[kind]!.length})',
                    ),
                  ),
                  for (final child in groups[kind]!)
                    ListTile(
                      dense: true,
                      title: Text(child.title),
                      onTap: () {
                        Navigator.pop(sheetContext);
                        widget.onOpen(child.path);
                      },
                    ),
                ],
                if (children.isEmpty)
                  const ListTile(title: Text('No children')),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
