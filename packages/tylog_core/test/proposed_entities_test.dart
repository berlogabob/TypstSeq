import 'package:test/test.dart';
import 'package:tylog_core/tylog_core.dart';

EnrichMentions mentions(String path, List<EnrichMention> values) =>
    EnrichMentions(note: path, contentSha: '', mentions: values);

EnrichMention mention(String surface, [String type = 'person']) =>
    EnrichMention(surface: surface, type: type, line: 1);

VaultIndex indexOf([List<NoteRef> notes = const []]) => VaultIndex(
  notesByPath: {for (final note in notes) note.path: note},
  backlinksByTarget: const {},
);

void main() {
  test('groups transliterated surfaces across notes', () {
    final result = proposedEntities({
      'daily/2026/12/2026-12-01.typ': mentions('a', [mention('Stravinsky')]),
      'notes/music.typ': mentions('b', [mention('Stravinsky')]),
      'screenshots/concert.typ': mentions('c', [mention('Стравинский')]),
    }, indexOf(), const []);

    expect(result, hasLength(1));
    final entity = result.single;
    expect(entity.notes, hasLength(3));
    expect(entity.type, 'person');
    expect(entity.name, 'Stravinsky');
    expect(entity.sources, {'daily', 'notes', 'screenshots'});
    expect(entity.days, contains('2026-12-01'));
    expect(entity.surfaces, containsAll(['Stravinsky', 'Стравинский']));
  });

  test('does not propose an existing page alias', () {
    const note = NoteRef(
      id: 'composer',
      path: 'notes/composer.typ',
      title: 'Igor Stravinsky',
      aliases: ['Stravinsky'],
      outgoingLinks: [],
    );
    final result = proposedEntities({
      'daily/2026-12-01.typ': mentions('a', [mention('Stravinsky')]),
      'notes/music.typ': mentions('b', [mention('Stravinsky')]),
    }, indexOf([note]), const []);

    expect(result, isEmpty);
  });

  test('requires repeated notes or sources', () {
    final daily = mentions('a', [mention('Ada')]);
    expect(
      proposedEntities({'daily/2026-12-01.typ': daily}, indexOf(), const []),
      isEmpty,
    );
    final result = proposedEntities({
      'daily/2026-12-01.typ': daily,
      'screenshots/one.typ': mentions('b', [mention('Ada')]),
    }, indexOf(), const []);
    expect(result, hasLength(1));
    expect(result.single.sources, {'daily', 'screenshots'});
    expect(result.single.notes, hasLength(2));
  });

  test('chooses the type with the most votes', () {
    final result = proposedEntities({
      'notes/one.typ': mentions('a', [
        mention('Acme', 'organization'),
        mention('Acme', 'project'),
      ]),
      'notes/two.typ': mentions('b', [mention('Acme', 'organization')]),
    }, indexOf(), const []);

    expect(result, hasLength(1));
    expect(result.single.type, 'organization');
    expect(result.single.typeVotes, {'organization': 2, 'project': 1});
  });
}
