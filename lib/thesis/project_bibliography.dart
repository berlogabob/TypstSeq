import 'package:tylog_core/tylog_core.dart'
    show VaultStorage, kTypstProjectsPath, parseTypstProjects;

/// Each Typst project's `references.bib` beside its main file, by vault path.
Future<Map<String, String>> loadProjectBibliographies(
  VaultStorage storage,
) async {
  try {
    if (!await storage.exists(kTypstProjectsPath)) return const {};
    final result = <String, String>{};
    for (final project in parseTypstProjects(
      await storage.readText(kTypstProjectsPath),
    )) {
      final main = '${project.root}/${project.main}';
      final path = '${main.substring(0, main.lastIndexOf('/'))}/references.bib';
      if (await storage.exists(path)) {
        result[path] = await storage.readText(path);
      }
    }
    return result;
  } catch (_) {
    // A malformed manifest or unreadable bib only costs the extra entries.
    return const {};
  }
}
