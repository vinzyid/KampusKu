import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/validators.dart';
import '../../providers/auth_provider.dart';
import '../../providers/schedule_provider.dart';
import '../../providers/task_provider.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/loading_button.dart';
import '../../widgets/section_header.dart';

/// Student profile stored on the server (users table).
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _nim;
  late final TextEditingController _program;
  late int _semester;

  @override
  void initState() {
    super.initState();
    final profile = context.read<AuthProvider>().profile;
    _name = TextEditingController(text: profile?.name);
    _nim = TextEditingController(text: profile?.nim);
    _program = TextEditingController(text: profile?.studyProgram);
    _semester = profile?.semester ?? 1;
  }

  @override
  void dispose() {
    _name.dispose();
    _nim.dispose();
    _program.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    final current = auth.profile;
    if (current == null) return;
    try {
      await auth.updateProfile(current.copyWith(
        name: _name.text.trim(),
        nim: _nim.text.trim(),
        studyProgram: _program.text.trim(),
        semester: _semester,
      ));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Profil disimpan')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal menyimpan: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final profile = auth.profile;
    final schedule = context.watch<ScheduleProvider>();
    final tasks = context.watch<TaskProvider>();
    final text = Theme.of(context).textTheme;
    final p = context.palette;
    const gap = SizedBox(height: Gap.lg);

    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(Gap.page, Gap.sm, Gap.page, Gap.xxl),
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: p.raised,
                    child: Text(profile?.initials ?? '', style: text.titleMedium),
                  ),
                  const SizedBox(width: Gap.lg),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(profile?.name ?? '', style: text.titleMedium),
                        const SizedBox(height: 2),
                        Text(profile?.email ?? '', style: text.bodyMedium),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: Gap.xl),
              AppCard(
                padding: const EdgeInsets.symmetric(vertical: Gap.lg),
                child: Row(
                  children: [
                    _Stat(value: '${schedule.courses.length}', label: 'Mata kuliah'),
                    _Stat(value: '${schedule.totalCredits}', label: 'SKS'),
                    _Stat(value: '${tasks.doneCount}/${tasks.tasks.length}', label: 'Tugas selesai'),
                  ],
                ),
              ),
              const SectionHeader(title: 'Data mahasiswa'),
              AppTextField(
                label: 'Nama lengkap',
                controller: _name,
                validator: (v) => Validators.required(v, field: 'Nama'),
              ),
              gap,
              AppTextField(label: 'NIM', controller: _nim, keyboardType: TextInputType.number, validator: Validators.nim),
              gap,
              AppTextField(label: 'Program studi', controller: _program),
              gap,
              Text('Semester', style: text.labelMedium),
              const SizedBox(height: Gap.sm - 2),
              DropdownButtonFormField<int>(
                initialValue: _semester,
                items: [for (var i = 1; i <= 14; i++) DropdownMenuItem(value: i, child: Text('Semester $i'))],
                onChanged: (v) => setState(() => _semester = v ?? 1),
              ),
              const SizedBox(height: Gap.section),
              LoadingButton(label: 'Simpan profil', loading: auth.busy, onPressed: _save),
              const SizedBox(height: Gap.md),
              TextButton(
                style: TextButton.styleFrom(foregroundColor: AppColors.danger),
                onPressed: () async {
                  Navigator.of(context).popUntil((r) => r.isFirst);
                  await context.read<AuthProvider>().logout();
                },
                child: const Text('Keluar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Expanded(
      child: Column(
        children: [
          Text(value, style: text.titleLarge?.copyWith(fontFeatures: const [FontFeature.tabularFigures()])),
          const SizedBox(height: 2),
          Text(label, style: text.bodySmall),
        ],
      ),
    );
  }
}
