import 'package:tylog_core/storage.dart';

import 'atlas.dart';

const atlasViewsPath = '_system/graph/views.json';

/// One saved view. [extra] keeps keys this version does not know (and is
/// written back as it was read).
class AtlasView {
  const AtlasView({
    required this.name,
    required this.state,
    this.focusId,
    this.extra = const {},
  });
  final String name;
  final AtlasState state;

  /// The focused note's id (not its path), or null.
  final String? focusId;
  final Map<String, Object?> extra;
}

/// The saved views, in file order; `[]` when the file is missing, is not JSON,
/// has another `schema`, or holds no usable view.
Future<List<AtlasView>> readAtlasViews(VaultStorage storage) =>
    throw UnimplementedError();

/// Writes [views] as `_system/graph/views.json` (schema 1, two-space indent,
/// final newline), keeping unknown top-level keys of the file already there
/// and each view's [AtlasView.extra]. Two views with the same name (ignoring
/// case): the later replaces the earlier in place.
Future<void> writeAtlasViews(VaultStorage storage, List<AtlasView> views) =>
    throw UnimplementedError();
