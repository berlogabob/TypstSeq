import 'package:test/test.dart';
import 'package:tylog_core/tylog_core.dart';

void main() {
  final ontology = Ontology([
    {
      'classes': {
        'thing': {},
        'lab': {
          'is_a': 'thing',
          'fields': ['location', 'members'],
        },
        'person': {'is_a': 'thing'},
        'place': {'is_a': 'thing'},
        'room': {'is_a': 'lab'},
      },
      'slots': {
        'location': {'type': 'entity', 'range': 'place', 'max': 1},
        'members': {'type': 'entity', 'range': 'person'},
      },
    },
  ]);

  test('includes relationships whose endpoints are selected', () {
    expect(erSchemaEdges(ontology, ['lab', 'person', 'place']), [
      const BoardEdge(
        id: 'lab.location',
        from: 'lab',
        to: 'place',
        label: 'location',
        extra: {'head': 'crow-one', 'tail': 'none'},
      ),
      const BoardEdge(
        id: 'lab.members',
        from: 'lab',
        to: 'person',
        label: 'members',
        extra: {'head': 'crow-many', 'tail': 'none'},
      ),
    ]);
  });

  test('skips entity slots whose range is not selected', () {
    expect(erSchemaEdges(ontology, ['lab', 'place']), [
      const BoardEdge(
        id: 'lab.location',
        from: 'lab',
        to: 'place',
        label: 'location',
        extra: {'head': 'crow-one', 'tail': 'none'},
      ),
    ]);
  });

  test('includes an inheritance edge when the parent is selected', () {
    expect(erSchemaEdges(ontology, ['room', 'lab']), [
      const BoardEdge(
        id: 'room.is_a',
        from: 'room',
        to: 'lab',
        label: '',
        extra: {'head': 'inherit', 'tail': 'none'},
      ),
    ]);
  });

  test('returns no edges for an empty selection', () {
    expect(erSchemaEdges(ontology, []), isEmpty);
  });

  test('lowercases and deduplicates selected kinds', () {
    expect(erSchemaEdges(ontology, ['Lab', 'lab']), [
      const BoardEdge(
        id: 'lab.location',
        from: 'lab',
        to: 'place',
        label: 'location',
        extra: {'head': 'crow-one', 'tail': 'none'},
      ),
      const BoardEdge(
        id: 'lab.members',
        from: 'lab',
        to: 'person',
        label: 'members',
        extra: {'head': 'crow-many', 'tail': 'none'},
      ),
    ]);
  });

  test('edge ids are unique', () {
    final edges = erSchemaEdges(ontology, ['lab', 'person', 'place']);
    expect(edges.map((edge) => edge.id).toSet().length, edges.length);
  });
}
