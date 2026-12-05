import '../ontology.dart';
import '../board.dart';

List<String> erRowsFor(Ontology ontology, String kind) {
  return ontology.fieldsFor(kind).map((name) {
    final slot = ontology.slotFor(kind, name);
    final type = slot?['type'];
    if (type == 'entity') {
      final range = slot?['range'];
      if (range is! String) return '$name: entity';
      return '$name: $range${slot?['max'] == 1 ? '' : '[]'}';
    }
    return '$name: ${type is String ? type : 'string'}';
  }).toList();
}

List<BoardEdge> erSchemaEdges(Ontology ontology, List<String> kinds) {
  final selected = kinds.map((kind) => kind.toLowerCase()).toSet();
  final sorted = selected.toList()..sort();
  final edges = <BoardEdge>[];
  for (final kind in sorted) {
    final lineage = ontology.lineage(kind);
    if (lineage.length > 1 && selected.contains(lineage[1])) {
      edges.add(
        BoardEdge(
          id: '$kind.is_a',
          from: kind,
          to: lineage[1],
          extra: const {'head': 'inherit', 'tail': 'none'},
        ),
      );
    }
    for (final field in ontology.fieldsFor(kind)) {
      final slot = ontology.slotFor(kind, field);
      final range = slot?['range'];
      if (slot?['type'] != 'entity' ||
          range is! String ||
          !selected.contains(range)) {
        continue;
      }
      edges.add(
        BoardEdge(
          id: '$kind.$field',
          from: kind,
          to: range,
          label: field,
          extra: {
            'head': slot?['max'] == 1 ? 'crow-one' : 'crow-many',
            'tail': 'none',
          },
        ),
      );
    }
  }
  return edges;
}

Board erSchemaBoard(Ontology ontology, List<String> kinds) => throw UnimplementedError();
