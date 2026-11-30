/// Windows-safe filename helpers for vault files.
const _reserved = <String>{'CON', 'PRN', 'AUX', 'NUL', 'COM1', 'COM2', 'COM3',
  'COM4', 'COM5', 'COM6', 'COM7', 'COM8', 'COM9', 'LPT1', 'LPT2', 'LPT3',
  'LPT4', 'LPT5', 'LPT6', 'LPT7', 'LPT8', 'LPT9'};
bool _isInvalidChar(String s) {
  for (var i = 0; i < s.length; i++) {
    final c = s.codeUnitAt(i);
    if (c < 0x20 || c == 0x7F) return true;
    if (c == 0x2F || c == 0x5C || c == 0x3A || c == 0x2A || c == 0x3F ||
        c == 0x22 || c == 0x3C || c == 0x3E || c == 0x7C) return true;
  }
  return false;
}
String safeNoteFileName(String title) {
  final buf = StringBuffer();
  for (var i = 0; i < title.length; i++) {
    if (title.startsWith(': ', i)) {
      buf.write(' - ');
      i++;
    } else {
      final c = title.codeUnitAt(i);
      buf.write((c < 0x20 || c == 0x7F || c == 0x2F || c == 0x5C || c == 0x3A ||
          c == 0x2A || c == 0x3F || c == 0x22 || c == 0x3C || c == 0x3E ||
          c == 0x7C) ? '-' : String.fromCharCode(c));
    }
  }
  var result = buf.toString().replaceAll(RegExp(r'[.\- ]+$'), '');
  if (result.isEmpty) return 'untitled';
  if (_reserved.contains(result.split('.').first.toUpperCase())) result += '_';
  return result;
}
bool windowsInvalidPath(String vaultPath) {
  for (final seg in vaultPath.split('/')) {
    if (seg.isEmpty) continue;
    if (_isInvalidChar(seg) || seg.endsWith('.')) return true;
    if (_reserved.contains(seg.split('.').first.toUpperCase())) return true;
  }
  return false;
}
