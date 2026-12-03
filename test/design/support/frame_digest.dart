class FrameText {
  const FrameText(this.text, {this.style, this.color});
  final String text;
  final String? style; // a Material text style name from the spec, or null
  final String? color; // a palette name from the spec, or null
}

class FrameDigest {
  const FrameDigest({required this.texts, required this.icons, required this.repeats});
  final List<FrameText> texts;   // document order: top, body, bottom, overlay
  final List<String> icons;      // icon names, document order
  final Map<String, int> repeats; // value of a node's `name` -> how many nodes carry it
}

FrameDigest frameDigest(Map<String, Object?> spec) => throw UnimplementedError();
