import 'package:tylog_core/models.dart';

/// Paper pages whose file references point at [pdfPath].
List<NoteRef> paperPagesForPdf(VaultIndex index, String pdfPath) {
  String normalize(String path) => path.replaceFirst(RegExp(r'^/+'), '');

  final normalizedPath = normalize(pdfPath);
  final matches = index.notes
      .where(
        (note) =>
            note.kind == 'paper' &&
            note.fileRefs.any((ref) => normalize(ref) == normalizedPath),
      )
      .toList(growable: false);
  final primary = matches
      .where((note) {
        final value = note.properties['pdf-primary'];
        return value is String && normalize(value) == normalizedPath;
      })
      .toList(growable: false);
  return primary.isEmpty ? matches : primary;
}
