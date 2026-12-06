import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import '../../constants.dart';
import '../audio_processing_settings.dart';
import '../screenshots_settings.dart';
import '../settings_sheet.dart';
import 'settings_page.dart';
import 'device_only_switch.dart';
import '../../ai/ai_settings.dart';
import '../../audio/processing_policy.dart';

class AiPage extends StatelessWidget {
  const AiPage({super.key, required this.settings});
  final SettingsSheet settings;

  @override
  Widget build(BuildContext context) => SettingsPage(
    title: 'AI',
    children: [
      if (settings.storage case final storage?)
        FutureBuilder(
          future: readAiSettingsWriter(storage),
          builder: (context, snapshot) {
            final writer = snapshot.data;
            if (writer == null) return const SizedBox.shrink();
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: kSpace16),
              child: Text(
                'Last saved by ${writer.device} · ${DateFormat('dd MMM HH:mm').format(writer.at.toLocal())}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            );
          },
        ),
      if (settings.storage case final storage?)
        DeviceOnlySwitch(storage: storage, sharedPath: aiSettingsPath),
      _row(
        context,
        'Servers',
        'Connections and worker status',
        AiSettingsSection.servers,
      ),
      _row(
        context,
        'Audio',
        'Transcription, translation, and languages',
        AiSettingsSection.audio,
      ),
      _row(
        context,
        'Articles',
        'Article extraction server and model',
        AiSettingsSection.articles,
      ),
      _row(
        context,
        'Links',
        'People, places and topics found in your day log',
        AiSettingsSection.enrich,
      ),
      ListTile(
        title: const Text('Screenshots'),
        subtitle: const Text('OCR model, schedule, and folder'),
        trailing: const Icon(Icons.chevron_right),
        onTap: settings.readScreenshotsStatus == null
            ? null
            : () => Navigator.push<void>(
                context,
                MaterialPageRoute(
                  settings: const RouteSettings(name: '$kSettingsRoute/ai'),
                  builder: (_) => screenshotsPage(settings),
                ),
              ),
      ),
    ],
  );

  ListTile _row(
    BuildContext context,
    String title,
    String subtitle,
    AiSettingsSection section,
  ) => ListTile(
    title: Text(title),
    subtitle: Text(subtitle),
    trailing: const Icon(Icons.chevron_right),
    onTap: settings.audioPolicyRead == null
        ? null
        : () => Navigator.push<void>(
            context,
            MaterialPageRoute(
              settings: const RouteSettings(name: '$kSettingsRoute/ai'),
              builder: (_) => aiSectionPage(settings, title, section),
            ),
          ),
  );
}

Widget aiSectionPage(
  SettingsSheet settings,
  String title,
  AiSettingsSection section,
) => SettingsPage(
  title: title,
  children: [
    if (section == AiSettingsSection.audio && settings.storage != null)
      DeviceOnlySwitch(
        storage: settings.storage!,
        sharedPath: processingSettingsPath,
      ),
    AudioProcessingSettings(
      section: section,
      read: settings.audioPolicyRead!,
      write: settings.audioPolicyWrite!,
      processNow: settings.onProcessAudio!,
      onOpenProcessing: settings.onOpenProcessing,
      readAi: settings.readAi,
      writeAi: settings.writeAi,
      readWorkers: settings.readWorkers,
    ),
  ],
);

Widget screenshotsPage(SettingsSheet settings) => SettingsPage(
  title: 'Screenshots',
  children: [
    if (settings.audioPolicyRead != null)
      AudioProcessingSettings(
        section: AiSettingsSection.screenshots,
        read: settings.audioPolicyRead!,
        write: settings.audioPolicyWrite!,
        processNow: settings.onProcessAudio!,
        onOpenProcessing: settings.onOpenProcessing,
        readAi: settings.readAi,
        writeAi: settings.writeAi,
        readWorkers: settings.readWorkers,
      ),
    ScreenshotsSettings(
      mode: settings.screenshotsMode,
      time: settings.screenshotsTime,
      onConfigure: settings.onConfigureScreenshots!,
      onProcessNow: settings.onProcessScreenshots!,
      readStatus: settings.readScreenshotsStatus!,
      folder: settings.screenshotsFolder,
      onFolderChanged: settings.onScreenshotsFolderChanged,
      readWanted: settings.readScreenshotsWanted,
      editable: true,
    ),
  ],
);
