import 'attention.dart';
import 'enrich.dart';
import 'models.dart';
import 'storage.dart';

enum LinkStatus { source, machine, user, outdated }

/// Who made the link from the note at [path] to the note with id [target].
/// [enrichFeedback] is `loadEnrichFeedback`; [ledger] is `loadDecisions(storage,
/// includeEnrichment: false)`. The latest event for this note and target wins
/// (`at` compares as text, a later list entry wins a tie); no event is [LinkStatus.source].
LinkStatus linkStatus(
  String path,
  String target,
  List<Decision> ledger,
  VaultIndex index,
  List<EnrichFeedback> enrichFeedback,
) {
  if (!index.notesByPath.values.any((note) => note.id == target)) {
    return LinkStatus.outdated;
  }

  String? latestAt;
  var status = LinkStatus.source;
  void consider(String at, bool accepted, bool automatic) {
    if (latestAt == null || at.compareTo(latestAt!) >= 0) {
      latestAt = at;
      status = !accepted
          ? LinkStatus.outdated
          : automatic
          ? LinkStatus.machine
          : LinkStatus.user;
    }
  }

  for (final row in ledger) {
    if (row.item == path && row.target == target && row.source != 'enrich') {
      consider(row.at, row.action == 'accepted', false);
    }
  }
  for (final row in enrichFeedback) {
    if (!row.shown && row.note == path && row.entity == target) {
      consider(row.at, row.accepted, row.proposedBy == 'auto');
    }
  }
  return status;
}

/// For each entry of the outgoing links of the note at [path] that names a
/// note in [index] (by id or by title, ignoring case), its [linkStatus], read
/// from the enrichment feedback and the decision ledger in [storage]. A link
/// that names no note is not in the map; a note that is not in [index] gives
/// an empty map. The key is the link text exactly as the note lists it.
Future<Map<String, LinkStatus>> loadLinkStatuses(
  VaultStorage storage,
  VaultIndex index,
  String path,
) => throw UnimplementedError();
