import 'package:unorm_dart/unorm_dart.dart' as unorm;

import '../safe_file_name.dart';
import 'attention.dart';
import 'heal_record.dart';
import 'heal_apply.dart';
import 'scanner.dart';
import 'models.dart';
import 'storage.dart';
import 'values.dart';

class HealRefused implements Exception {
  const HealRefused(this.reason);
  final String reason; // counts only, never paths or text
  @override
  String toString() => reason;
}

/// detector name -> tier (1 auto, 2 review card). Every detector of Wave 59 is listed from the start.
const detectorTier = <String, int>{
  'empty-target': 1,
  'journal-date': 1,
  'literal-code': 1,
  'case-only': 1,
  'md-path': 1,
  'anchor': 1,
  'redirect': 1,
  'raw-ref': 1,
  'same-name': 2,
  'create-page': 2,
  'needs-import': 2,
  'drop-link': 2,
  'deleted-target': 2,
};

class HealProblem {
  const HealProblem(this.path, this.target, {required this.ambiguous});
  final String path, target;
  final bool ambiguous;
}

class HealContext {
  HealContext({
    required this.index,
    required this.read,
    required this.problems,
    required this.ledger,
    required this.now,
    required this.device,
    this.redirects = const {},
  });
  final VaultIndex index;
  final Future<String> Function(String path) read;
  final List<HealProblem> problems;
  final HealLedger ledger;
  final DateTime now;
  final String device;
  final Map<String, String>
  redirects; // old target text -> new note id ('' = deleted)
  List<NoteRef> get notes => index.notesByPath.values.toList();
  final Map<String, Future<String>> _texts = {};
  Future<String> text(String path) =>
      _texts.putIfAbsent(path, () => read(path));
}

/// Parses the index problems; throws [HealRefused] on a degraded index.
HealContext healContextFor(
  VaultIndex index,
  Future<String> Function(String path) read, {
  HealLedger? ledger,
  DateTime? now,
  String device = '',
  Map<String, String> redirects = const {},
}) {
  if (index.problems.any((p) => p.code == 'index-publish-held')) {
    throw const HealRefused('index publish held');
  }
  final fallbacks = index.problems
      .where((p) => p.code == 'metadata-fallback')
      .length;
  if (fallbacks > 100) {
    throw HealRefused('$fallbacks metadata-fallback problems');
  }
  final problems = <HealProblem>[];
  final seen = <(String, String)>{};
  final pattern = RegExp(r'^(unresolved|ambiguous) link: (.*)$');
  for (final problem in index.problems) {
    if ((problem.code != 'broken-link' && problem.code != 'ambiguous-link') ||
        isHealProtectedPath(problem.subject)) {
      continue;
    }
    final match = pattern.firstMatch(problem.message);
    if (match != null && seen.add((problem.subject, match[2]!))) {
      problems.add(
        HealProblem(
          problem.subject,
          match[2]!,
          ambiguous: match[1] == 'ambiguous',
        ),
      );
    }
  }
  return HealContext(
    index: index,
    read: read,
    problems: problems,
    ledger: ledger ?? HealLedger([]),
    now: now ?? DateTime.now(),
    device: device,
    redirects: redirects,
  );
}

/// 'empty', 'anchor', 'md_path', 'date', 'suffix_id', 'case_only', 'namespace', 'dead_id' or 'plain_name'.
String healGroup(String target, List<NoteRef> notes) {
  if (target.isEmpty) return 'empty';
  if (target.contains('#')) return 'anchor';
  if (target.toLowerCase().endsWith('.md')) return 'md_path';
  if (RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(target) &&
      !notes.any((n) => n.id == target || n.title == target)) {
    return 'date';
  }
  final suffix = RegExp(r'-\d+$').firstMatch(target);
  if (suffix != null &&
      notes.any((n) => n.id == target.substring(0, suffix.start))) {
    return 'suffix_id';
  }
  // shortcut: toLowerCase is not full casefold (ß); upgrade if parity shows it
  final folded = target.toLowerCase();
  final matches = <String>{};
  for (final note in notes) {
    final basename = note.path.split('/').last;
    final dot = basename.lastIndexOf('.');
    final stem = dot > 0 ? basename.substring(0, dot) : basename;
    if ([
      note.id,
      note.title,
      ...note.aliases,
      stem,
    ].any((name) => name.isNotEmpty && name.toLowerCase() == folded)) {
      matches.add(note.id);
    }
  }
  if (matches.length == 1) return 'case_only';
  if (target.contains('/')) return 'namespace';
  if (RegExp(r'^(?:md|obs|lsq)-[0-9a-f]+$').hasMatch(target)) return 'dead_id';
  return 'plain_name';
}

Map<String, String> redirectMap(List<Decision> ledger) {
  final latest = <String, Decision>{};
  for (final row in ledger) {
    if (row.source != 'redirect' || row.action != 'accepted') continue;
    final previous = latest[row.item];
    if (previous == null || row.at.compareTo(previous.at) >= 0) {
      latest[row.item] = row;
    }
  }
  return {
    for (final entry in latest.entries) entry.key: entry.value.target ?? '',
  };
}

Future<Map<String, String>> loadRedirects(VaultStorage storage) async =>
    redirectMap(await loadDecisions(storage, includeEnrichment: false));

typedef HealDetector = Future<List<HealRecord>> Function(HealContext context);
const healDetectors = <String, HealDetector>{
  'empty-target': detectEmptyTarget,
  'journal-date': detectJournalDate,
  'literal-code': detectLiteralCode,
  'case-only': detectCaseOnly,
  'md-path': detectMdPath,
  'anchor': detectAnchor,
  'redirect': detectRedirect,
  'raw-ref': detectRawRef,
  'same-name': detectSameName,
  'create-page': detectCreatePage,
  'needs-import': detectNeedsImport,
  'drop-link': detectDropLink,
  'deleted-target': detectDeletedTarget,
};

Future<List<HealRecord>> detectHeal(
  VaultIndex index,
  Future<String> Function(String path) read,
  HealLedger ledger, {
  Set<String>? only,
  DateTime? now,
  String device = '',
  Map<String, String> redirects = const {},
  Map<String, HealDetector>? detectors,
}) async {
  final context = healContextFor(
    index,
    read,
    ledger: ledger,
    now: now,
    device: device,
    redirects: redirects,
  );
  final result = <HealRecord>[];
  final occupied = <(String, int)>{};
  for (final entry in (detectors ?? healDetectors).entries) {
    if (only != null && !only.contains(entry.key)) continue;
    final records = [...await entry.value(context)];
    records.sort((a, b) => a.subject.compareTo(b.subject));
    final alternatives = <(String, int)>{};
    for (final record in records) {
      if (ledger.blocks(record.id) ||
          record.edits.any((e) => occupied.contains((e.path, e.start)))) {
        continue;
      }
      result.add(record);
      if (entry.key == 'md-path' && record.tier == 2) {
        alternatives.addAll(record.edits.map((e) => (e.path, e.start)));
      } else {
        occupied.addAll(record.edits.map((e) => (e.path, e.start)));
      }
    }
    occupied.addAll(alternatives);
  }
  return result;
}

Future<List<HealRecord>> detectEmptyTarget(HealContext context) async {
  final records = <HealRecord>[];
  for (final problem in context.problems) {
    if (healGroup(problem.target, context.notes) != 'empty' ||
        isHealProtectedPath(problem.path)) {
      continue;
    }
    final source = await context.text(problem.path);
    final groups = <String, List<HealEdit>>{};
    for (final call in refNoteCalls(source)) {
      if (call.target.isNotEmpty ||
          call.args.trim().isNotEmpty ||
          call.labelStart == null) {
        continue;
      }
      final before = source.substring(call.start, call.end);
      final after = source.substring(call.labelStart!, call.labelEnd!);
      groups
          .putIfAbsent(before, () => [])
          .add(
            HealEdit(
              path: problem.path,
              start: call.start,
              before: before,
              after: after,
            ),
          );
    }
    for (final edits in groups.values) {
      records.add(
        HealRecord.proposed(
          detector: 'empty-target',
          tier: detectorTier['empty-target']!,
          at: context.now.toIso8601String(),
          device: context.device,
          subject: problem.path,
          edits: edits,
          shaBefore: {problem.path: healSha(source)},
          evidence: {'problem': 'broken-link', 'target': '', 'by': 'heal/1'},
        ),
      );
    }
  }
  return records;
}

Future<List<HealRecord>> detectJournalDate(HealContext context) async {
  final records = <HealRecord>[];
  for (final problem in context.problems) {
    final date = journalDate(problem.target);
    if (date == null || isHealProtectedPath(problem.path)) continue;
    final source = await context.text(problem.path);
    final groups = <String, List<HealEdit>>{};
    for (final call in refNoteCalls(source)) {
      if (call.target != problem.target ||
          call.args.trim().isNotEmpty ||
          call.labelStart == null) {
        continue;
      }
      final before = source.substring(call.start, call.end);
      final label = source.substring(call.labelStart!, call.labelEnd!);
      groups
          .putIfAbsent(before, () => [])
          .add(
            HealEdit(
              path: problem.path,
              start: call.start,
              before: before,
              after: '#tylog.date-ref("$date")[$label]',
            ),
          );
    }
    for (final edits in groups.values) {
      records.add(
        HealRecord.proposed(
          detector: 'journal-date',
          tier: detectorTier['journal-date']!,
          at: context.now.toIso8601String(),
          device: context.device,
          subject: problem.path,
          edits: edits,
          shaBefore: {problem.path: healSha(source)},
          evidence: {
            'problem': 'broken-link',
            'target': problem.target,
            'by': 'heal/1',
          },
        ),
      );
    }
  }
  return records;
}

/// ISO date a journal-title link means, or null (port of `_date`, plain_names.py:24-31).
String? journalDate(String name) {
  final match = RegExp(
    r'^(?:(\d{4})[-_](\d{1,2})[-_](\d{1,2})(?: (?:Mon|Tues|Wednes|Thurs|Fri|Satur|Sun)day)?|(\d{4})(\d{2})(\d{2}))$',
  ).firstMatch(name);
  if (match == null) return null;
  final year = int.parse(match[1] ?? match[4]!);
  final month = int.parse(match[2] ?? match[5]!);
  final day = int.parse(match[3] ?? match[6]!);
  final date = DateTime(year, month, day);
  if (year == 0 ||
      date.year != year ||
      date.month != month ||
      date.day != day) {
    return null;
  }
  return '${year.toString().padLeft(4, '0')}-${month.toString().padLeft(2, '0')}-${day.toString().padLeft(2, '0')}';
}

Future<List<HealRecord>> detectLiteralCode(HealContext context) async {
  final records = <HealRecord>[];
  for (final problem in context.problems) {
    final group = healGroup(problem.target, context.notes);
    final kind = plainNameKind(problem.target);
    if ((group != 'plain_name' && group != 'namespace') ||
        (kind != 'code' && kind != 'junk') ||
        isHealProtectedPath(problem.path)) {
      continue;
    }
    final source = await context.text(problem.path);
    final groups = <String, List<HealEdit>>{};
    for (final call in refNoteCalls(source)) {
      if (call.target != problem.target ||
          call.args.trim().isNotEmpty ||
          call.labelStart == null) {
        continue;
      }
      final before = source.substring(call.start, call.end);
      final label = source.substring(call.labelStart!, call.labelEnd!);
      groups
          .putIfAbsent(before, () => [])
          .add(
            HealEdit(
              path: problem.path,
              start: call.start,
              before: before,
              after: r'\[\[' + label + r'\]\]',
            ),
          );
    }
    for (final edits in groups.values) {
      records.add(
        HealRecord.proposed(
          detector: 'literal-code',
          tier: detectorTier['literal-code']!,
          at: context.now.toIso8601String(),
          device: context.device,
          subject: problem.path,
          edits: edits,
          shaBefore: {problem.path: healSha(source)},
          evidence: {
            'problem': 'broken-link',
            'target': problem.target,
            'by': 'heal/1',
          },
        ),
      );
    }
  }
  return records;
}

/// 'damaged', 'iade_assets', 'journal_date', 'code', 'junk' or 'other' (port of plain_names.py `kind`, without the `similar` cases).
String plainNameKind(String name) {
  if (name.contains('\n') ||
      name.contains('[[') ||
      name.contains(']]') ||
      name.runes.length > 80) {
    return 'damaged';
  }
  if (name.startsWith('IADE/') ||
      name.startsWith('_assets/') ||
      RegExp(
        r'\.(pdf|png|jpe?g|pptx|docx|zip)$',
        caseSensitive: false,
      ).hasMatch(name)) {
    return 'iade_assets';
  }
  if (journalDate(name) != null) return 'journal_date';
  if (RegExp(r'["$=<>{}`\\%;]|!=|\*/').hasMatch(name)) return 'code';
  if (!RegExp(r'[\p{L}\p{N}]', unicode: true).hasMatch(name) ||
      name.contains('email protected')) {
    return 'junk';
  }
  return 'other';
}

Future<List<HealRecord>> detectCaseOnly(HealContext context) async {
  final records = <HealRecord>[];
  for (final problem in context.problems) {
    final notes = context.notes;
    if (healGroup(problem.target, notes) != 'case_only' ||
        isHealProtectedPath(problem.path)) {
      continue;
    }
    // shortcut: toLowerCase is not full casefold (ß); upgrade if parity shows it
    final folded = problem.target.toLowerCase();
    final note = notes.firstWhere((note) {
      final basename = note.path.split('/').last;
      final dot = basename.lastIndexOf('.');
      final stem = dot > 0 ? basename.substring(0, dot) : basename;
      return [
        note.id,
        note.title,
        ...note.aliases,
        stem,
      ].any((name) => name.isNotEmpty && name.toLowerCase() == folded);
    });
    final source = await context.text(problem.path);
    final groups = <String, List<HealEdit>>{};
    for (final call in refNoteCalls(source)) {
      if (call.target != problem.target ||
          call.args.trim().isNotEmpty ||
          call.labelStart == null) {
        continue;
      }
      final before = source.substring(call.start, call.end);
      final label = source.substring(call.labelStart!, call.labelEnd!);
      groups
          .putIfAbsent(before, () => [])
          .add(
            HealEdit(
              path: problem.path,
              start: call.start,
              before: before,
              after: '#tylog.ref-note(${typstString(note.id)})[$label]',
            ),
          );
    }
    for (final edits in groups.values) {
      records.add(
        HealRecord.proposed(
          detector: 'case-only',
          tier: detectorTier['case-only']!,
          at: context.now.toIso8601String(),
          device: context.device,
          subject: problem.path,
          edits: edits,
          shaBefore: {problem.path: healSha(source)},
          evidence: {
            'problem': 'broken-link',
            'target': problem.target,
            'by': 'heal/1',
          },
        ),
      );
    }
  }
  return records;
}

Future<List<HealRecord>> detectMdPath(HealContext context) async {
  final records = <HealRecord>[];
  for (final problem in context.problems) {
    final notes = context.notes;
    if (healGroup(problem.target, notes) != 'md_path' ||
        isHealProtectedPath(problem.path)) {
      continue;
    }
    final name = problem.target
        .split('/')
        .last
        .replaceFirst(RegExp(r'(?:\.md)+$', caseSensitive: false), '');
    final candidates = <String, NoteRef>{};
    for (final note in notes) {
      final basename = note.path.split('/').last;
      final dot = basename.lastIndexOf('.');
      final stem = dot > 0 ? basename.substring(0, dot) : basename;
      if (note.title == name || note.aliases.contains(name) || stem == name) {
        candidates[note.id] = note;
      }
    }
    if (candidates.isEmpty) continue;
    final source = await context.text(problem.path);
    for (final note in candidates.values) {
      final groups = <String, List<HealEdit>>{};
      for (final call in refNoteCalls(source)) {
        if (call.target != problem.target ||
            call.args.trim().isNotEmpty ||
            call.labelStart == null) {
          continue;
        }
        final before = source.substring(call.start, call.end);
        final label = source.substring(call.labelStart!, call.labelEnd!);
        groups
            .putIfAbsent(before, () => [])
            .add(
              HealEdit(
                path: problem.path,
                start: call.start,
                before: before,
                after: '#tylog.ref-note(${typstString(note.id)})[$label]',
              ),
            );
      }
      for (final edits in groups.values) {
        records.add(
          HealRecord.proposed(
            detector: 'md-path',
            tier: candidates.length == 1 ? detectorTier['md-path']! : 2,
            at: context.now.toIso8601String(),
            device: context.device,
            subject: problem.path,
            edits: edits,
            shaBefore: {problem.path: healSha(source)},
            evidence: {
              'problem': 'broken-link',
              'target': problem.target,
              'by': 'heal/1',
              if (candidates.length > 1) 'candidates': candidates.length,
            },
          ),
        );
      }
    }
  }
  return records;
}

Future<List<HealRecord>> detectAnchor(HealContext context) async {
  final records = <HealRecord>[];
  for (final problem in context.problems) {
    final notes = context.notes;
    if (healGroup(problem.target, notes) != 'anchor' ||
        isHealProtectedPath(problem.path)) {
      continue;
    }
    final hash = problem.target.indexOf('#');
    final page = problem.target.substring(0, hash);
    NoteRef? note;
    if (page.isEmpty) {
      note = context.index.notesByPath[problem.path];
    } else {
      final candidates = <String, NoteRef>{};
      for (final candidate in notes) {
        final basename = candidate.path.split('/').last;
        final dot = basename.lastIndexOf('.');
        final stem = dot > 0 ? basename.substring(0, dot) : basename;
        if (candidate.id == page ||
            candidate.title == page ||
            candidate.aliases.contains(page) ||
            stem == page) {
          candidates[candidate.id] = candidate;
        }
      }
      if (candidates.length == 1) note = candidates.values.single;
    }
    if (note == null) continue;
    final heading = findHeading(
      await context.text(note.path),
      problem.target.substring(hash + 1),
    );
    if (heading == null) continue;
    final source = await context.text(problem.path);
    final groups = <String, List<HealEdit>>{};
    for (final call in refNoteCalls(source)) {
      if (call.target != problem.target ||
          call.args.trim().isNotEmpty ||
          call.labelStart == null) {
        continue;
      }
      final before = source.substring(call.start, call.end);
      final label = source.substring(call.labelStart!, call.labelEnd!);
      groups
          .putIfAbsent(before, () => [])
          .add(
            HealEdit(
              path: problem.path,
              start: call.start,
              before: before,
              after:
                  '#tylog.ref-note(${typstString(note.id)}, heading: ${typstString(heading)})[$label]',
            ),
          );
    }
    for (final edits in groups.values) {
      records.add(
        HealRecord.proposed(
          detector: 'anchor',
          tier: detectorTier['anchor']!,
          at: context.now.toIso8601String(),
          device: context.device,
          subject: problem.path,
          edits: edits,
          shaBefore: {problem.path: healSha(source)},
          evidence: {
            'problem': 'broken-link',
            'target': problem.target,
            'by': 'heal/1',
          },
        ),
      );
    }
  }
  return records;
}

/// The heading of [text] that equals [heading] after dropping backslashes before punctuation, or null (port of `_heading`).
String? findHeading(String text, String heading) {
  // shortcut: unicode-aware \w
  String normalise(String value) => value
      .replaceAll(RegExp(r'\\(?=[^\p{L}\p{N}_\s])', unicode: true), '')
      .trim();
  final wanted = normalise(heading);
  final pattern = RegExp(r'^=+\s+(.*?)\s*$');
  for (final line in text.split('\n')) {
    final match = pattern.firstMatch(line);
    if (match != null) {
      final found = normalise(match[1]!);
      if (found == wanted) return found;
    }
  }
  return null;
}

Future<List<HealRecord>> detectRedirect(HealContext context) async {
  final records = <HealRecord>[];
  for (final problem in context.problems) {
    if (isHealProtectedPath(problem.path)) continue;
    var target = problem.target;
    final seen = <String>{};
    var hops = 0;
    while (context.redirects[target]?.isNotEmpty == true) {
      if (!seen.add(target) || ++hops > 5) break;
      target = context.redirects[target]!;
    }
    if (hops == 0 ||
        hops > 5 ||
        seen.contains(target) ||
        !context.notes.any((note) => note.id == target)) {
      continue;
    }
    final source = await context.text(problem.path);
    final groups = <String, List<HealEdit>>{};
    for (final call in refNoteCalls(source)) {
      if (call.target != problem.target ||
          call.args.trim().isNotEmpty ||
          call.labelStart == null) {
        continue;
      }
      final before = source.substring(call.start, call.end);
      final label = source.substring(call.labelStart!, call.labelEnd!);
      groups
          .putIfAbsent(before, () => [])
          .add(
            HealEdit(
              path: problem.path,
              start: call.start,
              before: before,
              after: '#tylog.ref-note(${typstString(target)})[$label]',
            ),
          );
    }
    for (final edits in groups.values) {
      records.add(
        HealRecord.proposed(
          detector: 'redirect',
          tier: detectorTier['redirect']!,
          at: context.now.toIso8601String(),
          device: context.device,
          subject: problem.path,
          edits: edits,
          shaBefore: {problem.path: healSha(source)},
          evidence: {
            'problem': 'broken-link',
            'target': problem.target,
            'by': 'heal/1',
          },
        ),
      );
    }
  }
  return records;
}

Future<List<HealRecord>> detectRawRef(HealContext context) async {
  final records = <HealRecord>[];
  for (final note in context.notes) {
    final format = note.properties['import_format'];
    if (format is! String || format.isEmpty || isHealProtectedPath(note.path)) {
      continue;
    }
    final source = await context.text(note.path);
    if (!source.contains('#tylog.ref-note(')) continue;
    final groups = <String, (String, List<HealEdit>)>{};
    for (final call in rawRefNoteCalls(source)) {
      if (call.args.trim().isNotEmpty ||
          call.labelStart == null ||
          call.target.contains('|') ||
          call.target.contains('[[') ||
          call.target.contains(']]')) {
        continue;
      }
      final before = source.substring(call.start, call.end);
      final label = unescapeMarkup(
        source.substring(call.labelStart!, call.labelEnd!),
      );
      final after = label == call.target
          ? '[[${call.target}]]'
          : '[[${call.target}|$label]]';
      groups
          .putIfAbsent(before, () => (call.target, []))
          .$2
          .add(
            HealEdit(
              path: note.path,
              start: call.start,
              before: before,
              after: after,
            ),
          );
    }
    for (final (target, edits) in groups.values) {
      records.add(
        HealRecord.proposed(
          detector: 'raw-ref',
          tier: detectorTier['raw-ref']!,
          at: context.now.toIso8601String(),
          device: context.device,
          subject: note.path,
          edits: edits,
          shaBefore: {note.path: healSha(source)},
          evidence: {
            'problem': 'broken-link',
            'target': target,
            'by': 'heal/1',
          },
        ),
      );
    }
  }
  return records;
}

Future<List<HealRecord>> detectSameName(HealContext context) async {
  final records = <HealRecord>[];
  final matches = sameNameMap(context);
  for (final problem in context.problems) {
    final candidate = matches[problem.target];
    if (candidate == null || isHealProtectedPath(problem.path)) continue;
    final source = await context.text(problem.path);
    final groups = <String, List<HealEdit>>{};
    for (final call in refNoteCalls(source)) {
      if (call.target != problem.target ||
          call.args.trim().isNotEmpty ||
          call.labelStart == null) {
        continue;
      }
      final before = source.substring(call.start, call.end);
      final label = source.substring(call.labelStart!, call.labelEnd!);
      groups
          .putIfAbsent(before, () => [])
          .add(
            HealEdit(
              path: problem.path,
              start: call.start,
              before: before,
              after: '#tylog.ref-note(${typstString(candidate)})[$label]',
            ),
          );
    }
    for (final edits in groups.values) {
      records.add(
        HealRecord.proposed(
          detector: 'same-name',
          tier: detectorTier['same-name']!,
          at: context.now.toIso8601String(),
          device: context.device,
          subject: problem.path,
          edits: edits,
          shaBefore: {problem.path: healSha(source)},
          evidence: {
            'problem': 'broken-link',
            'target': problem.target,
            'candidate': candidate,
            'by': 'heal/1',
          },
        ),
      );
    }
  }
  return records;
}

/// Broken target -> id of the one page it plainly means (port of `same_page_map`); ambiguous targets are left out.
Map<String, String> sameNameMap(HealContext context) {
  final notes = context.notes;
  final byTitle = <String, Set<String>>{};
  for (final note in notes) {
    for (final name in [note.title, ...note.aliases]) {
      for (final key in [name, normPageName(name)]) {
        byTitle.putIfAbsent(key, () => {}).add(note.id);
      }
    }
  }
  final result = <String, String>{};
  for (final problem in context.problems) {
    final target = problem.target;
    final group = healGroup(target, notes);
    if ((group != 'plain_name' && group != 'namespace') ||
        plainNameKind(target) != 'other') {
      continue;
    }
    for (final key in [target.replaceAll('/', '___'), normPageName(target)]) {
      final ids = byTitle[key];
      if (ids != null && ids.length == 1) {
        result[target] = ids.single;
        break;
      }
    }
  }
  return result;
}

/// NFKC, runs of non-letters/digits to one space, lower case, trimmed (port of `norm`).
String normPageName(String text) => unorm
    .nfkc(text)
    // shortcut: Python \W also treats combining marks as separators
    .replaceAll(RegExp(r'[^\p{L}\p{N}]+', unicode: true), ' ')
    .toLowerCase()
    .trim();

Future<List<HealRecord>> detectCreatePage(HealContext context) async {
  final notes = context.notes;
  final existing = <String>{};
  final paths = <String>{};
  for (final note in notes) {
    final stem = note.path
        .split('/')
        .last
        .replaceFirst(RegExp(r'\.typ$', caseSensitive: false), '');
    // shortcut: lower-case compare like Python plan_pages; accent/compat folding (foldPageName) would skip 1 page the parity vault expects, see W59.F1
    existing.addAll([note.title, ...note.aliases, stem].map((t) => t.toLowerCase()));
    paths.add(note.path.toLowerCase());
  }
  final same = sameNameMap(context);
  final groups = <String, (String, String, int)>{};
  for (final problem in context.problems) {
    final target = problem.target;
    final group = healGroup(target, notes);
    final folded = foldPageName(target);
    if (isHealProtectedPath(problem.path) ||
        (group != 'plain_name' && group != 'namespace') ||
        plainNameKind(target) != 'other' ||
        same.containsKey(target) ||
        existing.contains(target.toLowerCase())) {
      continue;
    }
    final source = await context.text(problem.path);
    final count = refNoteCalls(source)
        .where(
          (call) =>
              call.target == target &&
              call.args.trim().isEmpty &&
              call.labelStart != null,
        )
        .length;
    // Python plan_pages names every broken page, also ones only written as text, so count may be 0.
    final previous = groups[folded];
    groups[folded] = previous == null
        ? (target, problem.path, count)
        : (previous.$1, previous.$2, previous.$3 + count);
  }
  final records = <HealRecord>[];
  for (final entry in groups.entries) {
    final (title, subject, refs) = entry.value;
    final base = safeNoteFileName(title);
    var path = 'notes/$base.typ';
    var number = 2;
    while (!paths.add(path.toLowerCase())) {
      path = 'notes/$base (${number++}).typ';
    }
    final id = 'heal-${healSha(entry.key).substring(0, 12)}';
    final header = serializeNoteHeader(
      NoteMetadataDraft(id: id, title: title, kind: 'note'),
    );
    records.add(
      HealRecord.proposed(
        detector: 'create-page',
        tier: detectorTier['create-page']!,
        at: context.now.toIso8601String(),
        device: context.device,
        subject: subject,
        edits: [
          HealEdit(
            path: path,
            start: 0,
            before: '',
            after:
                '#import "/_system/tylog.typ" as tylog\n\n$header\n\n= ${escapeMarkup(title)}\n\n',
          ),
        ],
        evidence: {
          'problem': 'broken-link',
          'target': title,
          'title': title,
          'kind': 'note',
          'refs': refs,
          'by': 'heal/1',
        },
      ),
    );
  }
  return records;
}

Future<List<HealRecord>> detectNeedsImport(HealContext context) async {
  final records = <HealRecord>[];
  for (final problem in context.problems) {
    if (problem.ambiguous ||
        isHealProtectedPath(problem.path) ||
        plainNameKind(problem.target) != 'iade_assets') {
      continue;
    }
    final source = await context.text(problem.path);
    final calls = refNoteCalls(source)
        .where(
          (call) =>
              call.target == problem.target &&
              call.args.trim().isEmpty &&
              call.labelStart != null,
        )
        .length;
    records.add(
      HealRecord.proposed(
        detector: 'needs-import',
        tier: detectorTier['needs-import']!,
        at: context.now.toIso8601String(),
        device: context.device,
        subject: problem.path,
        edits: [],
        evidence: {
          'problem': 'broken-link',
          'target': problem.target,
          'calls': calls,
          'by': 'heal/1',
        },
      ),
    );
  }
  return records;
}

List<HealEdit> _dropEdits(String path, String text, String target) {
  final calls = refNoteCalls(text)
      .where(
        (call) =>
            call.target == target &&
            call.args.trim().isEmpty &&
            call.labelStart != null,
      )
      .toList();
  final edits = <HealEdit>[];
  final removed = <(int, int)>[];
  var start = 0;
  for (final part in text.split('\n')) {
    final end =
        start + part.length + (start + part.length < text.length ? 1 : 0);
    final line = text.substring(start, end);
    for (final call in calls) {
      if (call.start < start || call.end > end) continue;
      if (RegExp(r'^\s*[-+]\s*$').hasMatch(text.substring(start, call.start)) &&
          text.substring(call.end, end).trim().isEmpty) {
        edits.add(HealEdit(path: path, start: start, before: line, after: ''));
        removed.add((start, end));
        break;
      }
    }
    start = end;
  }
  for (final call in calls) {
    if (removed.any((range) => call.start >= range.$1 && call.end <= range.$2)) {
      continue;
    }
    edits.add(
      HealEdit(
        path: path,
        start: call.start,
        before: text.substring(call.start, call.end),
        after: text.substring(call.labelStart!, call.labelEnd!),
      ),
    );
  }
  return edits;
}

Future<List<HealRecord>> _detectDrops(
  HealContext context,
  String detector,
) async {
  final records = <HealRecord>[];
  for (final problem in context.problems) {
    if (isHealProtectedPath(problem.path)) continue;
    final group = healGroup(problem.target, context.notes);
    if (detector == 'drop-link'
        ? (group != 'suffix_id' && group != 'dead_id') ||
              context.redirects.containsKey(problem.target)
        : !context.redirects.containsKey(problem.target) ||
              context.redirects[problem.target] != '') {
      continue;
    }
    final source = await context.text(problem.path);
    final groups = <String, List<HealEdit>>{};
    for (final edit in _dropEdits(problem.path, source, problem.target)) {
      groups.putIfAbsent(edit.before, () => []).add(edit);
    }
    for (final edits in groups.values) {
      records.add(
        HealRecord.proposed(
          detector: detector,
          tier: detectorTier[detector]!,
          at: context.now.toIso8601String(),
          device: context.device,
          subject: problem.path,
          edits: edits,
          shaBefore: {problem.path: healSha(source)},
          evidence: {
            'problem': 'broken-link',
            'target': problem.target,
            'by': 'heal/1',
          },
        ),
      );
    }
  }
  return records;
}

Future<List<HealRecord>> detectDropLink(HealContext context) =>
    _detectDrops(context, 'drop-link');
Future<List<HealRecord>> detectDeletedTarget(HealContext context) =>
    _detectDrops(context, 'deleted-target');
