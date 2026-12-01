import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tylog/rich_editor.dart';

const _ptSource = '''intro

#table(columns: 2,
  table.header([Навык], [Проверка]),
  [#strong[Грамматика]], [ok],
)

end''';

const _plainSource =
    '#table(columns: 2, [*Name*], [*Qty*], [apples], [3])';

TyLogEditingController _controller(
  String source, {
  void Function(String)? onProtectedTap,
}) => TyLogEditingController(
  source: source,
  onSourceChanged: (_) {},
  onError: (_) {},
  onProtectedTap: onProtectedTap ?? (_) {},
);

String _tableId(TyLogEditingController controller) => controller.document.blocks
    .firstWhere(
      (block) =>
          block.isProtected &&
          block.originalSource.trimLeft().startsWith('#table('),
    )
    .id;

Future<void> _pumpEditor(
  WidgetTester tester,
  TyLogEditingController controller,
) => tester.pumpWidget(
  MaterialApp(
    home: Scaffold(
      body: TyLogRichEditor(controller: controller, onInsert: () async {}),
    ),
  ),
);

void main() {
  testWidgets('PT table renders inline and taps its protected block', (
    tester,
  ) async {
    final tappedIds = <String>[];
    final controller = _controller(
      _ptSource,
      onProtectedTap: tappedIds.add,
    );
    addTearDown(controller.dispose);

    await _pumpEditor(tester, controller);

    expect(find.byType(Table), findsOneWidget);
    expect(find.text('Грамматика', findRichText: true), findsOneWidget);
    expect(find.text('Навык', findRichText: true), findsOneWidget);
    expect(find.text('Custom Typst', findRichText: true), findsNothing);

    await tester.tap(find.byType(Table));
    expect(tappedIds, [_tableId(controller)]);
  });

  testWidgets('plain W49 table still renders inline', (tester) async {
    final controller = _controller(_plainSource);
    addTearDown(controller.dispose);

    await _pumpEditor(tester, controller);

    expect(find.byType(Table), findsOneWidget);
    expect(find.text('Name', findRichText: true), findsOneWidget);
    expect(find.text('Qty', findRichText: true), findsOneWidget);
    expect(find.text('Custom Typst', findRichText: true), findsNothing);
  });

  testWidgets('wide inline table wraps inside the note width', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    const longSentence =
        'The research team carefully reviewed every observation from the field '
        'before preparing a clear summary for colleagues who could not attend '
        'the meeting and needed enough detail to understand the decisions made '
        'during the discussion.';
    final controller = _controller(
      '#table(columns: 3, [*Name*], [*Role*], [*Notes*], [Ana], [PhD], '
      '[$longSentence])',
    );
    addTearDown(controller.dispose);

    await _pumpEditor(tester, controller);

    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.byType(Table)).width, lessThanOrEqualTo(360));
    expect(
      find.ancestor(
        of: find.byType(Table),
        matching: find.byWidgetPredicate(
          (w) =>
              w is SingleChildScrollView && w.scrollDirection == Axis.horizontal,
        ),
      ),
      findsNothing,
    );
    expect(
      find.textContaining(
        'The research team carefully reviewed every',
        findRichText: true,
      ),
      findsOneWidget,
    );
  });

  testWidgets('a narrow column never breaks a short word (T87)', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    const longSentence =
        // The test font is a 14 dp square per letter: keep the words short so
        // the longest words of all columns fit the note width.
        'The team read all of the notes from the field and then wrote a long '
        'plain summary for the rest of the group to see';
    final controller = _controller(
      '#table(columns: 3, [*Name*], [*Role*], [*Notes*], [Azevedo], [Ok], '
      '[$longSentence], [Ok], [Ok], [$longSentence])',
    );
    addTearDown(controller.dispose);

    await _pumpEditor(tester, controller);

    expect(tester.takeException(), isNull);
    expect(
      tester.getSize(find.text('Azevedo', findRichText: true)).height,
      tester.getSize(find.text('Ok', findRichText: true).first).height,
    );
    expect(tester.getSize(find.byType(Table)).width, lessThanOrEqualTo(360));
  });
}
