import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tylog/atlas.dart';
import 'package:tylog/graph.dart';
import 'package:tylog/widgets/atlas_bar.dart';
import 'package:tylog_core/tylog_core.dart';

void main() {
  group('ghost taps', () {
    testWidgets('opens the proposal sheet and dispatches rejection', (
      tester,
    ) async {
      final entity = ProposedEntity(
        key: 'p',
        name: 'Proposal',
        type: 'person',
        typeVotes: const {'person': 1},
        notes: const {'a.typ'},
        sources: const {'daily'},
        days: const {},
        surfaces: const ['Proposal'],
        score: 1,
      );
      var rejected = false;
      // The sheet's reject button sits below the default 800x600 test surface.
      tester.view.physicalSize = const Size(1200, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => GraphView(
                graph: const NoteGraph(
                  nodes: [
                    GraphNode(
                      path: 'proposed:p',
                      title: 'Proposal?',
                      noteKind: 'proposed',
                    ),
                  ],
                  edges: [],
                ),
                currentPath: null,
                onOpenPath: (_) {},
                onProposedTap: (_) => showModalBottomSheet<void>(
                  context: context,
                  builder: (_) => ProposedEntitySheet(
                    entity: entity,
                    mentions: const [],
                    onCreate: (_) {},
                    onReject: () => rejected = true,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      final paint = find.byWidgetPredicate(
        (widget) => widget is CustomPaint && widget.painter is GraphPainter,
      );
      final painter =
          tester.widget<CustomPaint>(paint).painter! as GraphPainter;
      final box = tester.renderObject<RenderBox>(paint);
      await tester.tapAt(box.localToGlobal(painter.positions['proposed:p']!));
      await tester.pumpAndSettle();
      expect(find.byType(ProposedEntitySheet), findsOneWidget);
      await tester.ensureVisible(
        find.byKey(const ValueKey('proposed-sheet-reject')),
      );
      await tester.tap(find.byKey(const ValueKey('proposed-sheet-reject')));
      expect(rejected, isTrue);
    });
  });
  testWidgets('all proposals switch updates the graph filter', (tester) async {
    var atlas = const AtlasState(map: 'allFiles');
    final proposals = [
      for (var i = 0; i < 12; i++)
        ProposedEntity(
          key: 'p$i',
          name: 'Proposal $i',
          type: 'person',
          typeVotes: const {'person': 1},
          notes: const {'a.typ'},
          sources: const {'daily'},
          days: const {},
          surfaces: ['p$i'],
          score: 1,
        ),
    ];
    final index = VaultIndex(
      notesByPath: {
        'a.typ': NoteRef(
          id: 'a',
          path: 'a.typ',
          title: 'A',
          outgoingLinks: const [],
        ),
      },
      backlinksByTarget: const {},
    );
    int ghosts() => buildAtlasMap(
      atlas,
      index,
      proposed: proposals,
    ).nodes.where((node) => node.noteKind == 'proposed').length;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => AtlasBar(
              atlas: atlas,
              onChanged: (next) => setState(() => atlas = next),
              kinds: const {},
              origins: const {},
              proposalCount: proposals.length,
            ),
          ),
        ),
      ),
    );
    expect(ghosts(), 10);
    await tester.tap(find.byTooltip('Filters'));
    await tester.pumpAndSettle();
    expect(find.text('All proposals (12)'), findsOneWidget);
    await tester.tap(find.text('All proposals (12)'));
    await tester.pumpAndSettle();
    expect(atlas.allProposals, isTrue);
    expect(ghosts(), 12);
  });
}
