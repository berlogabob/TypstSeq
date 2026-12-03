import 'dart:convert';
import 'dart:io';

import 'heal_record.dart';
import 'storage.dart';

const healerPath = '_system/heal/healer.json';

/// This machine's name for the healer check: `Platform.localHostname`.
String healHost() => Platform.localHostname;

/// Writes `{"host": host, "claimed_at": now ISO}` to [healerPath] (creating `_system/heal/`).
Future<void> claimHealer(VaultStorage storage, {required String host, required DateTime now}) async {
  await storage.createDirectory('_system/heal');
  await storage.writeText(healerPath, jsonEncode({'host': host, 'claimed_at': now.toIso8601String()}));
}

/// The claimed host, or null when the file is missing or malformed.
Future<String?> readHealer(VaultStorage storage) async {
  if (!await storage.exists(healerPath)) return null;
  try {
    final claim = jsonDecode(await storage.readText(healerPath));
    return claim is Map && claim['host'] is String ? claim['host'] as String : null;
  } on FormatException {
    return null;
  }
}

/// True when a process named TyLog runs (`pgrep -x TyLog`); `TYLOG_HEAL_SKIP_APP_CHECK=1` in [environment] makes it false.
bool tylogAppRunning({Map<String, String>? environment}) {
  if ((environment ?? Platform.environment)['TYLOG_HEAL_SKIP_APP_CHECK'] == '1') return false;
  try {
    return (Process.runSync('pgrep', ['-x', 'TyLog']).stdout as String).isNotEmpty;
  } on ProcessException {
    return false;
  }
}

/// Why `--apply` must not run, or null: `no healer host claimed`, `this host is not the healer host`, `TyLog is running`
/// (checked in that order).
Future<String?> healApplyBlocker(VaultStorage storage, {required String host, required bool Function() appRunning}) async {
  final claimed = await readHealer(storage);
  if (claimed == null) return 'no healer host claimed';
  if (claimed != host) return 'this host is not the healer host';
  if (appRunning()) return 'TyLog is running';
  return null;
}

class HealRunResult {
  const HealRunResult({required this.applied, required this.revertedFiles, required this.revertedRun,
    required this.brokenBefore, required this.brokenAfter});
  final Map<String, int> applied;   // detector -> records kept
  final int revertedFiles;          // files put back because they compiled before and not after
  final bool revertedRun;           // the broken-link count rose, everything was put back
  final int brokenBefore, brokenAfter;
}

/// Applies the tier-1 [records] (others are skipped). Per file, highest edit first: compile check before,
/// copy the original bytes to `[backupDir]/<path>`, apply every record (ledger line first), compile check
/// after; then [reindex] (returns the broken-link count); a rise over [brokenBefore] undoes everything.
Future<HealRunResult> runHealApply({
  required VaultStorage storage,
  required List<HealRecord> records,
  required String device,
  required Directory backupDir,
  required Future<bool> Function(String path) compiles,
  required Future<int> Function() reindex,
  required int brokenBefore,
  DateTime? now,
}) => throw UnimplementedError();

/// `typst compile --root <root> <root>/<path> <temp pdf>` exits 0. The vault needs `_system/tylog.typ`.
Future<bool> typstCompiles(Directory root, String path, {String executable = 'typst'}) => throw UnimplementedError();
