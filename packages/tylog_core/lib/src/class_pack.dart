import 'dart:typed_data';

import 'models.dart';
import 'storage.dart';

class ClassPackSpec {
  const ClassPackSpec({required this.id, required this.name, required this.sourceMarkers,
      this.unit = 'notes', this.lang, this.description});
  final String id, name, unit;
  final String? lang, description;
  /// A note belongs to the pack when its import_source_path (backslashes read as `/`) contains one of these.
  final List<String> sourceMarkers;
}

class ExternalRef { const ExternalRef(this.fromPath, this.target); final String fromPath, target; }

class ClassPackPlan {
  const ClassPackPlan({required this.notePaths, required this.assetPaths, required this.externalLinks, required this.claimedElsewhere});
  final List<String> notePaths;       // vault-relative, index order
  final List<String> assetPaths;      // attachments of those notes that start with `assets/`, sorted, unique
  final List<ExternalRef> externalLinks; // outgoing links to a note that is not in the pack, sorted by fromPath then target
  final List<String> claimedElsewhere;   // matched notes that `claimed` already holds
}

ClassPackPlan planClassPack(VaultIndex index, ClassPackSpec spec, {Set<String> claimed = const {}}) {
  if (spec.sourceMarkers.isEmpty || spec.sourceMarkers.any((marker) => marker.isEmpty)) {
    throw ArgumentError('Source markers must not be empty');
  }

  final notes = <NoteRef>[];
  final claimedElsewhere = <String>[];
  for (final note in index.notes) {
    final source = note.properties['import_source_path'];
    if (source is! String || !spec.sourceMarkers.any(source.replaceAll(r'\', '/').contains)) continue;
    if (claimed.contains(note.path)) {
      claimedElsewhere.add(note.path);
    } else {
      notes.add(note);
    }
  }

  final notePaths = notes.map((note) => note.path).toList();
  final paths = notePaths.toSet();
  final assetPaths = <String>{
    for (final note in notes)
      for (final attachment in note.attachments)
        if (attachment.path.startsWith('assets/')) attachment.path,
  }.toList()..sort();
  final externalLinks = <ExternalRef>[
    for (final note in notes)
      for (final target in note.outgoingLinks)
        if (!paths.contains(target)) ExternalRef(note.path, target),
  ]..sort((a, b) {
      final byPath = a.fromPath.compareTo(b.fromPath);
      return byPath != 0 ? byPath : a.target.compareTo(b.target);
    });
  return ClassPackPlan(
    notePaths: notePaths,
    assetPaths: assetPaths,
    externalLinks: externalLinks,
    claimedElsewhere: claimedElsewhere,
  );
}

class ClassPack {
  const ClassPack({required this.zip, required this.plan, required this.rewrittenLinks});
  final Uint8List zip;                 // the .tylogpack bytes
  final ClassPackPlan plan;
  final List<String> rewrittenLinks;   // `<note path> -> <target>` for each external link turned into text
}

/// Reads the planned notes and assets from [storage] (never writes), rewrites them for the pack and zips with manifest.json.
Future<ClassPack> buildClassPack(VaultStorage storage, VaultIndex index, ClassPackSpec spec,
    {String version = '1.0.0', Set<String> claimed = const {}}) => throw UnimplementedError();
