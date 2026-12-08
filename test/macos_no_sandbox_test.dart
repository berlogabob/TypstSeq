import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:xml/xml.dart'; // Assuming a dependency for XML parsing is available or I handle it with regex/string checks. Given the task context, simple string checking against the known XML structure is safest unless dependencies are explicitly allowed.

void main() {
  const releaseEntitlementsPath = 'macos/Runner/Release.entitlements';
  const debugProfileEntitlementsPath = 'macos/Runner/DebugProfile.entitlements';
  const sandboxKey = 'com.apple.security.app-sandbox';
  const expectedValue = '<false/>';
  const forbiddenValue = '<true/>';

  // Helper to read and check the entitlement file
  bool isNoSandboxConfigured(String filePath) {
    try {
      final file = File(filePath);
      if (!file.existsSync()) {
        print('Error: Entitlement file not found at $filePath');
        return false;
      }
      final contents = file.readAsStringSync();

      // Simple line-by-line check for the specific key and value
      // We look for the key line followed by the value line.
      // This handles the constraint: "the test must look at the value that follows the sandbox key"
      final lines = contents.split(RegExp(r'\r?\n'));
      bool foundKey = false;
      for (final line in lines) {
        if (line.contains('<key>$sandboxKey</key>') && !foundKey) {
          foundKey = true;
          continue;
        }
        if (foundKey && line.trim().contains(expectedValue)) {
          return true; // Found key and correct value immediately after
        }
        if (foundKey && line.trim().contains(forbiddenValue)) {
          return false; // Found key but incorrect value
        }
      }
      // If key was found but no value was found afterwards, or loop finished without confirmation
      return false;
    } catch (e) {
      print('Error reading or parsing $filePath: $e');
      return false;
    }
  }

  test('Release entitlements must disable app sandbox', () {
    expect(isNoSandboxConfigured(releaseEntitlementsPath), isTrue);
  });

  test('DebugProfile entitlements must disable app sandbox', () {
    expect(isNoSandboxConfigured(debugProfileEntitlementsPath), isTrue);
  });
}