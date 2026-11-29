import 'package:flutter_test/flutter_test.dart';
import 'package:tylog/search_match_label.dart';
import 'package:tylog_core/search_index.dart';

void main() {
  PkmsSearchResult result({
    SearchMatch? matchedIn,
    String? matchedAlias,
    int textHits = 0,
  }) => PkmsSearchResult(
    id: 'note-1',
    path: 'notes/note-1.typ',
    title: 'A note',
    kind: 'note',
    tags: const [],
    score: 1,
    matchedIn: matchedIn,
    matchedAlias: matchedAlias,
    textHits: textHits,
  );

  test('null match uses the kind label alone', () {
    expect(searchMatchLabel('Note', result()), 'Note');
  });

  test('title match uses the kind label alone', () {
    expect(
      searchMatchLabel('Note', result(matchedIn: SearchMatch.title)),
      'Note',
    );
  });

  test('alias match includes the matched alias in curly quotes', () {
    expect(
      searchMatchLabel(
        'Note',
        result(matchedIn: SearchMatch.alias, matchedAlias: 'short name'),
      ),
      'Note · alias “short name”',
    );
  });

  test('alias match without an alias omits the quoted value', () {
    expect(
      searchMatchLabel('Note', result(matchedIn: SearchMatch.alias)),
      'Note · alias',
    );
  });

  test('id match identifies the id field', () {
    expect(
      searchMatchLabel('Note', result(matchedIn: SearchMatch.id)),
      'Note · id',
    );
  });

  test('tag match identifies the tag field', () {
    expect(
      searchMatchLabel('Note', result(matchedIn: SearchMatch.tag)),
      'Note · tag',
    );
  });

  test('text match pluralizes one and multiple hits', () {
    expect(
      searchMatchLabel(
        'Note',
        result(matchedIn: SearchMatch.text, textHits: 1),
      ),
      'Note · text, 1 hit',
    );
    expect(
      searchMatchLabel(
        'Note',
        result(matchedIn: SearchMatch.text, textHits: 3),
      ),
      'Note · text, 3 hits',
    );
  });
}
