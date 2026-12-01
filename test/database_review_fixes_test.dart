import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tylog/table/database_controller.dart';
import 'package:tylog/table/database_screen.dart';
import 'package:tylog_core/table.dart';
import 'package:tylog/table/typed_property.dart';
import 'package:tylog/models.dart';

class _MemorySource implements TableSource {
  _MemorySource(this.data);
  TableData data;
  final saves = <TableChanges>[];
  int loads = 0;
  @override
  Future<TableData> load() async {
    loads++;
    return data;
  }

  @override
  Future<SaveResult> save(TableChanges changes) async {
    saves.add(changes);
    final rows = data.rows.map(List<String>.of).toList();
    for (final entry in changes.edited.entries) {
      rows[entry.key] = List.of(entry.value);
    }
    data = TableData(
      title: data.title,
      columns: data.columns,
      rows: changes.allRows ?? rows,
      fixedColumns: data.fixedColumns,
    );
    return SaveResult.saved;
  }

  @override
  Future<String?> saveCopy(TableChanges changes) async => '/copy.csv';
  @override
  TableSettings get settings => const TableSettings();
  @override
  Future<void> saveSettings(TableSettings settings) async {}
}

TableData _data({bool fixed = false}) => TableData(
  title: 'People',
  columns: const [
    TableColumn('Title', ColumnType.text),
    TableColumn('name', ColumnType.text),
  ],
  rows: const [
    ['First', 'old'],
    ['Second', 'other'],
  ],
  fixedColumns: fixed,
);

void main() {
  group('noteLockReason', () {
    NoteRef note(String path, [Map<String, Object?> properties = const {}]) =>
        NoteRef(
          id: path,
          path: path,
          title: 'Note',
          kind: 'note',
          properties: properties,
          outgoingLinks: const [],
        );

    test('reports extension, pack, and Open Lab Twin locks', () {
      expect(noteLockReason(note('ext/imported.typ'), {}), 'ext');
      expect(
        noteLockReason(note('notes/packed.typ'), {'notes/packed.typ'}),
        'pack',
      );
      expect(
        noteLockReason(note('notes/lab.typ', {'source': 'openlabtwin'}), {}),
        'openlabtwin',
      );
      expect(noteLockReason(note('notes/ordinary.typ'), {}), isNull);
    });
  });

  testWidgets('peek saves text still being typed before Next record', (
    tester,
  ) async {
    final source = _MemorySource(_data());
    final controller = DatabaseController(source);
    await controller.load();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DatabaseScreen(
            controller: controller,
            title: 'People',
            icon: Icons.people,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('First'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('old'));
    await tester.pump();
    await tester.enterText(find.byKey(const Key('property-edit')), 'typed');
    await tester.tap(find.byTooltip('Next record'));
    await tester.pumpAndSettle();
    expect(source.saves.single.edited[0], ['First', 'typed']);
  });

  testWidgets('closing the peek saves text still being typed', (tester) async {
    final source = _MemorySource(_data());
    final controller = DatabaseController(source);
    await controller.load();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DatabaseScreen(
            controller: controller,
            title: 'People',
            icon: Icons.people,
          ),
        ),
      ),
    );
    await tester.tap(find.text('First'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('old'));
    await tester.pump();
    await tester.enterText(find.byKey(const Key('property-edit')), 'typed');
    Navigator.of(tester.element(find.byType(BottomSheet))).pop();
    await tester.pumpAndSettle();
    expect(source.saves.single.edited[0], ['First', 'typed']);
  });

  testWidgets('reload dismisses a peek without committing its stale draft', (
    tester,
  ) async {
    final source = _MemorySource(_data());
    final controller = DatabaseController(source);
    await controller.load();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DatabaseScreen(
            controller: controller,
            title: 'People',
            icon: Icons.people,
          ),
        ),
      ),
    );
    await tester.tap(find.text('First'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('old'));
    await tester.pump();
    await tester.enterText(find.byKey(const Key('property-edit')), 'stale');
    await controller.reload();
    await tester.pumpAndSettle();
    expect(find.byTooltip('Next record'), findsNothing);
    expect(source.saves, isEmpty);
  });

  testWidgets('kind dates use ISO and file dates follow the column format', (
    tester,
  ) async {
    for (final (fixed, existing, expected) in <(bool, String, RegExp)>[
      (true, '', RegExp(r'^\d{4}-\d{2}-\d{2}$')),
      (false, '05/12/2026', RegExp(r'^\d{2}/\d{2}/\d{4}$')),
    ]) {
      final source = _MemorySource(
        TableData(
          title: 'Dates',
          columns: const [
            TableColumn('Title', ColumnType.text),
            TableColumn('date', ColumnType.date),
          ],
          rows: [
            ['Entry', existing],
          ],
          fixedColumns: fixed,
        ),
      );
      final controller = DatabaseController(source);
      await controller.load();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: DatabaseScreen(
              controller: controller,
              title: 'Dates',
              icon: Icons.event,
            ),
          ),
        ),
      );
      await tester.tap(find.text('Entry'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(existing.isEmpty ? '+ add' : existing));
      await tester.pumpAndSettle();
      await tester.tap(find.text('20').last);
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      Navigator.of(tester.element(find.byType(BottomSheet))).pop();
      await tester.pumpAndSettle();
      expect(source.saves.single.edited[0]![1], matches(expected));
    }
  });

  testWidgets('the last visible field cannot be hidden', (tester) async {
    final controller = DatabaseController(_MemorySource(_data()));
    await controller.load();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DatabaseScreen(
            controller: controller,
            title: 'People',
            icon: Icons.people,
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('database-more')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Display…'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<SwitchListTile>(find.byType(SwitchListTile)).onChanged,
      isNull,
    );
  });

  testWidgets('DatabaseScreen accepts a leading widget for its title row', (
    tester,
  ) async {
    final controller = DatabaseController(_MemorySource(_data()));
    await controller.load();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DatabaseScreen(
            controller: controller,
            title: 'People',
            icon: Icons.people,
            leading: const BackButton(),
          ),
        ),
      ),
    );
    expect(find.byType(BackButton), findsOneWidget);
  });

  testWidgets('search follows the replacement controller and its results', (
    tester,
  ) async {
    final first = DatabaseController(_MemorySource(_data()));
    await first.load();
    first.setView(
      const DatabaseView(id: 'names', name: 'Names', fields: ['name']),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DatabaseScreen(
            controller: first,
            title: 'People',
            icon: Icons.people,
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('database-search')));
    await tester.pump();
    await tester.enterText(find.byType(TextField), 'Second');
    final second = DatabaseController(_MemorySource(_data()));
    await second.load();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DatabaseScreen(
            controller: second,
            title: 'People',
            icon: Icons.people,
          ),
        ),
      ),
    );
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      'Second',
    );
    expect(second.search, 'Second');
    expect(find.text('First'), findsNothing);
    expect(find.text('Second'), findsOneWidget);
    expect(second.view.fields, ['name']);
  });
}
