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

MermaidNode? parseFlowNode(String token) => throw UnimplementedError();
