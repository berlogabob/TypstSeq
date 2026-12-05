import '../board.dart';

typedef EdgeStyle = ({String head, String tail, String style});
EdgeStyle edgeStyleOf(BoardEdge edge) {
  const ends = {
    'none',
    'arrow',
    'open',
    'crow-one',
    'crow-many',
    'zero-one',
    'zero-many',
    'inherit',
    'compose',
    'aggregate',
  };
  const styles = {'solid', 'dashed', 'dotted'};

  String value(String key, Set<String> valid, String fallback) {
    final value = edge.extra[key];
    return value is String && valid.contains(value) ? value : fallback;
  }

  return (
    head: value('head', ends, 'arrow'),
    tail: value('tail', ends, 'none'),
    style: value('style', styles, 'solid'),
  );
}

BoardEdge edgeWithStyle(BoardEdge edge, {String? head, String? tail, String? style}) => throw UnimplementedError();
