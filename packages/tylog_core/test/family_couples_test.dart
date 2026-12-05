import 'package:test/test.dart';
import 'package:tylog_core/tylog_core.dart';

Map<String, (double, double)> _coordinates(
  Map<String, TreePosition> positions,
) => {
  for (final entry in positions.entries)
    entry.key: (entry.value.x, entry.value.y),
};

void main() {
  test('places partners next to each other within their generation', () {
    final people = [
      (id: 'a', parents: <String>[], spouse: 'c'),
      (id: 'b', parents: <String>[], spouse: null),
      (id: 'c', parents: <String>[], spouse: null),
      (id: 'd', parents: <String>[], spouse: null),
    ];

    expect(_coordinates(layoutFamily(people)), {
      'a': (32.0, 32.0),
      'c': (312.0, 32.0),
      'b': (592.0, 32.0),
      'd': (872.0, 32.0),
    });
  });

  test('lifts partners to the same generation before placing them adjacent', () {
    final people = [
      (id: 'a', parents: <String>[], spouse: 'b'),
      (id: 'b', parents: ['x'], spouse: null),
      (id: 'x', parents: <String>[], spouse: null),
    ];

    expect(_coordinates(layoutFamily(people)), {
      'x': (32.0, 32.0),
      'a': (32.0, 212.0),
      'b': (312.0, 212.0),
    });
  });

  test('people without a union keep id order', () {
    final people = [
      (id: 'c', parents: <String>[], spouse: null),
      (id: 'a', parents: <String>[], spouse: null),
      (id: 'b', parents: <String>[], spouse: null),
    ];

    expect(_coordinates(layoutFamily(people)), {
      'a': (32.0, 32.0),
      'b': (312.0, 32.0),
      'c': (592.0, 32.0),
    });
  });

  test('shuffling the same people gives equal positions', () {
    final people = [
      (id: 'a', parents: <String>[], spouse: 'c'),
      (id: 'b', parents: <String>[], spouse: null),
      (id: 'c', parents: <String>[], spouse: null),
      (id: 'd', parents: <String>[], spouse: null),
    ];

    expect(
      _coordinates(layoutFamily([people[3], people[2], people[1], people[0]])),
      _coordinates(layoutFamily(people)),
    );
  });
}
