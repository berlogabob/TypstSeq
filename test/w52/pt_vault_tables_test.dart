import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tylog/controlled_editor.dart' show typstTableDisplayCells;
import 'package:tylog/rich_editor.dart';

// Real-vault check: every table in the installed PT course opens in the table
// view. Run with TYLOG_PT_LESSONS=<vault>/projects/pt-pt-a2b1.
void main() {
  final dir = Platform.environment['TYLOG_PT_LESSONS'];
  test('every PT lesson table opens in the table view', () {
    final failures = <String>[];
    var tables = 0;
    final files =
        Directory(dir!)
            .listSync()
            .whereType<File>()
            .where((f) => f.path.endsWith('.typ'))
            .toList()
          ..sort((a, b) => a.path.compareTo(b.path));
    for (final file in files) {
      final controller = TyLogEditingController(
        source: file.readAsStringSync(),
        onSourceChanged: (_) {},
        onError: (_) {},
        onProtectedTap: (_) {},
      );
      for (final block in controller.document.blocks) {
        final source = block.originalSource.trim();
        if (!block.isProtected || !source.startsWith('#table(')) continue;
        tables++;
        if (typstTableDisplayCells(source) == null) {
          failures.add(
            '${file.uri.pathSegments.last}: ${source.split('\n').first}',
          );
        }
      }
      controller.dispose();
    }
    // ignore: avoid_print
    print('PT tables: $tables, not opening: ${failures.length}');
    expect(tables, greaterThan(0));
    expect(failures, isEmpty);
  }, skip: dir == null ? 'TYLOG_PT_LESSONS not set' : false);
}
