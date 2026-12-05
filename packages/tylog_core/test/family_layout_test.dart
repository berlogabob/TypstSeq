import 'package:test/test.dart';
import 'package:tylog_core/tylog_core.dart';

Map<String, (double, double)> _coordinates(
  Map<String, TreePosition> positions,
) => {
  for (final entry in positions.entries)
    entry.key: (entry.value.x, entry.value.y),
};

void main() {
  test('places people in sorted rows by generation', () {
    final people = [
      (id: 'a', parents: <String>[], spouse: null),
      (id: 'b', parents: ['a'], spouse: null),
      (id: 'c', parents: ['a'], spouse: null),
    ];

    expect(_coordinates(layoutFamily(people)), {
      'a': (32.0, 32.0),
      'b': (32.0, 212.0),
      'c': (312.0, 212.0),
    });
  });

  test('places roots across the first row', () {
    final people = [
      (id: 'r1', parents: <String>[], spouse: null),
      (id: 'r2', parents: <String>[], spouse: null),
    ];

    expect(_coordinates(layoutFamily(people)), {
      'r1': (32.0, 32.0),
      'r2': (312.0, 32.0),
    });
  });

  test('returns an empty map for no people', () {
    expect(layoutFamily([]), isEmpty);
  });

  test('ignores unknown parents', () {
    final people = [
      (id: 'a', parents: ['missing'], spouse: null),
    ];

    expect(_coordinates(layoutFamily(people)), {'a': (32.0, 32.0)});
  });

  test('does not place two people at the same position', () {
    final people = [
      (id: 'a', parents: <String>[], spouse: null),
      (id: 'b', parents: ['a'], spouse: null),
      (id: 'c', parents: ['a'], spouse: null),
    ];

    final coordinates = _coordinates(layoutFamily(people)).values.toSet();
    expect(coordinates, hasLength(people.length));
  });

  test('same people in a different order produce equal positions', () {
    final people = [
      (id: 'a', parents: <String>[], spouse: null),
      (id: 'b', parents: ['a'], spouse: null),
      (id: 'c', parents: ['a'], spouse: null),
    ];

    expect(
      _coordinates(layoutFamily([people[2], people[0], people[1]])),
      _coordinates(layoutFamily(people)),
    );
  });
}
