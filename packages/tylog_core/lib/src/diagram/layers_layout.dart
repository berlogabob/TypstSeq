import '../tree_layout.dart';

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

List<List<String>> orderLayers(Map<String, int> layers, List<(String, String)> edges) {
  if (layers.isEmpty) return [];
  final maxLayer = layers.values.reduce((a, b) => a > b ? a : b);
  final result = List.generate(maxLayer + 1, (_) => <String>[]);
  for (final entry in layers.entries) {
    result[entry.value].add(entry.key);
  }
  for (final layer in result) {
    layer.sort();
  }

  for (var layer = 1; layer < result.length; layer++) {
    final positions = <String, int>{
      for (var i = 0; i < result[layer - 1].length; i++)
        result[layer - 1][i]: i,
    };
    final sums = <String, int>{};
    final counts = <String, int>{};
    for (final (from, to) in edges) {
      final position = positions[from];
      if (position != null && layers[to] == layer) {
        sums[to] = (sums[to] ?? 0) + position;
        counts[to] = (counts[to] ?? 0) + 1;
      }
    }
    for (var i = 0; i < result[layer].length; i++) {
      final id = result[layer][i];
      sums.putIfAbsent(id, () => i);
      counts.putIfAbsent(id, () => 1);
    }
    result[layer].sort((a, b) {
      final comparison = (sums[a]! * counts[b]!).compareTo(sums[b]! * counts[a]!);
      return comparison != 0 ? comparison : a.compareTo(b);
    });
  }
  return result;
}

Map<String, TreePosition> layoutLayers(List<String> ids, List<(String, String)> edges, Map<String, (double, double)> sizes, {double gapX = 60, double gapY = 80, bool horizontal = false, int maxPerLayer = 12}) {
  // A layer wider than maxPerLayer wraps into rows, so 5000 unlinked rows make a grid, not one line (P30 W64.38f).
  final layers = [
    for (final layer in orderLayers(assignLayers(ids, edges), edges))
      for (var i = 0; i < layer.length; i += maxPerLayer)
        layer.sublist(i, i + maxPerLayer > layer.length ? layer.length : i + maxPerLayer),
  ];
  final widths = <double>[];
  final heights = <double>[];
  for (final layer in layers) {
    var width = 0.0;
    var height = 0.0;
    for (final id in layer) {
      final (w, h) = sizes[id] ?? (160.0, 56.0);
      width += w;
      final depth = horizontal ? w : h;
      if (depth > height) height = depth;
    }
    if (layer.isNotEmpty) width += gapX * (layer.length - 1);
    widths.add(width);
    heights.add(height);
  }
  final widest = widths.fold<double>(0, (a, b) => a > b ? a : b);
  final positions = <String, TreePosition>{};
  var depth = 32.0;
  for (var i = 0; i < layers.length; i++) {
    var cross = 32.0 + (widest - widths[i]) / 2;
    for (final id in layers[i]) {
      positions[id] = horizontal ? TreePosition(depth, cross) : TreePosition(cross, depth);
      final (w, h) = sizes[id] ?? (160.0, 56.0);
      cross += (horizontal ? h : w) + gapX;
    }
    depth += heights[i] + gapY;
  }
  return positions;
}
