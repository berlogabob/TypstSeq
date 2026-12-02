import 'attention.dart';
import 'enrich.dart';
import 'models.dart';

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
) => throw UnimplementedError();
