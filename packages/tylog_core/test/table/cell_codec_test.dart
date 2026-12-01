import 'package:test/test.dart';
import 'package:tylog_core/table.dart';

void main() {
  final text = TableColumn('t', ColumnType.text);
  final num_ = TableColumn('n', ColumnType.number);
  final chk = TableColumn('c', ColumnType.checkbox);
  final multi = TableColumn('m', ColumnType.multiSelect, multiple: true);
  final ent = TableColumn('e', ColumnType.entity);
  final ents = TableColumn('es', ColumnType.entity, multiple: true);
  final textMulti = TableColumn('tm', ColumnType.text, multiple: true);

  test('cellText shows scalar values as text', () {
    expect(cellText(null, text), '');
    expect(cellText('hi', text), 'hi');
    expect(cellText(3, num_), '3');
    expect(cellText(2.5, num_), '2.5');
    expect(cellText(true, chk), 'true');
    expect(cellText('yes', chk), 'yes');
  });

  test('cellText joins lists', () {
    expect(cellText(['a', 'b'], multi), 'a, b');
    expect(cellText(['a', 'b'], text), 'a, b');
    expect(cellText([], multi), '');
  });

  test('cellText unwraps entity links', () {
    expect(cellText('[[Ana]]', ent), 'Ana');
    expect(cellText('[[Ana|nick]]', ent), 'Ana');
    expect(cellText(['[[Ana]]', '[[Bo]]'], ents), 'Ana, Bo');
    expect(cellText('Ana', ent), 'Ana');
  });

  test('empty text removes the property', () {
    expect(identical(storedValue('', text), removeProperty), isTrue);
    expect(identical(storedValue('   ', num_), removeProperty), isTrue);
    expect(
      identical(storedValue('', multi, previous: ['a']), removeProperty),
      isTrue,
    );
  });

  test('text values are preserved exactly', () {
    expect(storedValue('hi', text), 'hi');
    expect(storedValue('hi', text, previous: 'old'), 'hi');
    expect(storedValue(' hi ', text), ' hi ');
  });

  test('numbers parse only when their printed form is preserved', () {
    expect(storedValue('12', num_), isA<int>());
    expect(storedValue('12', num_), 12);
    expect(storedValue('12.5', num_), isA<double>());
    expect(storedValue('12.5', num_), 12.5);
    expect(storedValue('12', num_, previous: 7), 12);
    expect(storedValue('12', num_, previous: '7'), '12');
    expect(storedValue('03', num_), '03');
    expect(storedValue('1e3', num_), '1e3');
    expect(storedValue('abc', num_), 'abc');
  });

  test('checkbox parsing preserves strings and does not guess', () {
    expect(storedValue('true', chk), true);
    expect(storedValue('false', chk, previous: true), false);
    expect(storedValue('true', chk, previous: 'yes'), 'true');
    expect(storedValue('yes', chk), 'yes');
  });

  test('lists follow column multiplicity and previous shape', () {
    expect(storedValue('a, b', multi), ['a', 'b']);
    expect(storedValue('a', multi), ['a']);
    expect(storedValue('a, b', textMulti), ['a', 'b']);
    expect(storedValue('x, y', text, previous: ['p']), ['x', 'y']);
    expect(storedValue('x, y', text, previous: 'p'), 'x, y');
  });

  test('preserves previous item types when editing a list', () {
    expect(storedValue('1, 2, 4', text, previous: [1, 2, 3]), [1, 2, 4]);
    expect(storedValue('true, true', text, previous: [true, false]), [
      true,
      true,
    ]);
    expect(storedValue('a, b', text, previous: ['a', 'b']), ['a', 'b']);
    expect(storedValue('1, x', text, previous: [1, 2]), [1, 'x']);
  });

  test('entities are wrapped and preserve scalar or list shape', () {
    expect(storedValue('Ana', ent), '[[Ana]]');
    expect(storedValue('Ana', ent, previous: '[[Old]]'), '[[Ana]]');
    expect(storedValue('Ana, Bo', ents), ['[[Ana]]', '[[Bo]]']);
    expect(storedValue('Ana', ent, previous: ['[[X]]']), ['[[Ana]]']);
    expect(storedValue('[[Ana]]', ent), '[[Ana]]');
  });

  test('stored values round trip to the exact cell text', () {
    for (final (value, column, previous) in <(String, TableColumn, Object?)>[
      ('hi', text, null),
      ('12', num_, null),
      ('12', num_, '7'),
      ('03', num_, null),
      ('true', chk, null),
      ('yes', chk, 'no'),
      ('a, b', multi, null),
      ('x, y', text, ['p']),
      ('Ana, Bo', ents, null),
      ('Ana', ent, '[[Old]]'),
    ]) {
      expect(
        cellText(storedValue(value, column, previous: previous), column),
        value,
      );
    }
  });
}
