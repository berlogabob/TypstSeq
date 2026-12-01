import 'package:tylog_core/table.dart';
import 'package:tylog_core/tylog_core.dart'
    show removeNoteProperty, replaceNoteProperty, scanNote;

import '../models.dart';

/// Why [note] cannot be edited (`ext`, `pack`, `openlabtwin`), or null.
String? noteLockReason(NoteRef note, Set<String> packPaths) =>
    note.path.startsWith('ext/')
    ? 'ext'
    : packPaths.contains(note.path)
    ? 'pack'
    : note.properties['source'] == 'openlabtwin'
    ? 'openlabtwin'
    : null;

/// [source] with [column]'s property set from the edited [text], stored with
/// the column's type; an empty text removes the property.
String applyTypedProperty(
  String source,
  String path,
  TableColumn column,
  String text,
) {
  if (column.readOnly) return source;
  final current = scanNote(path, source).properties;
  final value = storedValue(text, column, previous: current[column.name]);
  return value == removeProperty
      ? removeNoteProperty(source, column.name)
      : replaceNoteProperty(source, column.name, value);
}
