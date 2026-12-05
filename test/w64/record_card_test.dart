import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tylog/widgets/whiteboard.dart';
import 'package:tylog_core/tylog_core.dart';

import '../support/temp_dir.dart';

void main() {
  late Directory dir;
  setUp(() async => dir = await Directory.systemTemp.createTemp('record-card'));
  tearDown(() => deleteTempDir(dir));

  Future<void> pump(WidgetTester tester, List<BoardCard> cards) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Whiteboard(
          board: Board(id: 'rc', title: 'RC', layout: 'free', cards: cards),
          storage: LocalVaultStorage(dir),
          index: null,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));
  }

  testWidgets('record card shows title, rows and a divider per section', (
    tester,
  ) async {
    await pump(tester, const [
      BoardCard(
        id: 'r1',
        type: 'record',
        text: 'Person',
        extra: {
          'rows': ['id: int', 'name: text'],
          'sections': [1],
        },
      ),
    ]);
    expect(find.text('Person'), findsOneWidget);
    expect(find.text('id: int'), findsOneWidget);
    expect(find.text('name: text'), findsOneWidget);
    expect(find.byKey(const ValueKey('record-divider-r1-1')), findsOneWidget);
    expect(find.text('missing'), findsNothing);
  });

  testWidgets('note card without a ref draws its text', (tester) async {
    await pump(tester, const [
      BoardCard(id: 'n1', type: 'note', text: 'Start node'),
    ]);
    expect(find.text('Start node'), findsOneWidget);
    expect(find.text('missing'), findsNothing);
  });
}
