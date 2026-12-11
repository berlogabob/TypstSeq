import 'package:flutter/foundation.dart';
import 'package:tylog_core/tylog_core.dart'
    show ShortCommand, builtInShortCommands;

/// The open vault's short commands (ADR 0005): built-ins plus installed packs.
/// The workspace refreshes it with the kind registry; the slash menu and the
/// Commands page read it.
final shortCommandRegistry = ValueNotifier<List<ShortCommand>>(
  builtInShortCommands,
);

ShortCommand? shortCommandNamed(String name) {
  for (final command in shortCommandRegistry.value) {
    if (command.name == name) return command;
  }
  return null;
}
