import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_spacing.dart';
import '../providers/auth_provider.dart';
import '../routes.dart';
import 'brand_mark.dart';

/// Side menu for pages outside the bottom tabs.
class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key, required this.onSelectTab});

  final ValueChanged<int> onSelectTab;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final profile = auth.profile;
    final text = Theme.of(context).textTheme;
    final p = context.palette;

    void go(String route) {
      Navigator.pop(context);
      Navigator.pushNamed(context, route);
    }

    void tab(int index) {
      Navigator.pop(context);
      onSelectTab(index);
    }

    return Drawer(
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(Gap.xl, Gap.xl, Gap.xl, Gap.lg),
              child: BrandMark(size: 32),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Gap.xl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(profile?.name ?? '', style: text.titleSmall),
                  const SizedBox(height: 2),
                  Text(
                    [profile?.nim, profile?.studyProgram].where((s) => s != null && s.isNotEmpty).join('  ·  '),
                    style: text.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(height: Gap.lg),
            Divider(color: p.hairline),
            const SizedBox(height: Gap.sm),
            _item(context, Icons.today_outlined, 'Beranda', () => tab(0)),
            _item(context, Icons.calendar_view_week_outlined, 'Jadwal kuliah', () => tab(1)),
            _item(context, Icons.checklist_outlined, 'Tugas', () => tab(2)),
            _item(context, Icons.event_outlined, 'Hari libur nasional', () => tab(3)),
            _item(context, Icons.chat_bubble_outline, 'Asisten belajar', () => go(AppRoutes.assistant)),
            const SizedBox(height: Gap.sm),
            Divider(color: p.hairline),
            const SizedBox(height: Gap.sm),
            _item(context, Icons.person_outline, 'Profil', () => go(AppRoutes.profile)),
            _item(context, Icons.tune_outlined, 'Pengaturan', () => go(AppRoutes.settings)),
            const Spacer(),
            _item(context, Icons.logout_outlined, 'Keluar', () async {
              final confirmed = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Keluar dari akun?'),
                  content: const Text('Data tersimpan di akunmu dan muncul lagi saat masuk.'),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
                    TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Keluar')),
                  ],
                ),
              );
              if (confirmed == true && context.mounted) {
                Navigator.pop(context);
                await context.read<AuthProvider>().logout();
              }
            }),
            const SizedBox(height: Gap.md),
          ],
        ),
      ),
    );
  }

  Widget _item(BuildContext context, IconData icon, String label, VoidCallback onTap) {
    return ListTile(
      leading: Icon(icon, size: 20),
      title: Text(label, style: Theme.of(context).textTheme.bodyLarge),
      minLeadingWidth: 20,
      horizontalTitleGap: Gap.md,
      contentPadding: const EdgeInsets.symmetric(horizontal: Gap.xl),
      visualDensity: const VisualDensity(vertical: -1),
      onTap: onTap,
    );
  }
}
