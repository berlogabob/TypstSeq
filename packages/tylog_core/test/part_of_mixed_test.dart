import 'dart:io';

import 'package:test/test.dart';
import 'package:tylog_core/tylog_core.dart';

/// Extracts `git archive v0.30.0+189 packages/tylog_core` into a temp dir, runs `dart pub get --offline`,
/// copies the fixture in as `test/w61_old_probe_test.dart`, runs `dart test` there with `W61_NOTES` set,
/// and returns the `PROBE ` lines of its stdout. Throws when the tag does not exist.
Future<List<String>> runOldCore(Map<String, String> notes) => throw UnimplementedError();

void main() {
  test(
    'the 0.30.0 core keeps a parent written by the new code',
    () async {
      final tag = await Process.run('git', [
        'rev-parse',
        '--verify',
        'v0.30.0+189',
      ]);
      if (tag.exitCode != 0) {
        markTestSkipped('tag v0.30.0+189 is not fetched');
      }

      partOfWritesLinks = false;
      addTearDown(() => partOfWritesLinks = false);

      final parentDraft = NoteMetadataDraft(
        id: 'par-1',
        title: 'Parent One',
        kind: 'note',
      );
      final parent = replaceNoteHeader('', parentDraft);
      ({String id, String title})? resolve(String target) =>
          target == 'par-1' || target == 'Parent One'
          ? (id: 'par-1', title: 'Parent One')
          : null;

      String child(String id, Object partOf, {bool writeLinks = false}) {
        final draft = NoteMetadataDraft(
          id: id,
          title: id,
          kind: 'note',
        );
        final empty = replaceNoteHeader('', draft);
        partOfWritesLinks = writeLinks;
        return replaceNotePartOf(
          empty,
          draft,
          partOf is List<String>
              ? partOfValue(partOf, resolve)
              : partOf as List<String>,
        );
      }

      final kidOff = child('kid-off', ['par-1']);
      final kidOn = child('kid-on', ['par-1'], writeLinks: true);
      final kidTitle = replaceNoteHeader(
        '',
        NoteMetadataDraft(
          id: 'kid-title',
          title: 'kid-title',
          kind: 'note',
          properties: {'part_of': ['Parent One']},
        ),
      );
      final kidWiki = replaceNoteHeader(
        '',
        NoteMetadataDraft(
          id: 'kid-wiki',
          title: 'kid-wiki',
          kind: 'note',
          properties: {'part_of': ['[[Parent One]]']},
        ),
      );

      expect(
        await runOldCore({
          'par-1': parent,
          'kid-off': kidOff,
          'kid-on': kidOn,
          'kid-title': kidTitle,
          'kid-wiki': kidWiki,
        }),
        [for (var i = 1; i <= 7; i++) 'PROBE $i ok'],
      );
    },
    timeout: const Timeout(Duration(minutes: 3)),
  );
}
