import 'attention.dart';
import 'heal_record.dart';
import 'models.dart';
import 'storage.dart';

class HealRefused implements Exception {
  const HealRefused(this.reason);
  final String reason; // counts only, never paths or text
  @override
  String toString() => reason;
}

/// detector name -> tier (1 auto, 2 review card). Every detector of Wave 59 is listed from the start.
const detectorTier = <String, int>{
  'empty-target': 1, 'journal-date': 1, 'literal-code': 1, 'case-only': 1, 'md-path': 1, 'anchor': 1,
  'redirect': 1, 'raw-ref': 1, 'same-name': 2, 'create-page': 2, 'needs-import': 2, 'drop-link': 2, 'deleted-target': 2,
};

class HealProblem {
  const HealProblem(this.path, this.target, {required this.ambiguous});
  final String path, target;
  final bool ambiguous;
}

class HealContext {
  HealContext({required this.index, required this.read, required this.problems, required this.ledger,
    required this.now, required this.device, this.redirects = const {}});
  final VaultIndex index;
  final Future<String> Function(String path) read;
  final List<HealProblem> problems;
  final HealLedger ledger;
  final DateTime now;
  final String device;
  final Map<String, String> redirects; // old target text -> new note id ('' = deleted)
  List<NoteRef> get notes => throw UnimplementedError();
  Future<String> text(String path) => throw UnimplementedError(); // cached read
}

/// Parses the index problems; throws [HealRefused] on a degraded index.
HealContext healContextFor(VaultIndex index, Future<String> Function(String path) read,
  {HealLedger? ledger, DateTime? now, String device = '', Map<String, String> redirects = const {}}) => throw UnimplementedError();

/// 'empty', 'anchor', 'md_path', 'date', 'suffix_id', 'case_only', 'namespace', 'dead_id' or 'plain_name'.
String healGroup(String target, List<NoteRef> notes) => throw UnimplementedError();

Map<String, String> redirectMap(List<Decision> ledger) => throw UnimplementedError();
Future<Map<String, String>> loadRedirects(VaultStorage storage) => throw UnimplementedError();

typedef HealDetector = Future<List<HealRecord>> Function(HealContext context);
const healDetectors = <String, HealDetector>{};

Future<List<HealRecord>> detectHeal(VaultIndex index, Future<String> Function(String path) read, HealLedger ledger,
  {Set<String>? only, DateTime? now, String device = '', Map<String, String> redirects = const {},
    Map<String, HealDetector>? detectors}) => throw UnimplementedError();

Future<List<HealRecord>> detectEmptyTarget(HealContext context) => throw UnimplementedError();
