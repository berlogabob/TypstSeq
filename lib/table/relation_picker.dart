import 'package:material_ui/material_ui.dart';
import 'package:tylog_core/table.dart';
import 'package:tylog_core/tylog_core.dart';

/// The notes [column] may link to: notes whose kind is the column's range or a
/// subclass of it; when the column has no range, every note whose kind is not
/// structural ([structuralNoteKinds]). Notes already linked in [cell] (by id)
/// are left out. Sorted by title, ignoring case.
List<NoteRef> relationCandidates(
  Iterable<NoteRef> notes,
  Ontology ontology,
  TableColumn column,
  String cell,
) => throw UnimplementedError();

/// Lets the user pick one note for [column]: a bottom sheet, or a popover at
/// [anchor] when one is given and the screen is at least [kSidePeekMinWidth]
/// wide. The typed-text create row calls [create]. Returns the note, or null.
Future<NoteRef?> pickRelation(
  BuildContext context, {
  required TableColumn column,
  required List<NoteRef> candidates,
  required Future<NoteRef?> Function(String title) create,
  Rect? anchor,
}) => throw UnimplementedError();
