class MermaidNode {
  const MermaidNode(this.id, this.label, {this.shape = 'rect'});

  final String id;
  final String label;
  final String shape;

  @override
  bool operator ==(Object other) =>
      other is MermaidNode &&
      other.id == id &&
      other.label == label &&
      other.shape == shape;

  @override
  int get hashCode => Object.hash(id, label, shape);
}

MermaidNode? parseFlowNode(String token) {
  final text = token.trim();
  final match = RegExp(r'^[A-Za-z0-9_]+').firstMatch(text);
  if (match == null) return null;

  final id = match.group(0)!;
  final rest = text.substring(id.length);
  if (rest.isEmpty) return MermaidNode(id, id);

  const shapes = [
    ('((', '))', 'circle'),
    ('([', '])', 'stadium'),
    ('[', ']', 'rect'),
    ('(', ')', 'round'),
    ('{', '}', 'diamond'),
    ('>', ']', 'flag'),
  ];
  for (final (open, close, shape) in shapes) {
    if (!rest.startsWith(open) ||
        !rest.endsWith(close) ||
        rest.length < open.length + close.length) {
      continue;
    }
    var label = rest.substring(open.length, rest.length - close.length).trim();
    var quoted = false;
    for (final char in label.split('')) {
      if (char == '"') {
        quoted = !quoted;
      } else if (!quoted && '[](){}'.contains(char)) {
        return null;
      }
    }
    if (label.length >= 2 && label.startsWith('"') && label.endsWith('"')) {
      label = label.substring(1, label.length - 1);
    }
    return MermaidNode(id, label, shape: shape);
  }
  return null;
}

class MermaidEdge {
  const MermaidEdge({
    required this.from,
    required this.to,
    this.label = '',
    this.head = 'arrow',
    this.style = 'solid',
  });

  final String from;
  final String to;
  final String label;
  final String head;
  final String style;

  @override
  bool operator ==(Object other) =>
      other is MermaidEdge &&
      other.from == from &&
      other.to == to &&
      other.label == label &&
      other.head == head &&
      other.style == style;

  @override
  int get hashCode => Object.hash(from, to, label, head, style);
}

class MermaidDiagram {
  const MermaidDiagram({
    this.kind = 'flowchart',
    this.direction = 'TD',
    this.nodes = const [],
    this.edges = const [],
  });

  final String kind;
  final String direction;
  final List<MermaidNode> nodes;
  final List<MermaidEdge> edges;
}

class MermaidParseError extends FormatException {
  const MermaidParseError(this.line, this.text)
    : super('Invalid Mermaid statement on line $line: $text');

  final int line;
  final String text;
}

MermaidDiagram parseFlowchart(String text) => throw UnimplementedError();
