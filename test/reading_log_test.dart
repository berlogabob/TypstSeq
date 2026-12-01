import 'package:flutter_test/flutter_test.dart';
import 'package:tylog_core/models.dart';
import 'package:tylog/reading_log.dart';

void main() {
  group('firstSeenArticles', () {
    NoteRef article(String id, String path, String title, {String kind = 'article'}) =>
        NoteRef(
          id: id,
          path: path,
          title: title,
          kind: kind,
          outgoingLinks: const [],
          tags: const [],
        );

    test('seeds all current article ids without logging', () {
      final result = firstSeenArticles([
        article('a', 'articles/a.typ', 'Alpha'),
        article('b', 'articles/b.typ', 'Beta'),
      ], null);
      expect(result.titles, isEmpty);
      expect(result.seen, {'a', 'b'});
    });

    test('returns unseen article titles sorted by path', () {
      final result = firstSeenArticles([
        article('c', 'articles/c.typ', 'Gamma'),
        article('a', 'articles/a.typ', 'Alpha'),
        article('b', 'articles/b.typ', 'Beta'),
      ], {'a'});
      expect(result.titles, ['Beta', 'Gamma']);
      expect(result.seen, {'a', 'b', 'c'});
    });

    test('ignores non-articles and articles outside articles directory', () {
      final result = firstSeenArticles([
        article('note', 'notes/n.typ', 'Note', kind: 'note'),
        article('elsewhere', 'archive/x.typ', 'Elsewhere'),
      ], <String>{});
      expect(result.titles, isEmpty);
      expect(result.seen, isEmpty);
    });

    test('returned seen set makes the next scan empty', () {
      final first = firstSeenArticles([
        article('a', 'articles/a.typ', 'Alpha'),
      ], <String>{});
      final second = firstSeenArticles([
        article('a', 'articles/a.typ', 'Alpha'),
      ], first.seen);
      expect(second.titles, isEmpty);
      expect(second.seen, {'a'});
    });

    test('never logs an article with an empty id or title', () {
      final result = firstSeenArticles([
        article('', 'articles/a.typ', 'Alpha'),
        article('b', 'articles/b.typ', ''),
      ], <String>{});
      expect(result.titles, isEmpty);
      expect(result.seen, isEmpty);
    });
  });

  test('finished', () {
    expect(readingLogLine('A'), '- Read: A');
  });

  test('deleted line', () {
    expect(readingLogLine('A', verb: 'Deleted'), '- Deleted: A');
  });

  test('deleted line ignores rating and url', () {
    expect(
      readingLogLine('A', rating: 'shit', url: 'https://x.io', verb: 'Deleted'),
      '- Deleted: A',
    );
  });

  test('stars', () {
    expect(readingLogLine('A', rating: '3'), '- Read: A — ★★★☆☆');
  });

  test('trashed without url', () {
    expect(readingLogLine('A', rating: 'shit'), '- Read: A — 🗑');
  });

  test('trashed with url', () {
    expect(
      readingLogLine('A', rating: 'shit', url: ' https://x.io/a?b=1 '),
      '- Read: A — 🗑 #link("https://x.io/a?b=1")',
    );
  });

  test('quote escaped', () {
    expect(
      readingLogLine('A', rating: 'shit', url: 'https://x.io/"q'),
      r'- Read: A — 🗑 #link("https://x.io/\"q")',
    );
  });

  group('applyReadingLog', () {
    test('appends under a new Reading heading, keeping existing text', () {
      expect(
        applyReadingLog('= Day\nnote\n', 'A', '- Read: A', rated: false),
        '= Day\nnote\n\n== Reading\n- Read: A\n',
      );
    });

    test('is applied to the current text, so a concurrent edit survives', () {
      const edited = '= Day\nwritten meanwhile\n\n== Reading\n- Read: B\n';
      final out = applyReadingLog(edited, 'A', '- Read: A', rated: false);
      expect(out, contains('written meanwhile'));
      expect(out, endsWith('- Read: B\n- Read: A\n'));
    });

    test('rating upgrades the finished line instead of duplicating', () {
      expect(
        applyReadingLog(
          '== Reading\n- Read: A\n',
          'A',
          '- Read: A — ★★★☆☆',
          rated: true,
        ),
        '== Reading\n- Read: A — ★★★☆☆\n',
      );
    });

    test('already logged today is left unchanged', () {
      const source = '== Reading\n- Read: A — ★★★☆☆\n';
      expect(applyReadingLog(source, 'A', '- Read: A', rated: false), source);
    });

    test('deleted line does not collide with the read line', () {
      expect(
        applyReadingLog(
          '== Reading\n- Read: A\n',
          'A',
          '- Deleted: A',
          rated: false,
        ),
        '== Reading\n- Read: A\n- Deleted: A\n',
      );
    });

    test('same deleted line is deduplicated', () {
      const source = '== Reading\n- Deleted: A\n';
      expect(
        applyReadingLog(source, 'A', '- Deleted: A', rated: false),
        source,
      );
    });

    test('inserts before text typed after the reading list', () {
      expect(
        applyReadingLog(
          'Text\n\n== Reading\n- Read: A\n\ntyped after\n',
          'B',
          '- Read: B',
          rated: false,
        ),
        'Text\n\n== Reading\n- Read: A\n- Read: B\n\ntyped after\n',
      );
    });

    test('inserts before the next heading', () {
      expect(
        applyReadingLog(
          '== Reading\n- Read: A\n\n== Next\nx\n',
          'B',
          '- Read: B',
          rated: false,
        ),
        '== Reading\n- Read: A\n- Read: B\n\n== Next\nx\n',
      );
    });

    test('prose mentioning the heading does not count as a heading', () {
      expect(
        applyReadingLog(
          'See == Reading later\nnote\n',
          'A',
          '- Read: A',
          rated: false,
        ),
        'See == Reading later\nnote\n\n== Reading\n- Read: A\n',
      );
    });

    test('text outside the list does not block a new reading line', () {
      expect(
        applyReadingLog(
          'Met: A\n\n== Reading\n- Read: B\n',
          'A',
          '- Read: A',
          rated: false,
        ),
        'Met: A\n\n== Reading\n- Read: B\n- Read: A\n',
      );
    });

    test('text after the list does not count as an already logged line', () {
      expect(
        applyReadingLog(
          '== Reading\n- Read: A\n\ntyped - Read: B\n',
          'B',
          '- Read: B',
          rated: false,
        ),
        '== Reading\n- Read: A\n- Read: B\n\ntyped - Read: B\n',
      );
    });

    test('rating upgrades a finished line inside the reading list', () {
      expect(
        applyReadingLog(
          '== Reading\n- Read: A\n\nnote\n',
          'A',
          '- Read: A — ★★★☆☆',
          rated: true,
        ),
        '== Reading\n- Read: A — ★★★☆☆\n\nnote\n',
      );
    });

    test('recognizes a reading heading with trailing spaces', () {
      expect(
        applyReadingLog(
          '== Reading  \n- Read: A\n',
          'B',
          '- Read: B',
          rated: false,
        ),
        '== Reading  \n- Read: A\n- Read: B\n',
      );
    });
  });
}
