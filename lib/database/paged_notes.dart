import 'dart:convert';

import 'package:tylog_core/models.dart';

import 'tylog_database.dart';

void addLivePagedNote(
  Map<String, NoteRef> notes,
  NodeSummary summary,
  Map<String, NoteRef>? live,
) {
  final attributes = jsonDecode(summary.attributesJson);
  if (attributes is! Map) return;
  final path = attributes['path'];
  if (path is! String ||
      attributes['deletedAtMs'] != null ||
      !(live?.containsKey(path) ?? true)) {
    return;
  }
  final json = attributes.cast<String, Object?>()
    ..['id'] = summary.id
    ..['title'] = live?[path]?.title ?? summary.title
    ..['kind'] = live?[path]?.kind ?? summary.type;
  if (!notes.containsKey(path) || summary.id == live?[path]?.id) {
    notes[path] = NoteRef.fromJson(json);
  }
}
