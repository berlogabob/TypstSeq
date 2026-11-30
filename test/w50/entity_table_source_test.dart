import 'package:flutter_test/flutter_test.dart';
import 'package:tylog/table/entity_table_source.dart';
import 'package:tylog_core/table.dart';
import 'package:tylog_core/tylog_core.dart';

void main() {
  late Map<String, String> files;
  late EntityTableSource source;
  late List<(String, Map<String, String>)> created;
  late NoteRef? creationResult;

  EntityTableSource makeSource({String? partOfId}) => EntityTableSource(
    kind: 'person',
    partOfId: partOfId,
    notes: () => [
      for (final entry in files.entries) scanNote(entry.key, entry.value),
    ],
    mutateNote: (path, mutate) async {
      files[path] = mutate(files[path]!);
      return true;
    },
    createEntity: (name, fields) async {
      created.add((name, Map.of(fields)));
      return creationResult;
    },
  );

  setUp(() {
    files = {
      'notes/ana.typ': replaceNoteHeader(
        '',
        const NoteMetadataDraft(
          id: 'ana',
          title: 'Ana',
          kind: 'person',
          tags: ['lab'],
          properties: {
            'email': 'ana@x.pt',
            'role': 'PhD',
            'part_of': ['proj-1'],
          },
        ),
      ),
      'notes/bruno.typ': replaceNoteHeader(
        '',
        const NoteMetadataDraft(id: 'bruno', title: 'Bruno', kind: 'person'),
      ),
      'notes/acme.typ': replaceNoteHeader(
        '',
        const NoteMetadataDraft(
          id: 'acme',
          title: 'Acme',
          kind: 'organization',
          properties: {'email': 'hi@acme.pt'},
        ),
      ),
    };
    created = [];
    creationResult = null;
    source = makeSource();
  });

  test('loads entity fields, scalar properties and tags', () async {
    final table = await source.load();
    expect(table.title, 'person');
    expect(table.columns.map((column) => column.name), [
      'Title',
      'email',
      'link',
      'role',
      'Tags',
    ]);
    expect(table.columns.map((column) => column.readOnly), [
      true,
      false,
      false,
      false,
      true,
    ]);
    expect(table.rows, [
      ['Ana', 'ana@x.pt', '', 'PhD', 'lab'],
      ['Bruno', '', '', '', ''],
    ]);
    expect(table.canDeleteRows, isFalse);
    expect(table.fixedColumns, isTrue);
    expect(table.readOnly, isFalse);
  });

  test('filters by parent id', () async {
    final table = await makeSource(partOfId: 'proj-1').load();
    expect(table.rows, [
      ['Ana', 'ana@x.pt', '', 'PhD', 'lab'],
    ]);
  });

  test(
    'saves an edited property without changing other notes or identity',
    () async {
      final ana = files['notes/ana.typ'];
      final before = scanNote('notes/bruno.typ', files['notes/bruno.typ']!);
      await source.load();
      expect(
        await source.save(
          const TableChanges(
            edited: {
              1: ['Bruno', 'b@x.pt', '', '', ''],
            },
          ),
        ),
        SaveResult.saved,
      );
      final bruno = scanNote('notes/bruno.typ', files['notes/bruno.typ']!);
      expect(bruno.properties['email'], 'b@x.pt');
      expect(bruno.title, before.title);
      expect(bruno.kind, before.kind);
      expect(bruno.id, before.id);
      expect(files['notes/ana.typ'], ana);
    },
  );

  test('saves consecutive edits', () async {
    await source.load();
    expect(
      await source.save(
        const TableChanges(
          edited: {
            1: ['Bruno', 'b@x.pt', '', '', ''],
          },
        ),
      ),
      SaveResult.saved,
    );
    expect(
      await source.save(
        const TableChanges(
          edited: {
            1: ['Bruno', 'new@x.pt', '', '', ''],
          },
        ),
      ),
      SaveResult.saved,
    );
    expect(
      scanNote(
        'notes/bruno.typ',
        files['notes/bruno.typ']!,
      ).properties['email'],
      'new@x.pt',
    );
  });

  test('detects an edit made after loading', () async {
    await source.load();
    files['notes/bruno.typ'] = replaceNoteProperty(
      files['notes/bruno.typ']!,
      'email',
      'other@x.pt',
    );
    expect(
      await source.save(
        const TableChanges(
          edited: {
            1: ['Bruno', 'b@x.pt', '', '', ''],
          },
        ),
      ),
      SaveResult.changedOnDisk,
    );
    expect(
      scanNote(
        'notes/bruno.typ',
        files['notes/bruno.typ']!,
      ).properties['email'],
      'other@x.pt',
    );
  });

  test('creates an entity using only nonempty editable fields', () async {
    creationResult = scanNote(
      'notes/carla.typ',
      replaceNoteHeader(
        '',
        const NoteMetadataDraft(id: 'carla', title: 'Carla', kind: 'person'),
      ),
    );
    await source.load();
    expect(
      await source.save(
        const TableChanges(
          added: [
            ['Carla', 'c@x.pt', '', '', ''],
          ],
        ),
      ),
      SaveResult.saved,
    );
    // Map == is identity, so compare the record's parts.
    expect(created.single.$1, 'Carla');
    expect(created.single.$2, {'email': 'c@x.pt'});
  });

  test('fails when creation returns null', () async {
    await source.load();
    expect(
      await source.save(
        const TableChanges(
          added: [
            ['Carla', 'c@x.pt', '', '', ''],
          ],
        ),
      ),
      SaveResult.failed,
    );
    // Map == is identity, so compare the record's parts.
    expect(created.single.$1, 'Carla');
    expect(created.single.$2, {'email': 'c@x.pt'});
  });

  test('rejects a new row without a title', () async {
    await source.load();
    expect(
      await source.save(
        const TableChanges(
          added: [
            ['', 'c@x.pt', '', '', ''],
          ],
        ),
      ),
      SaveResult.failed,
    );
    expect(created, isEmpty);
  });

  test('rejects deletions and does not offer a copy', () async {
    await source.load();
    expect(
      await source.save(const TableChanges(deleted: {0})),
      SaveResult.failed,
    );
    expect(await source.saveCopy(const TableChanges()), isNull);
  });
}
