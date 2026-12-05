import '../board.dart';
import 'edge_style.dart';

Map<String, Object?> diagramNode(BoardCard card, {required String Function(String ref) titleOf, String Function(String ref)? bodyOf}) {
  final ref = card.ref;
  final rows = card.extra['rows'];
  final sections = card.extra['sections'];
  final shape = switch (card.type) {
    // A text card is boxed on the canvas, so it prints boxed (W64.40b); `text` stays a package shape.
    'record' || 'person' || 'point' => card.type,
    _ => 'card',
  };
  return {
    'id': card.id,
    'x': card.x,
    'y': card.y,
    'w': shape == 'point' ? 0 : card.w,
    'h': shape == 'point' ? 0 : card.h,
    'shape': shape,
    'title': ref != null &&
            const {'note', 'entity', 'task', 'asset', 'person'}.contains(card.type)
        ? titleOf(ref)
        : card.text ?? '',
    'body': ref != null && bodyOf != null ? bodyOf(ref) : '',
    'rows': rows is List ? rows.whereType<String>().toList() : <String>[],
    'sections': sections is List ? sections.whereType<int>().toList() : <int>[],
    'color': card.color,
    'frame': card.frame,
  };
}

Map<String, Object?> diagramEdge(BoardEdge edge) {
  final style = edgeStyleOf(edge);
  return {
    'from': edge.from,
    'to': edge.to,
    'label': edge.label,
    'head': style.head,
    'tail': style.tail,
    'style': style.style,
  };
}

Map<String, Object?> boardDiagramData(Board board, {required String Function(String ref) titleOf, String Function(String ref)? bodyOf}) {
  final cardIds = {for (final card in board.cards) card.id};
  return {
    'title': board.title,
    'nodes': [
      for (final card in board.cards)
        diagramNode(card, titleOf: titleOf, bodyOf: bodyOf),
    ],
    'edges': [
      for (final edge in board.edges)
        if (cardIds.contains(edge.from) && cardIds.contains(edge.to))
          diagramEdge(edge),
    ],
    'frames': [
      for (final frame in board.frames)
        {
          'id': frame.id,
          'title': frame.title,
          'x': frame.x,
          'y': frame.y,
          'w': frame.w,
          'h': frame.h,
        },
    ],
  };
}
