import 'package:tylog_core/search_index.dart';

/// The subtitle of a search row: the kind, plus why the row matched when
/// the title alone does not show it.
String searchMatchLabel(String kindLabel, PkmsSearchResult result) {
  final suffix = switch (result.matchedIn) {
    null || SearchMatch.title => null,
    SearchMatch.alias =>
      result.matchedAlias == null ? 'alias' : 'alias “${result.matchedAlias}”',
    SearchMatch.id => 'id',
    SearchMatch.tag => 'tag',
    SearchMatch.text =>
      'text, ${result.textHits} ${result.textHits == 1 ? 'hit' : 'hits'}',
  };

  return suffix == null ? kindLabel : '$kindLabel · $suffix';
}
