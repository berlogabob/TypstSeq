/// A `#line(length: 100%, ...)` divider: stroke thickness in pt and dash style.
typedef DividerSpec = ({double thickness, String dash});

/// null unless [source] is a whole `#line(length: 100%...)` call this app can restyle.
DividerSpec? dividerSpec(String source) {
  final call = RegExp(r'^#line\((.*)\)$', dotAll: true).firstMatch(source);
  if (call == null) return null;

  final arguments = call.group(1)!;
  if (!arguments.contains('length: 100%') ||
      RegExp(r'\b(start|end|angle)\s*:').hasMatch(arguments)) {
    return null;
  }

  var dash = 'solid';
  final dashArgument = RegExp(r'\bdash\s*:').firstMatch(arguments);
  if (dashArgument != null) {
    final value = RegExp(
      r'^\s*"([^"]*)"',
    ).firstMatch(arguments.substring(dashArgument.end));
    if (value == null || !{'solid', 'dashed', 'dotted'}.contains(value[1])) {
      return null;
    }
    dash = value[1]!;
  }

  var thickness = 1.0;
  final strokeArgument = RegExp(r'\bstroke\s*:').firstMatch(arguments);
  if (strokeArgument != null) {
    final rest = arguments.substring(strokeArgument.end);
    var depth = 0;
    var quoted = false;
    var end = rest.length;
    for (var i = 0; i < rest.length; i++) {
      final char = rest[i];
      if (char == '"') quoted = !quoted;
      if (quoted) continue;
      if (char == '(') depth++;
      if (char == ')') depth--;
      if (char == ',' && depth == 0) {
        end = i;
        break;
      }
    }
    final match = RegExp(
      r'(\d+(?:\.\d+)?)pt',
    ).firstMatch(rest.substring(0, end));
    if (match != null) thickness = double.parse(match[1]!);
  }

  return (thickness: thickness, dash: dash);
}

/// The canonical Typst source for [spec] (solid 1pt is plain `#line(length: 100%)`).
String dividerSource(DividerSpec spec) {
  final thickness = spec.thickness == spec.thickness.roundToDouble()
      ? spec.thickness.toInt().toString()
      : spec.thickness.toString();
  if (spec.dash == 'solid') {
    return spec.thickness == 1.0
        ? '#line(length: 100%)'
        : '#line(length: 100%, stroke: ${thickness}pt)';
  }
  return '#line(length: 100%, stroke: (thickness: ${thickness}pt, dash: "${spec.dash}"))';
}
