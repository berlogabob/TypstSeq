Map<String, int> assignLayers(List<String> ids, List<(String, String)> edges) {
  final nodes = ids.toSet().toList()..sort();
  final outgoing = {for (final id in nodes) id: <String>[]};
  for (final (from, to) in edges) {
    if (from != to && outgoing.containsKey(from) && outgoing.containsKey(to)) {
      outgoing[from]!.add(to);
    }
  }
  for (final targets in outgoing.values) {
    targets.sort();
  }

  final state = <String, int>{};
  final kept = {for (final id in nodes) id: <String>[]};
  final order = <String>[];
  for (final id in nodes) {
    if (state.containsKey(id)) continue;
    final stack = <(String, int)>[(id, 0)];
    state[id] = 1;
    while (stack.isNotEmpty) {
      final (node, index) = stack.last;
      final targets = outgoing[node]!;
      if (index == targets.length) {
        stack.removeLast();
        state[node] = 2;
        order.add(node);
        continue;
      }
      stack[stack.length - 1] = (node, index + 1);
      final target = targets[index];
      if (state[target] == 1) continue;
      kept[node]!.add(target);
      if (!state.containsKey(target)) {
        state[target] = 1;
        stack.add((target, 0));
      }
    }
  }

  final layers = {for (final id in nodes) id: 0};
  for (final node in order.reversed) {
    for (final target in kept[node]!) {
      final layer = layers[node]! + 1;
      if (layer > layers[target]!) layers[target] = layer;
    }
  }
  return layers;
}

List<List<String>> orderLayers(Map<String, int> layers, List<(String, String)> edges) => throw UnimplementedError();
