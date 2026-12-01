import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform;

import 'package:material_ui/material_ui.dart';
import 'package:tylog/vault_storage.dart';
import 'package:tylog_core/table.dart';
import 'package:tylog_core/tylog_core.dart' show NoteRef, Ontology;

import '../controlled_editor.dart' show typstTableDisplayCells;
import '../rich_editor.dart';
import 'csv_table_source.dart';
import 'entity_table_source.dart';
import 'note_table_source.dart';
import 'table_screen.dart';

final _rowCounts = <(Object, String, int), int?>{};

String csvChipLabel(String fileName, int? rows) {
  return rows == null
      ? fileName
      : '$fileName · $rows ${rows == 1 ? 'row' : 'rows'}';
}

Future<int?> csvRowCount(VaultStorage storage, String path) async {
  try {
    final size = (await storage.stat(path))?.size;
    if (size != null) {
      final key = (storage.syncIdentity, path, size);
      if (_rowCounts.containsKey(key)) return _rowCounts[key];
      final count = CsvDocument.parse(
        utf8.decode(await storage.readBytes(path)),
      ).rows.length;
      return _rowCounts[key] = count;
    }
    final bytes = await storage.readBytes(path);
    final key = (storage.syncIdentity, path, bytes.length);
    if (_rowCounts.containsKey(key)) return _rowCounts[key];
    return _rowCounts[key] = CsvDocument.parse(utf8.decode(bytes)).rows.length;
  } catch (_) {
    return null;
  }
}

bool get _isDesktop =>
    Platform.isMacOS || Platform.isWindows || Platform.isLinux;

Future<bool> openTableForAttachment(
  BuildContext context,
  VaultStorage storage,
  String path, {
  VoidCallback? onClosed,
  bool? desktop,
}) async {
  if (!path.toLowerCase().endsWith('.csv')) return false;
  unawaited(
    Navigator.of(context)
        .push<void>(
          MaterialPageRoute(
            builder: (_) => TableScreen(
              source: CsvTableSource(storage: storage, path: path),
              initialGrid: desktop ?? _isDesktop,
            ),
          ),
        )
        .then((_) => onClosed?.call()),
  );
  return true;
}

Future<bool> openNoteTable(
  BuildContext context,
  TyLogEditingController controller,
  String protectedId,
  String notePath, {
  bool? desktop,
}) async {
  if (typstTableDisplayCells(controller.protectedSource(protectedId)) == null) {
    return false;
  }
  Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (_) => TableScreen(
        source: NoteTableSource(
          controller: controller,
          blockId: protectedId,
          notePath: notePath,
        ),
        initialGrid: desktop ?? _isDesktop,
      ),
    ),
  );
  return true;
}

// Replaced by the database mode; removed in W55.48.
Future<void> openEntityTable(
  BuildContext context, {
  required String kind,
  String? partOfId,
  required List<NoteRef> Function() notes,
  Map<String, dynamic>? registry,
  Ontology? ontology,
  Set<String> packPaths = const {},
  required Future<bool> Function(String, String Function(String)) mutateNote,
  required Future<NoteRef?> Function(String, Map<String, String>) createEntity,
  bool? desktop,
}) async {
  await Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (_) => TableScreen(
        source: EntityTableSource(
          kind: kind,
          partOfId: partOfId,
          notes: notes,
          registry: registry,
          ontology: ontology,
          packPaths: packPaths,
          mutateNote: mutateNote,
          createEntity: createEntity,
        ),
        initialGrid: desktop ?? _isDesktop,
      ),
    ),
  );
}
