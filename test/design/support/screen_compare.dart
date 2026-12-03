import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'frame_digest.dart';

class ScreenCompare {
  const ScreenCompare({required this.missing, required this.styleMismatches, required this.colorMismatches, required this.driftUsed});
  final List<String> missing;          // frame texts not found in order on the screen
  final List<String> styleMismatches;  // 'Header: labelSmall' (frame style, text does not have that size)
  final List<String> colorMismatches;  // 'Header: onSurfaceVariant'
  final List<String> driftUsed;        // texts skipped because they are in knownDrift
  bool get ok => missing.isEmpty && styleMismatches.isEmpty && colorMismatches.isEmpty;
  @override String toString() => 'missing=$missing style=$styleMismatches color=$colorMismatches';
}

ScreenCompare compareScreen(WidgetTester tester, FrameDigest digest,
    {Brightness brightness = Brightness.light, Set<String> knownDrift = const {}}) =>
    throw UnimplementedError();
