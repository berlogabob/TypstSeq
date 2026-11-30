import 'package:flutter_test/flutter_test.dart';
import 'package:tylog/controlled_editor.dart'
    show typstTableCells, typstTableFromRows;
import 'package:tylog/rich_editor.dart';
import 'package:tylog/table/note_table_source.dart';
import 'package:tylog_core/table.dart';

import '../w48/typst_compile.dart';

const _source =
    'intro\n\n#table(columns: 2, [*Name*], [*Qty*], [apples], [3], [pears], [5])\n\nend';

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

void main() {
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
