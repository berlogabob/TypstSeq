import 'heal_record.dart';

typedef HealRead = Future<String?> Function(String path);  // null: the file does not exist
typedef HealWrite = Future<bool> Function(String path, String Function(String current) transform);
typedef HealAppend = Future<void> Function(List<HealRecord> rows);

enum HealOutcome { done, outdated, cannotUndo, failed }

/// [status] is 'applied' (tier 1) or 'accepted' (a card the user accepted).
Future<HealOutcome> applyHealRecord(HealRecord r, {required HealRead read, required HealWrite write, required HealAppend append,
  required String status, required String device, required DateTime now}) => throw UnimplementedError();

Future<HealOutcome> undoHealRecord(HealRecord r, {required HealRead read, required HealWrite write, required HealAppend append,
  required String device, required DateTime now}) => throw UnimplementedError();

/// [status] is 'rejected' (Decline) or 'ignored' (Later).
Future<void> declineHealRecord(HealRecord r, HealAppend append, {required String status, required String device, required DateTime now}) =>
    throw UnimplementedError();
