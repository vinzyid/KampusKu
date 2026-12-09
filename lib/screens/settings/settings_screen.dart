import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/api_config.dart';
import '../../core/theme/app_spacing.dart';
import '../../providers/settings_provider.dart';
import '../../widgets/app_card.dart';
import '../../widgets/section_header.dart';

/// Dialog to change the Laravel server address. Also used on the login page.
Future<void> showServerDialog(BuildContext context) async {
    final settings = context.read<SettingsProvider>();
    final controller = TextEditingController(text: settings.backendUrl);
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Alamat server KampusKu'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Emulator: ${ApiConfig.defaultBackendUrl}. HP fisik: alamat IP laptop, misalnya http://192.168.1.10:8000.',
              style: Theme.of(ctx).textTheme.bodySmall,
            ),
            const SizedBox(height: Gap.md),
            TextField(controller: controller, keyboardType: TextInputType.url, autofocus: true),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, ApiConfig.defaultBackendUrl),
            child: const Text('Bawaan'),
          ),
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          TextButton(onPressed: () => Navigator.pop(ctx, controller.text), child: const Text('Simpan')),
        ],
      ),
    );
    controller.dispose();
    if (result != null && result.trim().isNotEmpty) await settings.setBackendUrl(result);
}

/// Preferences saved with SharedPreferences.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(Gap.page, 0, Gap.page, Gap.xxl),
          children: [
            const SectionHeader(title: 'Tampilan'),
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<ThemeMode>(
                segments: const [
                  ButtonSegment(value: ThemeMode.system, label: Text('Ikuti sistem')),
                  ButtonSegment(value: ThemeMode.light, label: Text('Terang')),
                  ButtonSegment(value: ThemeMode.dark, label: Text('Gelap')),
                ],
                selected: {settings.themeMode},
                showSelectedIcon: false,
                onSelectionChanged: (s) => settings.setThemeMode(s.first),
              ),
            ),
            const SectionHeader(title: 'Pengingat tenggat'),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text('Tampilkan tenggat dalam', style: text.bodyLarge)),
                      Text(
                        '${settings.reminderDays} hari',
                        style: text.labelLarge?.copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
                      ),
                    ],
                  ),
                  Slider(
                    value: settings.reminderDays.toDouble(),
                    min: 1,
                    max: 14,
                    divisions: 13,
                    label: '${settings.reminderDays} hari',
                    onChanged: (v) => settings.setReminderDays(v.round()),
                  ),
                  Text('Tugas dengan tenggat dalam rentang ini muncul di Beranda.', style: text.bodySmall),
                ],
              ),
            ),
            const SizedBox(height: Gap.md),
            AppCard(
              padding: EdgeInsets.zero,
              child: SwitchListTile(
                value: settings.hideDoneTasks,
                onChanged: settings.setHideDoneTasks,
                title: Text('Buka daftar tugas di filter belum selesai', style: text.bodyLarge),
                contentPadding: const EdgeInsets.symmetric(horizontal: Gap.lg),
              ),
            ),
            const SectionHeader(title: 'Server'),
            AppCard(
              padding: EdgeInsets.zero,
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: Gap.lg, vertical: Gap.xs),
                title: Text('Alamat server KampusKu', style: text.bodyLarge),
                subtitle: Text(settings.backendUrl, style: text.bodySmall),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => showServerDialog(context),
              ),
            ),
            const SizedBox(height: Gap.xxl),
            Text('KampusKu 1.0.0  ·  Kelompok 4 TIN6145', style: text.bodySmall, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}
