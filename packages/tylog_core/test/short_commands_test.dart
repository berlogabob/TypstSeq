import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:test/test.dart';
import 'package:tylog_core/tylog_core.dart';

// SC.3 (ADR 0005): extensions declare short commands as data.
Map<String, Uint8List> pack(Object? commands) {
  Uint8List b(String s) => Uint8List.fromList(utf8.encode(s));
  final note = b('= Lesson\n');
  return {
    'notes/1.typ': note,
    'manifest.json': b(
      jsonEncode({
        'schema': 1,
        'id': 'chem',
        'name': 'Chemistry',
        'version': '1',
        'commands': commands,
        'files': [
          {'path': 'notes/1.typ', 'sha256': sha256.convert(note).toString()},
        ],
      }),
    ),
  };
}

void main() {
  test('built-in commands: OLT loan, GitHub issues, the four PT tags', () {
    expect(builtInShortCommands.map((c) => '${c.extension}:${c.name}'), [
      'olt:loan',
      'github:bug',
      'github:featurerequest',
      'github:feature',
      'pt:pt',
      'pt:pt-audio',
      'pt:pt-ask',
      'pt:pt-ask-audio',
    ]);
    expect(
      builtInShortCommands.every(
        (c) => c.help.isNotEmpty && c.writes.isNotEmpty,
      ),
      isTrue,
    );
  });

  test('malformed commands are refused with a reason', () {
    Object? reason(Object? json) {
      try {
        parseShortCommands(json, extension: 'x', extensionName: 'X');
        return null;
      } on FormatException catch (e) {
        return e.message;
      }
    }

    expect(reason(null), isNull);
    expect(reason('x'), 'commands must be a list');
    expect(
      reason([
        {'name': 'Bad', 'help': 'h', 'writes': 'w'},
      ]),
      'Command name must match [a-z][a-z0-9-]',
    );
    expect(
      reason([
        {'name': 'done', 'help': 'h', 'writes': 'w'},
      ]),
      'Command name is reserved: done',
    );
    expect(
      reason([
        {'name': 'x', 'help': '', 'writes': 'w'},
      ]),
      'Command x needs help (up to 120 characters)',
    );
    expect(
      reason([
        {'name': 'x', 'help': 'h', 'writes': 'a\nb'},
      ]),
      'Command x needs one line of writes',
    );
    expect(
      reason([
        {'name': 'x', 'help': 'h', 'writes': 'w'},
        {'name': 'x', 'help': 'h', 'writes': 'w'},
      ]),
      'Duplicate command: x',
    );
    expect(
      () => ModulePack.parse(
        pack([
          {'name': 'BAD'},
        ]),
      ),
      throwsFormatException,
    );
  });

  test(
    'an installed pack adds its commands; built-ins keep their names',
    () async {
      final dir = await Directory.systemTemp.createTemp('short_commands_');
      addTearDown(() => dir.delete(recursive: true));
      final storage = LocalVaultStorage(dir);
      final parsed = ModulePack.parse(
        pack([
          {
            'name': 'element',
            'help': 'Link a chemical element',
            'writes': '#element ',
            'example': 'Today: #element Fe',
          },
          {'name': 'loan', 'help': 'Not this one', 'writes': 'x'},
        ]),
      );
      await installModule(storage, parsed, DateTime.utc(2026, 12, 11));
      final commands = await loadShortCommands(storage);
      expect(commands.map((c) => c.name), [
        'loan',
        'bug',
        'featurerequest',
        'feature',
        'pt',
        'pt-audio',
        'pt-ask',
        'pt-ask-audio',
        'element',
      ]);
      expect(commands.first.extension, 'olt');
      expect(commands.last.extensionName, 'Chemistry');
      expect(
        shortCommandsHelp([commands.first, commands.last]),
        'OpenLabTwin\n'
        '/loan: Lend equipment: who, then the items. Writes "/loan". '
        'Example: - 17:38 student Petya 20262033 /loan esp32, ultrasonic sensor\n'
        '\n'
        'Chemistry\n'
        '/element: Link a chemical element. Writes "#element". '
        'Example: Today: #element Fe\n',
      );
    },
  );

  test('no modules folder: only the built-ins', () async {
    final dir = await Directory.systemTemp.createTemp('short_commands_');
    addTearDown(() => dir.delete(recursive: true));
    expect(
      (await loadShortCommands(LocalVaultStorage(dir))).length,
      builtInShortCommands.length,
    );
  });
}
