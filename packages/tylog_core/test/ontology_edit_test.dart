import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';
import 'package:tylog_core/tylog_core.dart';

void main() {
  late Directory root;
  late LocalVaultStorage storage;
  const userPath = '$ontologyDir/user.json';

  setUp(() async {
    root = await Directory.systemTemp.createTemp('tylog-ontology-edit-');
    storage = LocalVaultStorage(root);
  });

  tearDown(() => root.delete(recursive: true));

  Future<Map<String, dynamic>> readUser() async =>
      jsonDecode(await storage.readText(userPath)) as Map<String, dynamic>;

  test('adds a default string field to the user ontology', () async {
    expect(
      await addOntologyField(storage, kind: 'person', key: 'phone'),
      AddFieldStatus.added,
    );
    final user = await readUser();
    expect(user['schema'], 1);
    expect(user['id'], 'user');
    expect(user['classes']['person']['fields'], [
      ...Ontology.core.fieldsFor('person'),
      'phone',
    ]);
    expect(user['slots']['phone'], {
      'domain': ['person'],
    });
    final ontology = (await loadOntology(storage)).ontology;
    expect(ontology.fieldsFor('person'), ['email', 'link', 'phone']);
    expect(ontology.slotFor('person', 'phone'), isNotNull);
  });

  test('writes typed fields and labels while preserving field order', () async {
    await addOntologyField(storage, kind: 'person', key: 'phone');
    await addOntologyField(
      storage,
      kind: 'person',
      key: 'age',
      type: 'number',
      label: 'Last contact',
    );
    await addOntologyField(
      storage,
      kind: 'person',
      key: 'newsletter',
      type: 'boolean',
    );
    final user = await readUser();
    expect(user['classes']['person']['fields'], [
      ...Ontology.core.fieldsFor('person'),
      'phone',
      'age',
      'newsletter',
    ]);
    expect(user['slots']['age'], {
      'type': 'number',
      'label': 'Last contact',
      'domain': ['person'],
    });
    expect(user['slots']['newsletter'], {
      'type': 'boolean',
      'domain': ['person'],
    });
  });

  test('writes select and entity facets with cardinality', () async {
    await addOntologyField(
      storage,
      kind: 'person',
      key: 'role',
      options: ['Engineer', 'Designer'],
    );
    expect((await readUser())['slots']['role'], {
      'options': ['Engineer', 'Designer'],
      'max': 1,
      'domain': ['person'],
    });
    await addOntologyField(
      storage,
      kind: 'person',
      key: 'roles',
      options: ['Engineer', 'Designer'],
      multiple: true,
    );
    expect((await readUser())['slots']['roles'], {
      'options': ['Engineer', 'Designer'],
      'domain': ['person'],
    });

    await addOntologyField(
      storage,
      kind: 'person',
      key: 'org',
      type: 'entity',
      range: 'organization',
    );
    expect((await readUser())['slots']['org'], {
      'type': 'entity',
      'range': 'organization',
      'max': 1,
      'domain': ['person'],
    });
    await addOntologyField(
      storage,
      kind: 'person',
      key: 'orgs',
      type: 'entity',
      range: 'organization',
      multiple: true,
    );
    expect((await readUser())['slots']['orgs'], {
      'type': 'entity',
      'range': 'organization',
      'domain': ['person'],
    });
  });

  test('is idempotent and reports conflicts without changing the file', () async {
    await addOntologyField(storage, kind: 'person', key: 'phone');
    final original = await storage.readText(userPath);
    expect(
      await addOntologyField(storage, kind: 'person', key: 'phone'),
      AddFieldStatus.exists,
    );
    expect(await storage.readText(userPath), original);
    expect(
      await addOntologyField(
        storage,
        kind: 'person',
        key: 'phone',
        type: 'number',
      ),
      AddFieldStatus.conflict,
    );
    expect(await storage.readText(userPath), original);
    expect(
      await addOntologyField(storage, kind: 'person', key: 'part_of'),
      AddFieldStatus.conflict,
    );
    expect(
      await addOntologyField(
        storage,
        kind: 'person',
        key: 'part_of',
        type: 'entity',
      ),
      AddFieldStatus.exists,
    );
  });

  test('validates field keys', () async {
    for (final key in ['Phone', 'my field', '1x', '', 'a-b']) {
      expect(
        await addOntologyField(storage, kind: 'person', key: key),
        AddFieldStatus.invalidKey,
        reason: key,
      );
    }
    expect(
      await addOntologyField(storage, kind: 'person', key: 'phone_2'),
      AddFieldStatus.added,
    );
  });

  test('creates unknown kinds and merges existing user ontology data', () async {
    await storage.writeText(
      userPath,
      jsonEncode({
        'schema': 1,
        'id': 'user',
        'extra': {'kept': true},
        'classes': {
          'club': {'label': 'Club', 'fields': ['old']},
          'other': {'is_a': 'place', 'fields': ['address']},
        },
        'slots': {
          'old': {'type': 'date'},
          'other_field': {'options': ['a']},
        },
      }),
    );
    await addOntologyField(storage, kind: 'club', key: 'x');
    final user = await readUser();
    expect(user['classes']['club'], {
      'label': 'Club',
      'is_a': 'thing',
      'fields': ['old', 'x'],
    });
    expect(user['classes']['other'], {
      'is_a': 'place',
      'fields': ['address'],
    });
    expect(user['slots']['old'], {'type': 'date'});
    expect(user['slots']['other_field'], {'options': ['a']});
    expect(user['extra'], {'kept': true});
  });

  test('does not overwrite malformed or unsupported user ontology files', () async {
    await storage.writeText(userPath, 'not json');
    expect(
      await addOntologyField(storage, kind: 'person', key: 'phone'),
      AddFieldStatus.failed,
    );
    expect(await storage.readText(userPath), 'not json');

    const schemaTwo = '{"schema":2}';
    await storage.writeText(userPath, schemaTwo);
    expect(
      await addOntologyField(storage, kind: 'person', key: 'phone'),
      AddFieldStatus.failed,
    );
    expect(await storage.readText(userPath), schemaTwo);
  });

  test('user slot labels override labels from pack documents', () async {
    await storage.writeText(
      '$ontologyDir/pack.json',
      jsonEncode({
        'schema': 1,
        'id': 'pack',
        'slots': {
          'phone': {'label': 'Pack'},
        },
      }),
    );
    await addOntologyField(
      storage,
      kind: 'person',
      key: 'phone',
      label: 'Personal phone',
    );
    final ontology = (await loadOntology(storage)).ontology;
    expect(ontology.slotFor('person', 'phone')?['label'], 'Personal phone');
  });
}
