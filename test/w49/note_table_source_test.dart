import 'package:flutter_test/flutter_test.dart';
import 'package:tylog/controlled_editor.dart'
    show typstTableCells, typstTableFromRows;
import 'package:tylog/rich_editor.dart';
import 'package:tylog/table/note_table_source.dart';
import 'package:tylog_core/table.dart';

import '../w48/typst_compile.dart';

const _source =
    'intro\n\n#table(columns: 2, [*Name*], [*Qty*], [apples], [3], [pears], [5])\n\nend';

const _mixedBoldSource = '''#table(
  columns: 2,
  [Name], [*Qty*],
  [*Ann*], [1],
  [Bob], [2],
)''';

TyLogEditingController _controller(String source) => TyLogEditingController(
  source: source,
  onSourceChanged: (_) {},
  onError: (_) {},
  onProtectedTap: (_) {},
);

// A `#table(...)` is a whole protected block (see editing_controller.dart:1931).
String _tableId(TyLogEditingController controller) => controller.document.blocks
    .firstWhere(
      (block) =>
          block.isProtected &&
          block.originalSource.trimLeft().startsWith('#table('),
    )
    .id;

Future<(TyLogEditingController, NoteTableSource, String)> _loadNoteTable(
  String text,
) async {
  final controller = _controller(text);
  final id = _tableId(controller);
  final source = NoteTableSource(
    controller: controller,
    blockId: id,
    notePath: 'notes/table.typ',
  );
  await source.load();
  return (controller, source, id);
}

void main() {
  test('saving one mixed-bold cell preserves the complete source', () async {
    final (controller, source, id) = await _loadNoteTable(_mixedBoldSource);
    addTearDown(controller.dispose);

    expect(
      await source.save(
        const TableChanges(
          edited: {
            1: ['Bob', '3'],
          },
        ),
      ),
      SaveResult.saved,
    );
    expect(
      controller.protectedSource(id),
      _mixedBoldSource.replaceFirst('[2]', '[3]'),
    );
  });

  test('editing a bold body cell keeps it bold', () async {
    final (controller, source, id) = await _loadNoteTable(_mixedBoldSource);
    addTearDown(controller.dispose);

    await source.save(
      const TableChanges(
        edited: {
          0: ['Anna', '1'],
        },
      ),
    );

    expect(
      controller.protectedSource(id),
      _mixedBoldSource.replaceFirst('[*Ann*]', '[*Anna*]'),
    );
  });

  test('adding a row leaves all existing source lines unchanged', () async {
    final (controller, source, id) = await _loadNoteTable(_mixedBoldSource);
    addTearDown(controller.dispose);

    await source.save(
      const TableChanges(
        added: [
          ['Cy', '5'],
        ],
      ),
    );

    expect(
      controller.protectedSource(id),
      _mixedBoldSource.replaceFirst(
        '  [Bob], [2],\n)',
        '  [Bob], [2],\n  [Cy], [5],\n)',
      ),
    );
  });

  test('deleting a row leaves the header and other row unchanged', () async {
    final (controller, source, id) = await _loadNoteTable(_mixedBoldSource);
    addTearDown(controller.dispose);

    await source.save(const TableChanges(deleted: {0}));

    expect(
      controller.protectedSource(id),
      _mixedBoldSource.replaceFirst('  [*Ann*], [1],\n', ''),
    );
  });

  test('renaming a header preserves each cell bold style', () async {
    final (controller, source, id) = await _loadNoteTable(_mixedBoldSource);
    addTearDown(controller.dispose);

    await source.save(
      const TableChanges(
        header: ['Person', 'Qty'],
        allRows: [
          ['Ann', '1'],
          ['Bob', '2'],
        ],
      ),
    );

    expect(
      controller.protectedSource(id),
      _mixedBoldSource.replaceFirst(
        '  [Name], [*Qty*],',
        '  [Person], [*Qty*],',
      ),
    );
  });

  test(
    'adding a column preserves old styles and gives new cells defaults',
    () async {
      final (controller, source, id) = await _loadNoteTable(_mixedBoldSource);
      addTearDown(controller.dispose);

      await source.save(
        const TableChanges(
          header: ['Name', 'Qty', 'Note'],
          allRows: [
            ['Ann', '1', ''],
            ['Bob', '2', ''],
          ],
        ),
      );

      expect(controller.protectedSource(id), '''#table(
  columns: 3,
  [Name], [*Qty*], [Note],
  [*Ann*], [1], [],
  [Bob], [2], [],
)''');
    },
  );

  test('deleting a column retains the remaining column style', () async {
    final (controller, source, id) = await _loadNoteTable(_mixedBoldSource);
    addTearDown(controller.dispose);

    await source.save(
      const TableChanges(
        header: ['Qty'],
        allRows: [
          ['1'],
          ['2'],
        ],
      ),
    );

    expect(controller.protectedSource(id), '''#table(
  columns: 1,
  [*Qty*],
  [1],
  [2],
)''');
  });

  test(
    'app-generated table remains byte-identical except edited cell',
    () async {
      const appSource = '''#table(
  columns: 2,
  [*Name*], [*Qty*],
  [Ann], [1],
  [Bob], [2],
)''';
      final (controller, source, id) = await _loadNoteTable(appSource);
      addTearDown(controller.dispose);

      await source.save(
        const TableChanges(
          edited: {
            1: ['Bob', '3'],
          },
        ),
      );

      expect(
        controller.protectedSource(id),
        appSource.replaceFirst('[2]', '[3]'),
      );
    },
  );

  testWidgets('note table source loads and saves table edits', (tester) async {
    final controller = _controller(_source);
    addTearDown(controller.dispose);
    final source = NoteTableSource(
      controller: controller,
      blockId: _tableId(controller),
      notePath: 'notes/groceries.typ',
    );

    final table = await source.load();
    expect(table.title, 'groceries');
    expect(table.columns.map((column) => column.name), ['Name', 'Qty']);
    expect(
      table.columns.every((column) => column.type == ColumnType.text),
      isTrue,
    );
    expect(table.rows, [
      ['apples', '3'],
      ['pears', '5'],
    ]);

    expect(
      await source.save(
        const TableChanges(
          edited: {
            1: ['pears', '7'],
          },
        ),
      ),
      SaveResult.saved,
    );
    final saved = controller.document.toSource();
    expect(saved, contains('[pears], [7]'));
    expect(saved, startsWith('intro'));
    expect(saved, endsWith('end'));
    await expectTypstCompiles(tester, saved);
  });

  test('table row conversion preserves cells and bold headers', () {
    const header = ['Name', 'Qty'];
    const rows = [
      ['apples', '3'],
      ['pears', '5'],
    ];
    expect(typstTableCells(typstTableFromRows(header, rows)), [
      [('Name', true), ('Qty', true)],
      [('apples', false), ('3', false)],
      [('pears', false), ('5', false)],
    ]);

    const specialRows = [
      ['right] bracket', '#tag'],
    ];
    expect(
      typstTableCells(
        typstTableFromRows(header, specialRows),
      )!.last.map((cell) => cell.$1),
      specialRows.single,
    );
  });

  test('article notes and unsupported tables are read-only', () async {
    final controller = _controller(_source);
    addTearDown(controller.dispose);
    final article = await NoteTableSource(
      controller: controller,
      blockId: _tableId(controller),
      notePath: 'articles/x.typ',
    ).load();
    expect(article.readOnly, isTrue);

    final unsupportedController = _controller('#table(stroke: none, [a])');
    addTearDown(unsupportedController.dispose);
    final unsupported = await NoteTableSource(
      controller: unsupportedController,
      blockId: _tableId(unsupportedController),
      notePath: 'notes/x.typ',
    ).load();
    expect(unsupported.readOnly, isTrue);
    expect(unsupported.notice, isNotNull);
  });

  test('detects source changes and does not offer a copy', () async {
    final controller = _controller(_source);
    addTearDown(controller.dispose);
    final source = NoteTableSource(
      controller: controller,
      blockId: _tableId(controller),
      notePath: 'notes/groceries.typ',
    );
    await source.load();
    controller.replaceProtected(
      _tableId(controller),
      '#table(columns: 2, [x], [y])',
    );
    expect(await source.save(const TableChanges()), SaveResult.changedOnDisk);
    expect(await source.saveCopy(const TableChanges()), isNull);
  });

  testWidgets('a second save from the same screen still saves', (tester) async {
    final controller = _controller(_source);
    addTearDown(controller.dispose);
    final source = NoteTableSource(
      controller: controller,
      blockId: _tableId(controller),
      notePath: 'notes/groceries.typ',
    );
    await source.load();
    expect(
      await source.save(
        const TableChanges(
          edited: {
            0: ['apples', '4'],
          },
        ),
      ),
      SaveResult.saved,
    );
    expect(
      await source.save(
        const TableChanges(
          edited: {
            1: ['pears', '9'],
          },
        ),
      ),
      SaveResult.saved,
    );
    final text = controller.document.toSource();
    expect(text, contains('[apples], [4]'));
    expect(text, contains('[pears], [9]'));
  });
}
