import 'dart:convert';
import 'dart:io';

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
