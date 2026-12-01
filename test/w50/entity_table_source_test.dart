import 'package:flutter_test/flutter_test.dart';
import 'package:tylog/table/entity_table_source.dart';
import 'package:tylog_core/table.dart';
import 'package:tylog_core/tylog_core.dart';

void main() {
  late Map<String, String> files;
  late EntityTableSource source;
  late List<(String, Map<String, String>)> created;
  late NoteRef? creationResult;

  EntityTableSource makeSource({
    String kind = 'person',
    String? partOfId,
    Ontology? ontology,
  }) => EntityTableSource(
    kind: kind,
    partOfId: partOfId,
    ontology: ontology,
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
      'part_of',
      'Tags',
    ]);
    expect(table.columns.map((column) => column.readOnly), [
      true,
      false,
      false,
      false,
      true,
      true,
    ]);
    expect(table.rows, [
      ['Ana', 'ana@x.pt', '', 'PhD', 'proj-1', 'lab'],
      ['Bruno', '', '', '', '', ''],
    ]);
    expect(table.canDeleteRows, isFalse);
    expect(table.fixedColumns, isTrue);
    expect(table.readOnly, isFalse);
  });

  test('filters by parent id', () async {
    final table = await makeSource(partOfId: 'proj-1').load();
    expect(table.rows, [
      ['Ana', 'ana@x.pt', '', 'PhD', 'proj-1', 'lab'],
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
              1: ['Bruno', 'b@x.pt', '', '', '', ''],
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
            1: ['Bruno', 'b@x.pt', '', '', '', ''],
          },
        ),
      ),
      SaveResult.saved,
    );
    expect(
      await source.save(
        const TableChanges(
          edited: {
            1: ['Bruno', 'new@x.pt', '', '', '', ''],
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
            1: ['Bruno', 'b@x.pt', '', '', '', ''],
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
            ['Carla', 'c@x.pt', '', '', '', ''],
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
            ['Carla', 'c@x.pt', '', '', '', ''],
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
            ['', 'c@x.pt', '', '', '', ''],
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

  test('shows list properties as multi-select cells', () async {
    files = {
      'notes/keywords.typ': replaceNoteHeader(
        '',
        const NoteMetadataDraft(
          id: 'keywords',
          title: 'Keywords',
          kind: 'person',
          properties: {'keywords': ['a', 'b']},
        ),
      ),
    };
    final table = await makeSource().load();
    final index = table.columns.indexWhere((column) => column.name == 'keywords');
    expect(table.columns[index].type, ColumnType.multiSelect);
    expect(table.columns[index].multiple, isTrue);
    expect(table.rows.single[index], 'a, b');
  });

  test('keeps scalar property types', () async {
    files = {
      'notes/scalars.typ': replaceNoteHeader(
        '',
        const NoteMetadataDraft(
          id: 'scalars',
          title: 'Scalars',
          kind: 'person',
          properties: {'price': 12.5, 'ok': true},
        ),
      ),
    };
    final table = await makeSource().load();
    final price = table.columns.indexWhere((column) => column.name == 'price');
    final ok = table.columns.indexWhere((column) => column.name == 'ok');
    expect(table.columns[price].type, ColumnType.number);
    expect(table.columns[ok].type, ColumnType.checkbox);
    expect(table.rows.single[price], '12.5');
    expect(table.rows.single[ok], 'true');
  });

  test('uses ontology slots for types, links, options, and managed fields', () async {
    final ontology = Ontology([
      kCoreOntology,
      {
        'classes': {
          'gadget': {
            'is_a': 'thing',
            'fields': ['tier', 'owner', 'members', 'id_tag'],
          },
        },
        'slots': {
          'tier': {'options': ['a', 'b'], 'max': 1},
          'owner': {'type': 'entity', 'range': 'organization', 'max': 1},
          'members': {'type': 'entity', 'range': 'person'},
          'id_tag': {'managed': true},
        },
      },
    ]);
    files = {
      'notes/gadget.typ': replaceNoteHeader(
        '',
        const NoteMetadataDraft(
          id: 'gadget',
          title: 'Gadget',
          kind: 'gadget',
          properties: {
            'tier': 'a',
            'owner': '[[Acme]]',
            'members': ['[[Ana]]', '[[Bo]]'],
          },
        ),
      ),
    };
    final table = await makeSource(kind: 'gadget', ontology: ontology).load();
    TableColumn column(String name) => table.columns.singleWhere((c) => c.name == name);
    String cell(String name) => table.rows.single[table.columns.indexOf(column(name))];
    expect(column('tier').type, ColumnType.select);
    expect(column('tier').options, containsAll(['a', 'b']));
    expect(column('owner').type, ColumnType.entity);
    expect(column('owner').range, 'organization');
    expect(column('owner').multiple, isFalse);
    expect(cell('owner'), 'Acme');
    expect(column('members').type, ColumnType.entity);
    expect(column('members').multiple, isTrue);
    expect(cell('members'), 'Ana, Bo');
    expect(column('id_tag').readOnly, isTrue);
  });

  test('returns source paths and no locked rows', () async {
    final table = await source.load();
    expect(table.rowPaths, ['notes/ana.typ', 'notes/bruno.typ']);
    expect(table.lockedRows, isEmpty);
  });

  test('uses core article columns and types by default', () async {
    files = {
      'articles/a.typ': replaceNoteHeader(
        '',
        const NoteMetadataDraft(
          id: 'article',
          title: 'A',
          kind: 'article',
          properties: {'status': 'unread', 'url': 'https://a.org/x'},
        ),
      ),
    };
    final table = await makeSource(kind: 'article').load();
    expect(table.columns.map((column) => column.name).take(6), [
      'Title', 'status', 'relevance', 'rating', 'finished', 'url',
    ]);
    final status = table.columns.singleWhere((column) => column.name == 'status');
    final url = table.columns.singleWhere((column) => column.name == 'url');
    expect(status.type, ColumnType.select);
    expect(url.type, ColumnType.url);
    expect(url.readOnly, isTrue);
    expect(status.readOnly, isFalse);
    expect(table.readOnly, isFalse);
  });

  test('does not expose secret properties as columns', () async {
    files = {
      'notes/secrets.typ': replaceNoteHeader(
        '',
        const NoteMetadataDraft(
          id: 'secrets',
          title: 'Secrets',
          kind: 'person',
          properties: {
            'password': 'x',
            'login_name': 'y',
            'role': 'z',
          },
        ),
      ),
    };
    final table = await makeSource().load();
    final names = table.columns.map((column) => column.name).toList();
    expect(names, contains('role'));
    expect(names, isNot(contains('password')));
    expect(names, isNot(contains('login_name')));
  });
}
