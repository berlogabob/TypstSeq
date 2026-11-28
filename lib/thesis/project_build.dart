import 'dart:typed_data';

import 'package:tylog_core/tylog_core.dart' show TypstProject, VaultStorage;

import '../report.dart';

/// The directory holding the project's main file: the compiler root, so
/// `template.typ`, `chapters/…` and `references.bib` resolve as on the CLI.
String projectDir(TypstProject project) {
  final main = '${project.root}/${project.main}';
  return main.substring(0, main.lastIndexOf('/'));
}

/// The vault path of a file the compiler [requested] under [dir], or null
/// when it is empty or would leave the project.
String? projectFilePath(String dir, String requested) {
  final rel = requested.replaceFirst(RegExp(r'^/+'), '');
  final segments = rel.split('/');
  if (rel.isEmpty || segments.any((s) => s.isEmpty || s == '.' || s == '..')) {
    return null;
  }
  return '$dir/$rel';
}

/// Compiles [project]'s main file (draft, or final with `final=true`) and
/// writes `outputs/<name>/<name>-draft.pdf` / `-final.pdf`.
Future<({String path, Uint8List bytes, int pages})> buildTypstProject(
  VaultStorage storage,
  TypstProject project, {
  required bool finalBuild,
}) async {
  final dir = projectDir(project);
  final compiled = await compilePdfLoadingRequested(
    storage,
    await storage.readText('${project.root}/${project.main}'),
    inputs: {'final': '$finalBuild'},
    resolve: (requested) =>
        projectFilePath(dir, requested) ??
        (throw StateError('outside the project')),
  );
  final name = project.root.split('/').last;
  final outDir = 'outputs/$name';
  if (!await storage.exists(outDir)) await storage.createDirectory(outDir);
  final path = '$outDir/$name-${finalBuild ? 'final' : 'draft'}.pdf';
  await storage.writeBytes(path, compiled.bytes);
  return (path: path, bytes: compiled.bytes, pages: compiled.pages);
}
