import '../board.dart';
import 'edge_style.dart';

Map<String, Object?> diagramNode(BoardCard card, {required String Function(String ref) titleOf, String Function(String ref)? bodyOf}) {
  final ref = card.ref;
  final rows = card.extra['rows'];
  final sections = card.extra['sections'];
  final shape = switch (card.type) {
    'record' || 'person' || 'point' || 'text' => card.type,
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

Map<String, Object?> boardDiagramData(Board board, {required String Function(String ref) titleOf, String Function(String ref)? bodyOf}) => throw UnimplementedError();
