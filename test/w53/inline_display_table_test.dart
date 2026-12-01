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
}
