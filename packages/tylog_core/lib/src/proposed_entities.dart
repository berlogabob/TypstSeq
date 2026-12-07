import 'enrich.dart';
import 'models.dart';

class ProposedEntity {
  const ProposedEntity({
    required this.key,
    required this.name,
    required this.type,
    required this.typeVotes,
    required this.notes,
    required this.sources,
    required this.days,
    required this.surfaces,
    required this.score,
  });

  final String key;
  final String name;
  final String type;
  final Map<String, int> typeVotes;
  final Set<String> notes;
  final Set<String> sources;
  final Set<String> days;
  final List<String> surfaces;
  final double score;
}

List<ProposedEntity> proposedEntities(
  Map<String, EnrichMentions> mentionsByNote,
  VaultIndex index,
  List<EnrichFeedback> ledger, {
  DateTime? now,
}) => throw UnimplementedError();
