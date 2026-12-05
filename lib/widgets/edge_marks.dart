import 'dart:ui';

List<Offset> headPolygon(String head, Offset tip, Offset from, {double size = 12}) {
  final delta = tip - from;
  if (head == 'none' || delta == Offset.zero) return [];

  final direction = delta / delta.distance;
  var side = Offset(-direction.dy, direction.dx);
  if (side.dy < 0 || (side.dy == 0 && side.dx < 0)) side = -side;
  final base = tip - direction * size;
  final wing = side * (size / 2);
  if (head == 'compose' || head == 'aggregate') {
    return [tip, base - wing, tip - direction * (2 * size), base + wing];
  }
  return [tip, base - wing, base + wing];
}
