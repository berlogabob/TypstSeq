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
  final partners = <String, String>{};
  for (final union in familyUnions(people)) {
    if (union.partners.length != 2) continue;
    final first = union.partners[0];
    final second = union.partners[1];
    if (generations[first] != generations[second] ||
        partners.containsKey(first) || partners.containsKey(second)) {
      continue;
    }
    partners[first] = second;
    partners[second] = first;
  }
  final rowCounts = <int, int>{};
  final positions = <String, TreePosition>{};
  for (final id in ids) {
    if (positions.containsKey(id)) continue;
    final generation = generations[id]!;
    final unit = [id, if (partners[id] != null) partners[id]!];
    for (final member in unit) {
      final index = rowCounts[generation] ?? 0;
      positions[member] = TreePosition(32 + index * leafGap, 32 + generation * levelGap);
      rowCounts[generation] = index + 1;
    }
  }
  return positions;
}

typedef FamilyUnion = ({String id, List<String> partners, List<String> children});
List<FamilyUnion> familyUnions(List<FamilyPerson> people) {
  final known = people.map((person) => person.id).toSet();
  final unions = <String, FamilyUnion>{};

  for (final person in people) {
    final partners = person.parents.where(known.contains).toSet().toList()..sort();
    if (partners.isEmpty) continue;
    final id = 'u:${partners.join('+')}';
    final union = unions.putIfAbsent(
      id,
      () => (id: id, partners: partners, children: <String>[]),
    );
    union.children.add(person.id);
  }

  for (final person in people) {
    final spouse = person.spouse;
    if (spouse == null || spouse == person.id || !known.contains(spouse)) continue;
    final partners = [person.id, spouse]..sort();
    final id = 'u:${partners.join('+')}';
    unions.putIfAbsent(
      id,
      () => (id: id, partners: partners, children: <String>[]),
    );
  }

  final result = unions.values.toList()..sort((a, b) => a.id.compareTo(b.id));
  for (final union in result) {
    union.children.sort();
  }
  return result;
}
