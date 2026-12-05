import '../ontology.dart';
import '../board.dart';
import '../models.dart';
import '../table/cell_codec.dart';
import 'layers_layout.dart';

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

Board erSchemaBoard(Ontology ontology, List<String> kinds) {
  final ids = kinds.map((kind) => kind.toLowerCase()).toSet().toList()..sort();
  final edges = erSchemaEdges(ontology, ids);
  final rows = {for (final id in ids) id: erRowsFor(ontology, id)};
  final sizes = <String, (double, double)>{};
  for (final id in ids) {
    final fields = rows[id]!;
    final longest = fields.fold<int>(0, (n, row) => row.length > n ? row.length : n);
    final width = 8 * longest + 24;
    final height = 28 + 20 * fields.length;
    sizes[id] = ((width > 160 ? width : 160).toDouble(),
        (height > 48 ? height : 48).toDouble());
  }
  final positions = layoutLayers(
    ids,
    edges.map((edge) => (edge.from, edge.to)).toList(),
    sizes,
  );
  return Board(
    id: 'er-schema',
    title: 'Schema',
    layout: 'free',
    cards: [
      for (final id in ids)
        BoardCard(
          id: id,
          type: 'record',
          text: ontology.classes[id]?['label'] is String
              ? ontology.classes[id]!['label'] as String
              : id,
          x: positions[id]!.x,
          y: positions[id]!.y,
          w: sizes[id]!.$1,
          h: sizes[id]!.$2,
          extra: {'rows': rows[id]!, 'sections': []},
        ),
    ],
    edges: edges,
  );
}

List<BoardEdge> erInstanceEdges(List<NoteRef> rows, Ontology ontology) {
  final sortedRows = [...rows]..sort((a, b) => a.id.compareTo(b.id));
  final ids = rows.map((row) => row.id).toSet();
  final seen = <String>{};
  final edges = <BoardEdge>[];
  for (final row in sortedRows) {
    final keys = row.properties.keys.toList()..sort();
    for (final key in keys) {
      final slot = ontology.slotFor(row.kind, key);
      if (slot?['type'] != 'entity') continue;
      final value = row.properties[key];
      for (final item in value is List ? value : [value]) {
        final texts = item is String && item.contains('[[')
            ? [item]
            : Ontology.slotValues(item, entity: true);
        for (final text in texts) {
          for (final link in entityLinks(text)) {
            final target = link.target;
            final id = '${row.id}.$key.$target';
            if (target == row.id || !ids.contains(target) || !seen.add(id)) {
              continue;
            }
            edges.add(BoardEdge(
              id: id,
              from: row.id,
              to: target,
              label: key,
              extra: {
                'head': slot?['max'] == 1 ? 'crow-one' : 'crow-many',
                'tail': 'none',
              },
            ));
          }
        }
      }
    }
  }
  return edges;
}

Board erInstanceBoard(List<NoteRef> rows, Ontology ontology) => throw UnimplementedError();
