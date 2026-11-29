import 'dart:convert';

/// Path to the tylog Typst projects manifest inside the vault.
const kTypstProjectsPath = '_system/settings/typst-projects.json';

/// A single Typst project: a vault-relative root and its main file.
class TypstProject {
  /// Creates a project with a vault-relative `root` (no trailing slash)
  /// and a `main` file path relative to that root.
  const TypstProject({required this.root, required this.main});

  /// Vault-relative project root, e.g. `projects/thesis`.
  final String root;

  /// Main entry file relative to [root], e.g. `thesis/main.typ`.
  final String main;
}

/// Parses a JSON list of `{root, main}` string maps into [TypstProject]s,
/// returning `[]` on malformed JSON, a non-list, or any wrong-typed entry,
/// and skipping roots that are empty, absolute, or contain a `..` segment.
List<TypstProject> parseTypstProjects(String json) {
  late final dynamic decoded;
  try {
    decoded = jsonDecode(json);
  } on FormatException {
    return const [];
  }
  if (decoded is! List) return const [];
  final result = <TypstProject>[];
  for (final entry in decoded) {
    if (entry is! Map || entry['root'] is! String || entry['main'] is! String) {
      return const [];
    }
    var root = entry['root'] as String;
    if (root.isEmpty ||
        root.startsWith('/') ||
        root.split('/').contains('..')) {
      continue;
    }
    root = root.replaceAll(RegExp(r'/+$'), '');
    result.add(TypstProject(root: root, main: entry['main'] as String));
  }
  return result;
}

/// Returns the first project whose root is a path-segment prefix of [path].
TypstProject? typstProjectFor(String path, List<TypstProject> projects) {
  for (final project in projects) {
    if (path.startsWith('${project.root}/')) return project;
  }
  return null;
}

/// Detects a tylog note show-setter in [source].
bool hasTylogHeader(String source) =>
    RegExp(r'#show:\s*tylog\.note\.with\(').hasMatch(source);

/// Classifies a file as `'chapter'` if it lives under a `chapters` segment,
/// otherwise `'typst-file'`.
String projectFileKind(String path, TypstProject project) {
  final rest = path.substring(project.root.length + 1);
  final segments = rest.split('/');
  return segments.contains('chapters') ? 'chapter' : 'typst-file';
}

/// Returns the first level-1 heading in [source] with any trailing `<label>`
/// removed, falling back to [stem] when there is none or it is empty.
String projectFileTitle(String source, String stem) {
  String? stringValue(RegExp pattern) {
    final value = pattern.firstMatch(source)?.group(1);
    return value?.replaceAll(r'\"', '"').replaceAll(r'\\', r'\');
  }

  final documentTitle = stringValue(
    RegExp(
      r'#set\s+document\s*\([^)]*?title\s*:\s*"((?:\\.|[^"\\])*)"',
      dotAll: true,
    ),
  );
  if (documentTitle != null && documentTitle.trim().isNotEmpty) {
    return documentTitle.trim();
  }
  final showCall = RegExp(r'#show\s*:\s*[\w.-]+\.with\s*\(').firstMatch(source);
  if (showCall != null) {
    // Only this call's arguments: a later `#outline(title: …)` is not the title.
    var tail = source.substring(showCall.end);
    final close = RegExp(r'^\)', multiLine: true).firstMatch(tail);
    if (close != null) tail = tail.substring(0, close.start);
    final title = RegExp(r'\btitle\s*:\s*"((?:\\.|[^"\\])*)"')
        .firstMatch(tail)
        ?.group(1)
        ?.replaceAll(r'\"', '"')
        .replaceAll(r'\\', r'\');
    if (title != null && title.trim().isNotEmpty) return title.trim();
  }
  final match = RegExp(r'^=\s+(.+)$', multiLine: true).firstMatch(source);
  if (match == null) return stem;
  var title = match.group(1)!;
  title = title.replaceAll(RegExp(r'\s*<[^<>]*>\s*$'), '').trim();
  final call = RegExp(r'^#\w+\(([^()]*)\)$').firstMatch(title);
  final content =
      call?.group(1) ??
      RegExp(r'^#\w+\[([^\]]*)\]$').firstMatch(title)?.group(1);
  if (content != null) {
    title = content.replaceAll(r'\"', '"').replaceAll(r'\\', r'\');
    if (title.startsWith('"') && title.endsWith('"')) {
      title = title.substring(1, title.length - 1);
    }
  }
  title = title.replaceAll('*', '').replaceAll('_', '');
  return title.isEmpty ? stem : title;
}
