// lib/mobile_share_intake.dart
import 'package:tylog_core/tylog_core.dart';

String? shareSourceApp(String? referrer) {
  if (referrer == null || referrer.isEmpty ||
      referrer == 'org.tylog.tylog' || referrer.startsWith('org.tylog.tylog.')) {
    return null;
  }
  if (referrer.startsWith('org.telegram')) return 'Telegram';
  if (referrer.startsWith('com.whatsapp')) return 'WhatsApp';
  return referrer;
}

String addSourceApp(String source, String app) =>
    replaceNoteProperty(source, 'source_app', app);
