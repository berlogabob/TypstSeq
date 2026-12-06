import 'dart:convert';

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tylog/ai/ai_settings.dart';
import 'package:tylog_core/tylog_core.dart';

import '../support/temp_dir.dart';

void main() {
  test('a save records the writing device and time (W66.D1)', () async {
    final dir = await Directory.systemTemp.createTemp('w66_ai_');
    addTearDown(() => deleteTempDir(dir));
    final storage = LocalVaultStorage(dir);
    await writeAiSettings(storage, const AiSettings(), device: 'pixel-test');
    final data = jsonDecode(await storage.readText(aiSettingsPath)) as Map;
    final by = data['_written_by'] as Map? ?? <String, dynamic>{};
    expect(by['device'], 'pixel-test');
    expect(DateTime.tryParse(by['at'] as String), isNotNull);
  });
}
