import '../tree_layout.dart';

typedef FamilyPerson = ({String id, List<String> parents, String? spouse});
Map<String, int> familyGenerations(List<FamilyPerson> people) {
  final byId = {for (final person in people) person.id: person};
  final ids = byId.keys.toList()..sort();
  final generations = <String, int>{};
  final visiting = <String>{};

  int generation(String id) {
    final existing = generations[id];
    if (existing != null) return existing;
    visiting.add(id);
    var result = 0;
    final parents = byId[id]!.parents.toList()..sort();
    for (final parent in parents) {
      if (!byId.containsKey(parent) || visiting.contains(parent)) continue;
      final candidate = generation(parent) + 1;
      if (candidate > result) result = candidate;
    }
    visiting.remove(id);
    return generations[id] = result;
  }

  for (final id in ids) {
    generation(id);
  }
  for (var round = 0; round < people.length; round++) {
    var changed = false;
    for (final id in ids) {
      final spouse = byId[id]!.spouse;
      if (spouse == null || !byId.containsKey(spouse)) continue;
      final larger = generations[id]! > generations[spouse]!
          ? generations[id]!
          : generations[spouse]!;
      if (generations[id] != larger || generations[spouse] != larger) {
        generations[id] = larger;
        generations[spouse] = larger;
        changed = true;
      }
    }
    if (!changed) break;
  }
  return generations;
}

Map<String, TreePosition> layoutFamily(List<FamilyPerson> people, {double leafGap = 280, double levelGap = 180}) {
  final generations = familyGenerations(people);
  final ids = generations.keys.toList()..sort();
  final rowCounts = <int, int>{};
  final positions = <String, TreePosition>{};
  for (final id in ids) {
    final generation = generations[id]!;
    final index = rowCounts[generation] ?? 0;
    positions[id] = TreePosition(32 + index * leafGap, 32 + generation * levelGap);
    rowCounts[generation] = index + 1;
  }
  return positions;
}

typedef FamilyUnion = ({String id, List<String> partners, List<String> children});
List<FamilyUnion> familyUnions(List<FamilyPerson> people) => throw UnimplementedError();
