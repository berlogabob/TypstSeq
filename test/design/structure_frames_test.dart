import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tylog/atlas.dart';
import 'package:tylog/atlas_views.dart';
import 'package:tylog/graph.dart' show GraphLegend, GraphView;
import 'package:tylog/widgets/atlas_bar.dart';
import 'package:tylog/widgets/constants.dart';
import 'package:tylog_core/graph.dart' show buildStructureGraph;
import 'package:tylog_core/storage.dart';
import 'package:tylog_core/tylog_core.dart'
    show NoteRef, VaultIndex;

import 'support/frame_digest.dart';
import 'support/screen_compare.dart';

NoteRef _note(String path, String title, {List<String> partOf = const []}) =>
    NoteRef(
      id: path,
      path: path,
      title: title,
    outgoingLinks: const [],
      properties: {'part_of': partOf},
    );

VaultIndex _structureIndex() {
  final notes = [
    _note('lab.typ', 'Lab'),
    _note('bench.typ', 'Bench', partOf: ['lab.typ']),
    _note('shelf.typ', 'Shelf', partOf: ['lab.typ']),
    _note('scope.typ', 'Scope', partOf: ['bench.typ']),
    _note('kit.typ', 'Kit', partOf: ['shelf.typ']),
  ];
  return VaultIndex(
    notesByPath: {for (final note in notes) note.path: note},
    backlinksByTarget: const {},
  );
}

class _MemoryStorage extends VaultStorage {
  final files = <String, Uint8List>{};

  @override
  Future<bool> exists(String path) async => files.containsKey(path);

  @override
  Future<void> createDirectory(String path) async {}

  @override
  Future<List<VaultStorageEntry>> list({
    String path = '',
    bool recursive = false,
  }) async => const [];

  @override
  Future<VaultStorageEntry?> stat(String path) async => null;

  @override
  Future<Uint8List> readBytes(String path) async => files[path]!;

  @override
  Future<void> writeBytes(String path, List<int> bytes) async =>
      files[path] = Uint8List.fromList(bytes);

  @override
  Future<void> delete(String path) async => files.remove(path);

  @override
  Future<String> hash(String path) async => 'fake';
}

void main() {
  test('Structure is listed after Timeline', () {
    expect(atlasMaps['structure'], 'Structure');
    expect(
      atlasMaps.keys.toList().indexOf('structure'),
      atlasMaps.keys.toList().indexOf('timeline') + 1,
    );
  });

  testWidgets('AtlasBar labels and lists Structure', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AtlasBar(
            atlas: const AtlasState(map: 'structure'),
            onChanged: (_) {},
            kinds: const {},
            origins: const {},
          ),
        ),
      ),
    );

    expect(find.text('Structure'), findsOneWidget);
    await tester.tap(find.byTooltip('Graph view'));
    await tester.pumpAndSettle();
    expect(find.text('Structure'), findsNWidgets(2));
  });

  test('saved Structure view survives readAtlasViews', () async {
    final storage = _MemoryStorage();
    await storage.writeText(
      atlasViewsPath,
      jsonEncode({
        'schema': 1,
        'views': [
          {'name': 'Structure view', 'map': 'structure'},
        ],
      }),
    );

    final views = await readAtlasViews(storage);
    expect(views.single.state.map, 'structure');
  });

  for (final brightness in Brightness.values) {
    testWidgets('Structure screen and frame · ${brightness.name}', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final semantics = tester.ensureSemantics();
      addTearDown(semantics.dispose);
      final graph = buildStructureGraph(_structureIndex());
      const titles = ['Lab', 'Bench', 'Shelf', 'Scope', 'Kit'];

      await tester.pumpWidget(
        MaterialApp(
          theme: tyLogTheme(brightness),
          home: Scaffold(
            appBar: AppBar(title: const Text('Graph')),
            body: Column(
              children: [
                AtlasBar(
                  atlas: const AtlasState(map: 'structure'),
                  onChanged: (_) {},
                  kinds: const {},
                  origins: const {},
                ),
                Expanded(
                  child: GraphView(
                    graph: graph,
                    currentPath: null,
                    onOpenPath: (_) {},
                    atlas: const AtlasState(map: 'structure'),
                  ),
                ),
              ],
            ),
            bottomNavigationBar: NavigationBar(
              selectedIndex: 2,
              destinations: const [
                NavigationDestination(icon: Icon(Icons.today), label: 'Today'),
                NavigationDestination(
                  icon: Icon(Icons.search),
                  label: 'Search',
                ),
                NavigationDestination(
                  icon: Icon(Icons.more_horiz),
                  label: 'More',
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(GraphLegend), findsOneWidget);
      expect(find.text('Part of'), findsOneWidget);
      final viewport = tester.getRect(find.byType(InteractiveViewer));
      for (final title in titles) {
        final label = find.bySemanticsLabel(title);
        expect(label, findsOneWidget);
        expect(
          viewport.contains(tester.getCenter(label)),
          isTrue,
          reason: '$title centre is outside the graph viewport',
        );
      }

      final mode = brightness.name;
      final spec =
          (jsonDecode(
                    File(
                      'design/figcraft/specs/graph_structure_$mode.json',
                    ).readAsStringSync(),
                  )
                  as Map)
              .cast<String, Object?>();
      final screens =
          jsonDecode(File('design/screens.json').readAsStringSync()) as Map;
      final frames = screens['frames'] as Map;
      final drift =
          ((frames['graph_structure'] as Map)['knownDrift'] as List? ??
                  const [])
              .cast<String>()
              .toSet();
      final result = compareScreen(
        tester,
        frameDigest(spec),
        brightness: brightness,
        knownDrift: drift,
      );
      expect(result.ok, isTrue, reason: result.toString());
    });
  }
}
