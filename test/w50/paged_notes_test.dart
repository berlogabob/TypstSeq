import 'package:flutter_test/flutter_test.dart';
import 'package:tylog/database/paged_notes.dart';
import 'package:tylog/database/tylog_database.dart';
import 'package:tylog_core/models.dart';

void main() {
  const summary = NodeSummary(
    id: 'one',
    type: 'note',
    title: 'Old title',
    attributesJson: '{"path":"one.typ"}',
    updatedAtMs: 0,
  );
  const liveNote = NoteRef(
    id: 'one',
    path: 'one.typ',
    title: 'Live title',
    kind: 'person',
    outgoingLinks: [],
  );

  test('uses the live kind and title', () {
    final notes = <String, NoteRef>{};
    addLivePagedNote(notes, summary, {'one.typ': liveNote});
    expect(notes['one.typ']!.kind, 'person');
    expect(notes['one.typ']!.title, 'Live title');
  });

  test('skips paths absent from the live index', () {
    final notes = <String, NoteRef>{};
    addLivePagedNote(notes, summary, {});
    expect(notes, isEmpty);
  });

  test('skips deleted notes', () {
    final notes = <String, NoteRef>{};
    const deleted = NodeSummary(
      id: 'one',
      type: 'note',
      title: 'Old title',
      attributesJson: '{"path":"one.typ","deletedAtMs":1}',
      updatedAtMs: 0,
    );
    addLivePagedNote(notes, deleted, {'one.typ': liveNote});
    expect(notes, isEmpty);
  });

  test('uses the summary kind when the live index is unavailable', () {
    final notes = <String, NoteRef>{};
    addLivePagedNote(notes, summary, null);
    expect(notes['one.typ']!.kind, 'note');
  });
}
