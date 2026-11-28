import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tylog/app_mobile.dart';
import 'package:tylog/rich_editor.dart';
import 'package:tylog/scanner.dart';
import 'package:tylog/vault.dart';
import 'package:tylog_core/tylog_core.dart' show LocalVaultStorage;

import 'support/temp_dir.dart';

Future<void> _emptyStartup() async {}

String _page(String id, String kind, String body) =>
    '#import "/_system/tylog.typ" as tylog\n\n#show: tylog.note.with(\n'
    '  id: "$id",\n  title: "$id",\n  kind: "$kind",\n  tags: (),\n)\n\n$body\n';

final _padding = List.generate(120, (i) => 'Line $i of filler.').join('\n\n');

Future<dynamic> _mount(WidgetTester tester) async {
  tester.view.physicalSize = const Size(400, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final root = await tester.runAsync(
    () => Directory.systemTemp.createTemp('part-link-'),
  );
  addTearDown(() => deleteTempDir(root!));
  final storage = LocalVaultStorage(root!);
  await tester.runAsync(() async {
    await storage.writeText(
      'notes/chapter.typ',
      _page('chapter', 'note', '$_padding\n\n= Memory models\n\nBody.'),
    );
    await storage.writeText(
      'notes/paper.typ',
      _page(
        'paper',
        'paper',
        '$_padding\n\n= Marked passages\n\n'
            '#tylog.passage(id: "paper-p4-a3f", page: 4, quote: "the episodic buffer", prefix: "", suffix: "", comment: none)',
      ),
    );
  });
  await tester.pumpWidget(
    const MaterialApp(home: HomeScreen(startup: _emptyStartup)),
  );
  await tester.pumpAndSettle();
  final dynamic home = tester.state(find.byType(HomeScreen));
  home.workspace.vault = Vault.withStorage(storage);
  home.workspace.index = await tester.runAsync(() => scanVaultStorage(storage));
  home.workspace.notifyListeners();
  await tester.pump();
  return home;
}

double _scrolled(WidgetTester tester) => tester
    .stateList<ScrollableState>(find.byType(Scrollable))
    .map((state) => state.position.pixels)
    .fold(0, (a, b) => a > b ? a : b);

Future<void> _open(WidgetTester tester, dynamic home, String source) async {
  final Future<void> opening = home.openReferenceForTesting(source);
  for (var i = 0; i < 20; i++) {
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump(const Duration(milliseconds: 50));
  }
  await opening;
  await tester.pump();
  await tester.pump();
}

void main() {
  testWidgets('a heading link opens the page scrolled to that heading', (
    tester,
  ) async {
    final home = await _mount(tester);
    await _open(
      tester,
      home,
      '#tylog.ref-note("chapter", heading: "Memory models")[2.3]',
    );
    expect(home.workspace.note, 'notes/chapter.typ');
    expect(home.richController.selectedPlainText, 'Memory models');
    expect(_scrolled(tester), greaterThan(500));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a passage link opens the paper page scrolled to the passage', (
    tester,
  ) async {
    final home = await _mount(tester);
    await _open(
      tester,
      home,
      '#tylog.ref-note("paper", label: "paper-p4-a3f")[Paper, p. 4]',
    );
    expect(home.workspace.note, 'notes/paper.typ');
    expect(home.richController.searchReveal, isNotNull);
    expect(_scrolled(tester), greaterThan(500));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a link to a deleted passage opens the page and says so', (
    tester,
  ) async {
    final home = await _mount(tester);
    await _open(
      tester,
      home,
      '#tylog.ref-note("paper", label: "paper-p9-gone")[Paper, p. 9]',
    );
    expect(home.workspace.note, 'notes/paper.typ');
    expect(find.text('Passage not found'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Note link to a paper can point at one of its passages', (
    tester,
  ) async {
    final home = await _mount(tester);
    await _open(tester, home, '#tylog.ref-note("chapter")[chapter]');
    await tester.tap(find.byType(TyLogRichEditor).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Add to note'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Note link'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('paper').last);
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pumpAndSettle();
    expect(find.text('Whole page'), findsOneWidget);
    await tester.tap(find.text('p. 4: “the episodic buffer”'));
    await tester.pumpAndSettle();
    expect(
      home.sourceController.text,
      contains('#tylog.ref-note("paper", label: "paper-p4-a3f")[paper, p. 4]'),
    );
    await tester.pumpWidget(const SizedBox());
  });
}
