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

List<BoardEdge> erSchemaEdges(Ontology ontology, List<String> kinds) => throw UnimplementedError();
