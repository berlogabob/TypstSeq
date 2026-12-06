import 'enrich.dart';
import 'models.dart';

/// A tag the user may add to the article linked on a reading-log line.
class EnrichArticleTag {
  const EnrichArticleTag({
    required this.line,
    required this.article,
    required this.tag,
  });

  /// 1-based line of the `- Added:` / `- Read:` entry.
  final int line;
  final NoteRef article;
  final String tag;
}

/// Tags that already exist in the vault and appear in the title of the
/// article a reading-log line links, minus tags the article has and tags the
/// user rejected ([enrichTagEntity]).
List<EnrichArticleTag> enrichArticleTags(
  List<String> lines,
  VaultIndex index, {
  EnrichMemory? memory,
  Map<String, String> synonyms = const {},
}) => throw UnimplementedError('W67.B-21');
