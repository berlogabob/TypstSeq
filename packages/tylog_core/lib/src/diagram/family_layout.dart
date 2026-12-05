import '../tree_layout.dart';
import '../board.dart';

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
  final partners = <String, Set<String>>{};
  for (final union in familyUnions(people)) {
    if (union.partners.length != 2) continue;
    final first = union.partners[0];
    final second = union.partners[1];
    if (generations[first] != generations[second]) continue;
    partners.putIfAbsent(first, () => <String>{}).add(second);
    partners.putIfAbsent(second, () => <String>{}).add(first);
  }
  final rowCounts = <int, int>{};
  final positions = <String, TreePosition>{};
  for (final id in ids) {
    if (positions.containsKey(id)) continue;
    final generation = generations[id]!;
    final unit = <String>[id];
    final adjacent = partners[id]?.toList() ?? <String>[];
    adjacent.sort();
    if (adjacent.length == 2 &&
        adjacent.every((partner) =>
            partners[partner]!.length == 1 && !positions.containsKey(partner))) {
      unit.insert(0, adjacent.first);
      unit.add(adjacent.last);
    } else if (adjacent.length == 1) {
      final partner = adjacent.single;
      final others = partners[partner]!.toList()..sort();
      if (others.length == 1 && !positions.containsKey(partner)) {
        unit.add(partner);
      } else if (others.length == 2) {
        final other = others.first == id ? others.last : others.first;
        if (!positions.containsKey(partner) && !positions.containsKey(other)) {
          unit.addAll([partner, other]);
          if (partner.compareTo(other) > 0) {
            unit.sort();
          }
        }
      }
    }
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

Board familyBoard(List<FamilyPerson> people, {required String Function(String id) titleOf, String Function(String id)? bodyOf}) {
  final positions = layoutFamily(people);
  final ids = positions.keys.toList()..sort();
  final cards = <BoardCard>[
    for (final id in ids)
      BoardCard(
        id: id,
        type: 'person',
        ref: id,
        x: positions[id]!.x,
        y: positions[id]!.y,
        w: 200,
        h: 80,
      ),
  ];
  final edges = <BoardEdge>[];
  for (final union in familyUnions(people)) {
    final x = union.partners.fold<double>(
      0,
      (sum, id) => sum + positions[id]!.x,
    ) / union.partners.length;
    cards.add(BoardCard(
      id: union.id,
      type: 'point',
      x: x + 100,
      y: positions[union.partners.first]!.y + 40,
      w: 0,
      h: 0,
    ));
    for (final partner in union.partners) {
      edges.add(BoardEdge(
        id: 'e:$partner>${union.id}',
        from: partner,
        to: union.id,
        extra: const {'head': 'none'},
      ));
    }
    for (final child in union.children) {
      edges.add(BoardEdge(
        id: 'e:${union.id}>$child',
        from: union.id,
        to: child,
        extra: const {'head': 'none'},
      ));
    }
  }
  return Board(id: 'family', title: 'Family tree', layout: 'free', cards: cards, edges: edges);
}
