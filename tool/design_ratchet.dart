// ignore_for_file: unused_import

import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';

/// sha256 hex of the canonical JSON (keys sorted at every level) of the light spec followed by the dark spec.
String specHash(Map<String, Object?> light, Map<String, Object?> dark) =>
    throw UnimplementedError();

/// Violations of the ratchet; empty means ok. [screens] is the decoded design/screens.json,
/// [specHashes] frame -> specHash for every frame that has spec files, [readTest] returns the text of a test file or null.
List<String> checkRatchet({
  required Map<String, Object?> screens,
  required Map<String, String> specHashes,
  required String? Function(String testPath) readTest,
}) => throw UnimplementedError();

/// The `baseline` block after an update; throws StateError when it would be worse than the stored one.
Map<String, Object?> updatedBaseline({
  required Map<String, Object?> screens,
  required Map<String, String> specHashes,
}) => throw UnimplementedError();
