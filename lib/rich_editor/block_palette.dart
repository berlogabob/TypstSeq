import 'package:material_ui/material_ui.dart';

import '../controlled_editor.dart';

enum BlockSection { structure, callouts, references }

class BlockTile {
  const BlockTile({
    required this.id,
    required this.section,
    required this.icon,
    required this.label,
    required this.preview,
    this.action,
    this.inline = false,
  });

  final String id;
  final BlockSection section;
  final IconData icon;
  final String label;
  final String preview;
  final MagicAction? action;
  final bool inline;
}

List<BlockTile> get kBlockTiles => throw UnimplementedError();

final Map<String, String> kBlockSnippets = {};

bool blockTileReady(BlockTile t) =>
    kBlockSnippets.containsKey(t.id) || t.action != null;

class BlockPaletteSheet extends StatelessWidget {
  const BlockPaletteSheet({super.key, this.ready});

  final Set<String>? ready;

  @override
  Widget build(BuildContext context) => throw UnimplementedError();
}
