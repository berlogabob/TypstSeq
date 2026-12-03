import 'storage.dart';

const healerPath = '_system/heal/healer.json';

/// This machine's name for the healer check: `Platform.localHostname`.
String healHost() => throw UnimplementedError();

/// Writes `{"host": host, "claimed_at": now ISO}` to [healerPath] (creating `_system/heal/`).
Future<void> claimHealer(VaultStorage storage, {required String host, required DateTime now}) => throw UnimplementedError();

/// The claimed host, or null when the file is missing or malformed.
Future<String?> readHealer(VaultStorage storage) => throw UnimplementedError();

/// True when a process named TyLog runs (`pgrep -x TyLog`); `TYLOG_HEAL_SKIP_APP_CHECK=1` in [environment] makes it false.
bool tylogAppRunning({Map<String, String>? environment}) => throw UnimplementedError();

/// Why `--apply` must not run, or null: `no healer host claimed`, `this host is not the healer host`, `TyLog is running`
/// (checked in that order).
Future<String?> healApplyBlocker(VaultStorage storage, {required String host, required bool Function() appRunning}) => throw UnimplementedError();
