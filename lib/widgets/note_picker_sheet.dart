import 'package:material_ui/material_ui.dart';
import 'package:tylog_core/models.dart';

import 'app_icons.dart';
import 'constants.dart';
import 'ds/app_search_field.dart';
import 'ds/app_sheet.dart';

/// Returned by [NotePickerSheet] when its typed-text create row is tapped.
class NotePickerCreate {
  const NotePickerCreate(this.text);
  final String text;
}

/// The note picker as a popover anchored at [anchor] (a global rectangle),
/// for wide screens. Returns what [NotePickerSheet] returns: the chosen
/// [NoteRef], a [NotePickerCreate], or null when dismissed.
Future<Object?> showNotePickerPopover(
  BuildContext context, {
  required Rect anchor,
  required List<NoteRef> notes,
  String? heading,
  String Function(String typed)? createLabelFor,
  String Function(NoteRef note)? subtitleFor,
}) => throw UnimplementedError();

/// Bottom-sheet note picker with a filter field. The magic-menu choosers used
/// to render every note in the vault as one unsearchable ListView — unusable
/// at a few thousand notes. Returns the chosen [NoteRef], or
/// [NotePickerSheet.createSentinel] when the create row is tapped.
class NotePickerSheet extends StatefulWidget {
  const NotePickerSheet({
    super.key,
    required this.notes,
    this.heading,
    this.createLabel,
    this.createLabelFor,
    this.showDismissHint = true,
    this.subtitleFor = _idSubtitle,
  });

  static const createSentinel = 'create';

  final List<NoteRef> notes;
  final String? heading;

  /// Label for the create row; null hides it.
  final String? createLabel;

  /// When set, a last row offers to create a note from the typed text; shown
  /// only when the text is not empty and matches no title or alias exactly. A
  /// tap returns a [NotePickerCreate].
  final String Function(String typed)? createLabelFor;

  /// False hides the line 'Dismiss to use no filter'.
  final bool showDismissHint;
  final String Function(NoteRef) subtitleFor;

  static String _idSubtitle(NoteRef note) => note.id;

  @override
  State<NotePickerSheet> createState() => _NotePickerSheetState();
}

class _NotePickerSheetState extends State<NotePickerSheet> {
  var _query = '';
  var _visibleLimit = 50;

  /// 0 exact title or alias, 1 title prefix, 2 a title word starting with
  /// [q], 3 elsewhere in the title, 4 alias, 5 id; null when nothing matches.
  static int? _rank(NoteRef note, String q) {
    final title = note.title.toLowerCase();
    final aliases = [for (final alias in note.aliases) alias.toLowerCase()];
    if (title == q || aliases.contains(q)) return 0;
    if (title.startsWith(q)) return 1;
    if (RegExp(
      '(?:^|[^\\p{L}\\p{N}])${RegExp.escape(q)}',
      unicode: true,
    ).hasMatch(title)) {
      return 2;
    }
    if (title.contains(q)) return 3;
    if (aliases.any((alias) => alias.contains(q))) return 4;
    if (note.id.toLowerCase().contains(q)) return 5;
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();
    // Best match first, vault order within a tier.
    final tiers = List.generate(6, (_) => <NoteRef>[]);
    for (final note in widget.notes) {
      final rank = q.isEmpty ? 0 : _rank(note, q);
      if (rank != null) tiers[rank].add(note);
    }
    final filtered = [for (final tier in tiers) ...tier];
    final visible = filtered.take(_visibleLimit).toList();
    final typed = _query.trim();
    final create =
        widget.createLabelFor != null &&
            typed.isNotEmpty &&
            !widget.notes.any(
              (n) =>
                  n.title.toLowerCase() == q ||
                  n.aliases.any((a) => a.toLowerCase() == q),
            )
        ? typed
        : null;
    return AppSheet.body(
      title: widget.heading ?? 'Choose note',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.heading != null && widget.showDismissHint)
            const ListTile(subtitle: Text('Dismiss to use no filter')),
          AppSearchField(
            hintText: 'Filter notes',
            onChanged: (value) => setState(() => _query = value),
          ),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              children: [
                if (widget.createLabel != null)
                  ListTile(
                    leading: const Icon(Icons.add),
                    title: Text(widget.createLabel!),
                    onTap: () =>
                        Navigator.pop(context, NotePickerSheet.createSentinel),
                  ),
                for (final item in visible)
                  ListTile(
                    leading: Icon(iconForKind(item.kind)),
                    title: Text(item.title),
                    subtitle: Text(widget.subtitleFor(item)),
                    onTap: () => Navigator.pop(context, item),
                  ),
                if (visible.length < filtered.length)
                  ListTile(
                    leading: const Icon(AppIcons.overflow),
                    title: Text(
                      'Load more (${filtered.length - visible.length})',
                    ),
                    onTap: () => setState(() => _visibleLimit += 50),
                  ),
                if (create != null)
                  ListTile(
                    leading: const Icon(Icons.add),
                    title: Text(widget.createLabelFor!(create)),
                    onTap: () =>
                        Navigator.pop(context, NotePickerCreate(create)),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
