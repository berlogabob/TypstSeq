import 'storage.dart';

const healDir = '_system/heal';
const healStatuses = ['proposed', 'applied', 'accepted', 'rejected', 'ignored', 'reverted', 'outdated'];

class HealEdit {
  const HealEdit({required this.path, required this.start, required this.before, required this.after});
  final String path;
  final int start; // UTF-16 offset of [before] in the file; create-page: 0 with before ''
  final String before;
  final String after;
  Map<String, Object?> toJson() => throw UnimplementedError();
  static HealEdit? fromJson(Object? json) => throw UnimplementedError();
}

class HealRecord {
  const HealRecord({
    required this.id, required this.detector, required this.tier, required this.status,
    required this.at, required this.device, required this.subject, required this.edits,
    this.shaBefore = const {}, this.shaAfter = const {}, this.evidence = const {},
  });
  /// status 'proposed'; id = healRecordId(detector, edits.first.path, edits.first.before, edits.first.after),
  /// or healRecordId(detector, subject, evidence['target'] as String? ?? '', '') when [edits] is empty.
  factory HealRecord.proposed({required String detector, required int tier, required String at, required String device,
    required String subject, required List<HealEdit> edits, Map<String, String> shaBefore = const {},
    Map<String, Object?> evidence = const {}}) => throw UnimplementedError();
  final String id, detector, status, at, device, subject;
  final int tier;
  final List<HealEdit> edits;
  final Map<String, String> shaBefore, shaAfter;
  final Map<String, Object?> evidence;
  HealRecord copyWith({String? status, String? at, String? device, Map<String, String>? shaBefore,
    Map<String, String>? shaAfter, Map<String, Object?>? evidence}) => throw UnimplementedError();
  Map<String, Object?> toJson() => throw UnimplementedError();
  static HealRecord? fromJson(Object? json) => throw UnimplementedError();
}

String healRecordId(String detector, String path, String before, String after) => throw UnimplementedError();
String encodeHealLine(HealRecord record) => throw UnimplementedError();
List<HealRecord> parseHealLog(String text) => throw UnimplementedError();

class HealLedger {
  HealLedger(Iterable<HealRecord> lines, {DateTime? now}) { throw UnimplementedError(); }
  Map<String, HealRecord> get latest => throw UnimplementedError(); // id -> effective line
  String? statusOf(String id) => throw UnimplementedError();
  bool blocks(String id) => throw UnimplementedError();
}
Future<HealLedger> loadHealLedger(VaultStorage storage, {DateTime? now}) => throw UnimplementedError();
Future<void> appendHealRecords(VaultStorage storage, String device, List<HealRecord> rows) => throw UnimplementedError();
