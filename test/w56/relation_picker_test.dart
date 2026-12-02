import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tylog/table/relation_picker.dart';
import 'package:tylog/widgets/ds/ds.dart';
import 'package:tylog_core/table.dart';
import 'package:tylog_core/tylog_core.dart';

final _ontology = Ontology(const [
  {
    'classes': {
      'organization': {'label': 'Organization'},
      'company': {'is_a': 'organization'},
      'person': {'label': 'Person'},
    },
  },
]);

NoteRef _note(String id, String title, String kind) => NoteRef(
  id: id,
  path: '$id.typ',
  title: title,
  kind: kind,
  outgoingLinks: const [],
);

final _notes = [
  _note('org1', 'Acme', 'organization'),
  _note('company1', 'Northwind', 'company'),
  _note('person1', 'Ada', 'person'),
  _note('note1', 'A note', 'note'),
  _note('daily1', 'A day', 'daily'),
];

void main() {
  group('relationCandidates', () {
    test('range includes its subclasses and excludes other kinds', () {
      final result = relationCandidates(
        _notes,
        _ontology,
        const TableColumn(
          'organization',
          ColumnType.entity,
          range: 'organization',
          multiple: true,
        ),
        '',
      );
      expect(result.map((note) => note.id), ['org1', 'company1']);
    });

    test('excludes linked ids but does not resolve linked titles', () {
      final byId = relationCandidates(
        _notes,
        _ontology,
        const TableColumn(
          'organization',
          ColumnType.entity,
          range: 'organization',
        ),
        '[[org1|Acme]]',
      );
      final byTitle = relationCandidates(
        _notes,
        _ontology,
        const TableColumn(
          'organization',
          ColumnType.entity,
          range: 'organization',
        ),
        '[[Acme]]',
      );
      expect(byId.map((note) => note.id), ['company1']);
      expect(byTitle.map((note) => note.id), ['org1', 'company1']);
    });

    test('unranged fields include non-structural kinds', () {
      final result = relationCandidates(
        _notes,
        _ontology,
        const TableColumn('related', ColumnType.entity),
        '',
      );
      // sorted by title: Acme, Ada, Northwind
      expect(result.map((note) => note.id), ['org1', 'person1', 'company1']);
    });

    test('sorts case-insensitively and omits empty ids', () {
      final notes = [
        _note('z', 'zebra', 'organization'),
        _note('a', 'apple', 'organization'),
        _note('m', 'Mango', 'organization'),
        _note('', 'Apricot', 'organization'),
      ];
      final result = relationCandidates(
        notes,
        _ontology,
        const TableColumn(
          'organization',
          ColumnType.entity,
          range: 'organization',
        ),
        '',
      );
      expect(result.map((note) => note.title), ['apple', 'Mango', 'zebra']);
    });
  });

  group('pickRelation', () {
    Future<({Future<NoteRef?> result, int Function() createCalls})> openPicker(
      WidgetTester tester, {
      Size size = const Size(800, 600),
      Rect? anchor,
      Future<NoteRef?> Function(String title)? create,
    }) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      Future<NoteRef?>? result;
      var calls = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: tyLogTheme(Brightness.light),
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => result = pickRelation(
                  context,
                  column: const TableColumn(
                    'organization',
                    ColumnType.entity,
                    label: 'Organization',
                  ),
                  candidates: _notes,
                  create: (title) {
                    calls++;
                    return create?.call(title) ?? Future.value(null);
                  },
                  anchor: anchor,
                ),
                child: const Text('Open picker'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open picker'));
      await tester.pumpAndSettle();
      return (result: result!, createCalls: () => calls);
    }

    testWidgets('small screen opens a headed bottom sheet without hint', (
      tester,
    ) async {
      await openPicker(tester);
      expect(find.byType(BottomSheet), findsOneWidget);
      // 'Organization' is also the subtitle of a row: look for the header.
      expect(
        find.ancestor(
          of: find.text('Organization'),
          matching: find.byWidgetPredicate(
            (w) => w is Semantics && w.properties.header == true,
          ),
        ),
        findsOneWidget,
      );
      expect(find.text('Dismiss to use no filter'), findsNothing);
    });

    testWidgets('popover only opens with an anchor on a wide screen', (
      tester,
    ) async {
      final anchor = Rect.fromLTWH(100, 100, 48, 48);
      await openPicker(tester, size: const Size(1280, 800), anchor: anchor);
      expect(find.byKey(const ValueKey('note-picker-popover')), findsOneWidget);
      expect(find.byType(BottomSheet), findsNothing);
    });

    testWidgets('wide screen without anchor opens a sheet', (tester) async {
      await openPicker(tester, size: const Size(1280, 800));
      expect(find.byType(BottomSheet), findsOneWidget);
      expect(find.byKey(const ValueKey('note-picker-popover')), findsNothing);
    });

    testWidgets('narrow screen with anchor opens a sheet', (tester) async {
      await openPicker(tester, anchor: Rect.fromLTWH(100, 100, 48, 48));
      expect(find.byType(BottomSheet), findsOneWidget);
      expect(find.byKey(const ValueKey('note-picker-popover')), findsNothing);
    });

    testWidgets('tapping a note returns that note', (tester) async {
      final picker = await openPicker(tester);
      await tester.tap(find.text('Acme'));
      await tester.pumpAndSettle();
      expect(await picker.result, same(_notes.first));
    });

    testWidgets('typed unmatched title creates once and returns created note', (
      tester,
    ) async {
      final created = _note('new', 'Quill Gui', 'organization');
      final picker = await openPicker(tester, create: (_) async => created);
      await tester.enterText(find.byType(TextField), 'Quill Gui');
      await tester.pumpAndSettle();
      expect(find.text("Create 'Quill Gui'"), findsOneWidget);
      await tester.tap(find.text("Create 'Quill Gui'"));
      await tester.pumpAndSettle();
      expect(picker.createCalls(), 1);
      expect(await picker.result, same(created));
    });

    testWidgets('exact title in another case has no create row', (
      tester,
    ) async {
      await openPicker(tester);
      await tester.enterText(find.byType(TextField), 'aCmE');
      await tester.pumpAndSettle();
      expect(find.text("Create 'aCmE'"), findsNothing);
      expect(
        find.descendant(of: find.byType(ListTile), matching: find.text('Acme')),
        findsOneWidget,
      );
    });

    testWidgets('dismissing returns null without creating', (tester) async {
      final picker = await openPicker(tester);
      await tester.tapAt(const Offset(20, 20));
      await tester.pumpAndSettle();
      expect(await picker.result, isNull);
      expect(picker.createCalls(), 0);
    });
  });
}
