import 'enrich.dart';
import 'models.dart';
import 'search_index.dart';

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
}) {
  final existing = <String>{
    for (final note in index.notesByPath.values) ...[
      enrichKey(note.title),
      for (final alias in note.aliases) enrichKey(alias),
    ],
  };
  final parents = <int>[];
  final keys = <String, int>{};
  final occurrences = <(int, String, EnrichMention)>[];

  int root(int id) {
    while (parents[id] != id) {
      parents[id] = parents[parents[id]];
      id = parents[id];
    }
    return id;
  }

  for (final entry in mentionsByNote.entries) {
    for (final mention in entry.value.mentions) {
      final variants = {
        for (final variant in transliterationVariants(mention.surface))
          enrichKey(variant),
      };
      if (variants.any(existing.contains)) continue;
      final id = parents.length;
      parents.add(id);
      for (final key in variants) {
        final previous = keys[key];
        if (previous != null) {
          final a = root(id);
          final b = root(previous);
          if (a != b) parents[a] = b;
        }
        keys[key] = id;
      }
      occurrences.add((id, entry.key, mention));
    }
  }

  final groups = <int, List<(String, EnrichMention)>>{};
  for (final (id, path, mention) in occurrences) {
    (groups[root(id)] ??= []).add((path, mention));
  }
  final result = <ProposedEntity>[];
  final dailyDate = RegExp(r'\d{4}-\d{2}-\d{2}');
  for (final group in groups.values) {
    final votes = <String, int>{};
    final names = <String, int>{};
    final notes = <String>{};
    final sources = <String>{};
    final days = <String>{};
    for (final (path, mention) in group) {
      votes.update(mention.type, (n) => n + 1, ifAbsent: () => 1);
      names.update(mention.surface, (n) => n + 1, ifAbsent: () => 1);
      notes.add(path);
      sources.add(path.split('/').first);
      final date =
          (path.startsWith('daily/')
              ? dailyDate.firstMatch(path)?.group(0)
              : null) ??
          index.notesByPath[path]?.date;
      if (date != null) days.add(date);
    }
    if (notes.length < 2 && sources.length < 2) continue;
    final type = votes.keys.reduce(
      (a, b) =>
          votes[a]! > votes[b]! || (votes[a] == votes[b] && a.compareTo(b) < 0)
          ? a
          : b,
    );
    final name = names.keys.reduce((a, b) => names[a]! >= names[b]! ? a : b);
    result.add(
      ProposedEntity(
        key: enrichKey(group.first.$2.surface),
        name: name,
        type: type,
        typeVotes: votes,
        notes: notes,
        sources: sources,
        days: days,
        surfaces: names.keys.toList(),
        score: notes.length.toDouble(),
      ),
    );
  }
  return result;
}

List<ProposedEntity> weeklyProposals(
  List<ProposedEntity> all,
  List<EnrichFeedback> ledger,
  DateTime now,
) {
  throw UnimplementedError();
}
