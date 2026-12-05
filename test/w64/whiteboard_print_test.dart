// frame: w64_whiteboard
// frame: w64_whiteboard_desktop
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tylog/widgets/whiteboard.dart';
import 'package:tylog_core/tylog_core.dart';

import '../support/temp_dir.dart';

void main() {
  late Directory dir;
  late LocalVaultStorage storage;
  setUp(() async {
    dir = await Directory.systemTemp.createTemp('wb-print');
    storage = LocalVaultStorage(dir);
  });
  tearDown(() => deleteTempDir(dir));

  const board = Board(
    id: 'p',
    title: 'Print me',
    layout: 'free',
    cards: [
      BoardCard(id: 'a', type: 'text', text: 'A', x: 0, y: 0, w: 100, h: 70),
      BoardCard(id: 'b', type: 'text', text: 'B', x: 200, y: 0, w: 100, h: 70),
    ],
  );

  Future<(String, Uint8List)?> printOn(WidgetTester tester, Size size) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    (String, Uint8List)? shared;
    await tester.pumpWidget(
      MaterialApp(
        home: Whiteboard(
          board: board,
          storage: storage,
          index: null,
          printFiles: () async => const {},
          printCompile: ({required source, required files, paper = 'a4'}) async {
            return Uint8List.fromList(utf8.encode('%PDF-1.7 ${source.length}'));
          },
          onSharePdf: (name, pdf) async => shared = (name, pdf),
        ),
      ),
    );
    await tester.tap(find.byKey(const ValueKey('board-print')));
    await tester.pump();
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump();
    return shared;
  }

  testWidgets('Print hands a %PDF to the share hook (desktop)', (tester) async {
    final shared = await printOn(tester, const Size(900, 700));
    expect(shared, isNotNull);
    expect(shared!.$1, 'Print me');
    expect(utf8.decode(shared.$2.sublist(0, 4)), '%PDF');
  });

  testWidgets('Print stays on the phone toolbar; Paste and Delete overflow', (tester) async {
    final shared = await printOn(tester, const Size(360, 800));
    expect(utf8.decode(shared!.$2.sublist(0, 4)), '%PDF');
    expect(find.byTooltip('Paste'), findsNothing);
    await tester.tap(find.byTooltip('More'));
    await tester.pumpAndSettle();
    expect(find.text('Paste'), findsOneWidget);
    expect(find.text('Delete selected card'), findsOneWidget);
  });
}
