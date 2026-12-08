import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tylog/atlas.dart';
import 'package:tylog/widgets/atlas_bar.dart';
import 'package:tylog_core/tylog_core.dart';

void main() {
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
