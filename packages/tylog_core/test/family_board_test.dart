import 'package:test/test.dart';
import 'package:tylog_core/tylog_core.dart';

void main() {
  final people = <FamilyPerson>[
    (id: 'a', parents: <String>[], spouse: 'b'),
    (id: 'b', parents: <String>[], spouse: null),
    (id: 'c', parents: <String>['a', 'b'], spouse: null),
  ];

  test('builds sorted person cards, union point and partner/child edges', () {
    final board = familyBoard(
      people,
      titleOf: (id) => throw StateError('titleOf must not be called: $id'),
      bodyOf: (id) => throw StateError('bodyOf must not be called: $id'),
    );

    expect(board.id, 'family');
    expect(board.title, 'Family tree');
    expect(board.layout, 'free');
    expect(board.cards.map((card) => card.id), ['a', 'b', 'c', 'u:a+b']);
    expect(
      board.cards.map((card) => card.toJson()),
      [
        {'id': 'a', 'type': 'person', 'ref': 'a', 'x': 32.0, 'y': 32.0, 'w': 200, 'h': 80, 'color': null, 'frame': null},
        {'id': 'b', 'type': 'person', 'ref': 'b', 'x': 312.0, 'y': 32.0, 'w': 200, 'h': 80, 'color': null, 'frame': null},
        {'id': 'c', 'type': 'person', 'ref': 'c', 'x': 32.0, 'y': 212.0, 'w': 200, 'h': 80, 'color': null, 'frame': null},
        {'id': 'u:a+b', 'type': 'point', 'x': 272.0, 'y': 72.0, 'w': 0, 'h': 0, 'color': null, 'frame': null},
      ],
    );
    expect(
      board.edges.map((edge) => edge.toJson()),
      [
        {'head': 'none', 'id': 'e:a>u:a+b', 'from': 'a', 'to': 'u:a+b', 'label': ''},
        {'head': 'none', 'id': 'e:b>u:a+b', 'from': 'b', 'to': 'u:a+b', 'label': ''},
        {'head': 'none', 'id': 'e:u:a+b>c', 'from': 'u:a+b', 'to': 'c', 'label': ''},
      ],
    );
  });

  test('places a union at the mean partner centre', () {
    final board = familyBoard(people, titleOf: (id) => id);
    final union = board.cards.singleWhere((card) => card.id == 'u:a+b');

    expect(union.x, (32 + 312) / 2 + 100);
    expect(union.y, 32 + 40);
  });

  test('a person without relatives has one card and no edges', () {
    final board = familyBoard(
      [(id: 'solo', parents: <String>[], spouse: null)],
      titleOf: (id) => id,
    );

    expect(board.cards.map((card) => card.id), ['solo']);
    expect(board.edges, isEmpty);
  });

  test('empty people produce an empty family board', () {
    final board = familyBoard([], titleOf: (id) => id);

    expect(board.id, 'family');
    expect(board.title, 'Family tree');
    expect(board.layout, 'free');
    expect(board.cards, isEmpty);
    expect(board.edges, isEmpty);
  });

  test('board survives a JSON round trip', () {
    final board = familyBoard(people, titleOf: (id) => id);

    expect(Board.fromJson(board.toJson()).toJson(), board.toJson());
  });

  test('board generation is deterministic', () {
    final first = familyBoard(people, titleOf: (id) => id);
    final second = familyBoard(people, titleOf: (id) => id);

    expect(second.toJson(), first.toJson());
  });
}
