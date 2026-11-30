import 'package:flutter_test/flutter_test.dart';
import 'package:tylog/controlled_editor.dart'
    show typstTableCells, typstTableDisplayCells, typstTableFromRows;
import 'package:tylog/rich_editor.dart';
import 'package:tylog/table/note_table_source.dart';

const _ptSource = '''#table(columns: 2,
  table.header([Навык], [Проверка]),
  [#strong[Грамматика]], [<20/26],
  [Фразы], [ok],
)''';

const _plainSource =
    'intro\n\n#table(columns: 2, [*Name*], [*Qty*], [apples], [3], [pears], [5])\n\nend';

TyLogEditingController _controller(String source) => TyLogEditingController(
  source: source,
  onSourceChanged: (_) {},
  onError: (_) {},
  onProtectedTap: (_) {},
);

String _tableId(TyLogEditingController controller) => controller.document.blocks
    .firstWhere(
      (block) =>
          block.isProtected &&
          block.originalSource.trimLeft().startsWith('#table('),
    )
    .id;

void main() {
  test('display cells parse PT lesson table formatting', () {
    final cells = typstTableDisplayCells(_ptSource)!;
    expect(cells.map((row) => row.map((cell) => cell.$1).toList()).toList(), [
      ['Навык', 'Проверка'],
      ['Грамматика', '<20/26'],
      ['Фразы', 'ok'],
    ]);
    expect(cells.map((row) => row.map((cell) => cell.$2).toList()).toList(), [
      [true, true],
      [false, false],
      [false, false],
    ]);
  });

  test('display cells skip zero-width spacers before list markers', () {
    const source = '#table(columns: 2,\n'
        '  table.header([A], [B]),\n'
        '  [#h(0pt)+ s], [#h(0pt)1. Intro],\n'
        ')';
    final cells = typstTableDisplayCells(source)!;
    expect(cells[1].map((cell) => cell.$1), ['+ s', '1. Intro']);
  });

  test('display cells preserve underscores inside words', () {
    const source =
        '#table(columns: 3, table.header([A], [B], [C]), '
        '[snake_case_name], [_note_ x], [#strong[y]])';
    final cells = typstTableDisplayCells(source)!;
    expect(cells[1].map((cell) => cell.$1), ['snake_case_name', 'note x', 'y']);
  });

  test('display cells preserve values for supported plain tables', () {
    const header = ['Name', 'Qty'];
    const rows = [
      ['apples', '3'],
      ['pears', '5'],
    ];
    final source = typstTableFromRows(header, rows);
    final cells = typstTableCells(source)!;
    final displayCells = typstTableDisplayCells(source)!;
    expect(
      displayCells.map((row) => row.map((cell) => cell.$1).toList()).toList(),
      cells.map((row) => row.map((cell) => cell.$1).toList()).toList(),
    );
    expect(
      displayCells.map((row) => row.map((cell) => cell.$2).toList()).toList(),
      cells.map((row) => row.map((cell) => cell.$2).toList()).toList(),
    );
  });

  test(
    'PT lesson table loads with displayed cells in read-only mode',
    () async {
      final controller = _controller(_ptSource);
      addTearDown(controller.dispose);
      final table = await NoteTableSource(
        controller: controller,
        blockId: _tableId(controller),
        notePath: 'notes/x.typ',
      ).load();

      expect(table.columns.map((column) => column.name), ['Навык', 'Проверка']);
      expect(table.rows, [
        ['Грамматика', '<20/26'],
        ['Фразы', 'ok'],
      ]);
      expect(table.readOnly, isTrue);
      expect(table.notice, contains('read-only'));
    },
  );

  test('plain note table stays editable', () async {
    final controller = _controller(_plainSource);
    addTearDown(controller.dispose);
    final table = await NoteTableSource(
      controller: controller,
      blockId: _tableId(controller),
      notePath: 'notes/x.typ',
    ).load();

    expect(table.readOnly, isFalse);
  });
}
