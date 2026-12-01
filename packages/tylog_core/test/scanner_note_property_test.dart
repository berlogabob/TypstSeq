import 'package:test/test.dart';
import 'package:tylog_core/tylog_core.dart';

void main() {
  group('replaceNoteProperty', () {
    test('overwrites an existing key without touching other fields', () {
      const source = '''
#show: tylog.note.with(
  id: "smith-2026",
  title: "Smith 2026",
  kind: "article",
  date: none,
  tags: (),
  aliases: (),
  project: none,
  properties: ("status": "unread", "citation-key": "smith-2026",),
)
''';
      final updated = replaceNoteProperty(source, 'status', 'reading');

      expect(updated, contains('"status": "reading"'));
      expect(updated, contains('"citation-key": "smith-2026"'));
      expect(updated, isNot(contains('"status": "unread"')));
    });

    test(
      'overwrites a bare-identifier key instead of appending a duplicate',
      () {
        const source = '''
#show: tylog.note.with(
  id: "a",
  title: "A",
  kind: "article",
  properties: (status: "unread", "rating": "4",),
)
''';
        final updated = replaceNoteProperty(source, 'status', 'read');

        expect(updated, contains('"status": "read"'));
        expect(updated, contains('"rating": "4"'));
        expect(updated, isNot(contains('unread')));
      },
    );

    test('inserts a new key into an existing non-empty properties dict', () {
      const source = '''
#show: tylog.note.with(
  id: "a",
  title: "A",
  kind: "article",
  date: none,
  tags: (),
  aliases: (),
  project: none,
  properties: ("citation-key": "smith-2026",),
)
''';
      final updated = replaceNoteProperty(source, 'status', 'read');

      expect(updated, contains('"citation-key": "smith-2026"'));
      expect(updated, contains('"status": "read"'));
    });

    test('inserts a key into an empty properties dict', () {
      const source = '''
#show: tylog.note.with(
  id: "a",
  title: "A",
  kind: "article",
  date: none,
  tags: (),
  aliases: (),
  project: none,
  properties: (:),
)
''';
      final updated = replaceNoteProperty(source, 'status', 'unread');

      expect(updated, contains('"status": "unread"'));
    });

    test('appends a properties field when the header has none', () {
      const source = '''
#show: tylog.note.with(
  id: "a",
  title: "A",
  kind: "article",
  date: none,
  tags: (),
  aliases: (),
  project: none,
)
''';
      final updated = replaceNoteProperty(source, 'status', 'unread');

      expect(updated, contains('properties: ("status": "unread",)'));
    });

    test('does not corrupt a title containing a status:-shaped literal', () {
      const source = '''
#show: tylog.note.with(
  id: "a",
  title: "Article about status: \\"unread\\" tracking",
  kind: "article",
  date: none,
  tags: (),
  aliases: (),
  project: none,
  properties: ("status": "unread",),
)
''';
      final updated = replaceNoteProperty(source, 'status', 'read');

      expect(updated, contains('"status": "read"'));
      expect(
        updated,
        contains(r'title: "Article about status: \"unread\" tracking"'),
      );
    });

    test('leaves body content after the header untouched', () {
      const source = '''
#show: tylog.note.with(
  id: "a",
  title: "A",
  kind: "article",
  date: none,
  tags: (),
  aliases: (),
  project: none,
  properties: ("status": "unread",),
)

= A
Body text here.
''';
      final updated = replaceNoteProperty(source, 'status', 'read');

      expect(updated, contains('= A\nBody text here.'));
    });

    // The single-line-header case (no `properties:` field, no trailing comma)
    // is deliberately NOT tested here: scanNote reads the malformed
    // `kind: "note"  properties: (…)` back as a perfectly good note, so a
    // parse-based test passes on output Typst rejects. It lives in
    // writer_compiles_test.dart, which compiles the writer's output.
  });

  group('property arrays', () {
    test('decodes string arrays for every property key', () {
      const cases = <(String, Object)>[
        ('"keywords": ("a", "b",)', ['a', 'b']),
        ('"one": ("a",)', ['a']),
        ('"none": ()', <String>[]),
        ('"q": ("a, b", "c\\"d",)', ['a, b', 'c"d']),
        ('"d": ("k": "v",)', '("k": "v",)'),
        ('"m": ("a", 1,)', '("a", 1,)'),
        ('"e": (:)', '(:)'),
        ('"p": ("a")', '("a")'),
        ('"part_of": ("x",)', ['x']),
        ('"s": "plain"', 'plain'),
        ('"n": 3', 3),
      ];

      for (final (property, expected) in cases) {
        final source =
            '''
#show: tylog.note.with(id: "a", title: "A", kind: "article", properties: ($property,),)
''';

        expect(
          scanNote('notes/a.typ', source).properties.values.single,
          expected,
          reason: property,
        );
      }
    });

    test('migration preserves array properties as arrays', () {
      const source = '''
#show: tylog.note.with(
  id: "a",
  title: "A",
  kind: "note",
  properties: ("type": "person", "keywords": ("a", "b",), "role": "friend",),
)
''';

      final migrated = migrateEntityTypeToKind(source);

      expect(migrated, contains('kind: "person"'));
      expect(migrated, contains('"keywords": ("a", "b",)'));
      expect(migrated, isNot(contains(r'\"a\"')));
      expect(migrated, contains('"role": "friend"'));
      expect(migrated, isNot(contains('"type"')));
    });
  });
}
