import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/date_helper.dart';
import '../../models/task.dart';
import '../../models/task_step.dart';
import '../../providers/task_provider.dart';
import '../../routes.dart';
import '../../services/api_client.dart';
import '../../services/assistant_service.dart';
import '../../services/intent_service.dart';
import '../../widgets/app_card.dart';
import '../../widgets/section_header.dart';

/// Task detail with steps. The assistant can draft the steps.
/// Pops with the deleted [Task] so the list can offer undo.
class TaskDetailScreen extends StatefulWidget {
  const TaskDetailScreen({super.key, required this.taskId});

  final String taskId;

  @override
  State<TaskDetailScreen> createState() => _TaskDetailScreenState();
}

class _TaskDetailScreenState extends State<TaskDetailScreen> {
  bool _drafting = false;

  Future<void> _draftSteps(Task task) async {
    setState(() => _drafting = true);
    final service = context.read<AssistantService>();
    try {
      final steps = await service.breakdown(task);
      if (!mounted) return;
      setState(() => _drafting = false);
      final accepted = await _confirmSteps(steps);
      if (accepted == true && mounted) {
        await context.read<TaskProvider>().setSteps(task, steps);
      }
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _drafting = false);
    }
  }

  Future<bool?> _confirmSteps(List<TaskStep> steps) {
    final total = steps.fold<int>(0, (sum, s) => sum + s.minutes);
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        final text = Theme.of(ctx).textTheme;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(Gap.xxl, Gap.xxl, Gap.xxl, Gap.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Usulan langkah', style: text.titleMedium),
                const SizedBox(height: Gap.xs),
                Text('Perkiraan total ${_duration(total)}', style: text.bodySmall),
                const SizedBox(height: Gap.lg),
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: steps.length,
                    separatorBuilder: (_, _) => const SizedBox(height: Gap.sm),
                    itemBuilder: (_, i) => Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 24,
                          child: Text('${i + 1}.', style: text.bodyMedium),
                        ),
                        Expanded(child: Text(steps[i].title, style: text.bodyLarge)),
                        const SizedBox(width: Gap.sm),
                        Text(_duration(steps[i].minutes), style: text.bodySmall),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: Gap.xxl),
                FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Pakai langkah ini')),
                const SizedBox(height: Gap.sm),
                TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
              ],
            ),
          ),
        );
      },
    );
  }

  static String _duration(int minutes) {
    if (minutes < 60) return '$minutes mnt';
    final h = minutes ~/ 60;
    final m = minutes % 60;
    return m == 0 ? '$h jam' : '$h jam $m mnt';
  }

  Future<void> _delete(Task task) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus tugas?'),
        content: Text('"${task.title}" akan dihapus dari semua perangkat.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    await context.read<TaskProvider>().delete(task.id);
    if (mounted) Navigator.pop(context, task);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TaskProvider>();
    final task = provider.byId(widget.taskId);
    final text = Theme.of(context).textTheme;
    final p = context.palette;

    if (task == null) {
      return Scaffold(appBar: AppBar(), body: const Center(child: Text('Tugas tidak ditemukan')));
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail tugas'),
        actions: [
          IconButton(
            tooltip: 'Bagikan',
            icon: const Icon(Icons.share_outlined),
            onPressed: () => IntentService.shareTask(task),
          ),
          IconButton(
            tooltip: 'Ubah',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => Navigator.pushNamed(context, AppRoutes.taskForm, arguments: TaskFormArgs(task: task)),
          ),
          IconButton(tooltip: 'Hapus', icon: const Icon(Icons.delete_outline), onPressed: () => _delete(task)),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(Gap.page, Gap.sm, Gap.page, Gap.xxl),
          children: [
            if (task.courseName.isNotEmpty) Text(task.courseName, style: text.bodyMedium),
            const SizedBox(height: Gap.xs),
            Text(task.title, style: text.headlineSmall),
            const SizedBox(height: Gap.lg),
            AppCard(
              child: Column(
                children: [
                  _InfoRow(
                    label: 'Tenggat',
                    value: '${DateHelper.longDate(task.deadline)}, '
                        '${DateHelper.formatTime(task.deadline.hour, task.deadline.minute)}',
                  ),
                  const SizedBox(height: Gap.md),
                  _InfoRow(
                    label: 'Sisa waktu',
                    value: task.isDone ? 'Sudah selesai' : task.deadlineLabel,
                    valueColor: task.isOverdue ? AppColors.danger : null,
                  ),
                  const SizedBox(height: Gap.md),
                  _InfoRow(label: 'Prioritas', value: task.priority.label),
                ],
              ),
            ),
            if (task.note.isNotEmpty) ...[
              const SectionHeader(title: 'Catatan'),
              AppCard(child: Text(task.note, style: text.bodyLarge)),
            ],
            SectionHeader(
              title: 'Langkah kerja',
              actionLabel: task.steps.isEmpty ? null : 'Susun ulang',
              onAction: _drafting ? null : () => _draftSteps(task),
            ),
            if (task.steps.isEmpty)
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Pecah tugas ini jadi langkah kecil yang bisa dicentang.', style: text.bodyMedium),
                    const SizedBox(height: Gap.md),
                    OutlinedButton.icon(
                      onPressed: _drafting ? null : () => _draftSteps(task),
                      icon: _drafting
                          ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                          : const Icon(Icons.format_list_numbered, size: 18),
                      label: Text(_drafting ? 'Asisten sedang menyusun' : 'Susun dengan asisten'),
                    ),
                  ],
                ),
              )
            else
              AppCard(
                padding: const EdgeInsets.symmetric(vertical: Gap.xs),
                child: Column(
                  children: [
                    for (var i = 0; i < task.steps.length; i++)
                      CheckboxListTile(
                        value: task.steps[i].done,
                        onChanged: (_) => provider.toggleStep(task, i),
                        controlAffinity: ListTileControlAffinity.leading,
                        dense: true,
                        title: Text(
                          task.steps[i].title,
                          style: text.bodyLarge?.copyWith(
                            color: task.steps[i].done ? p.textMuted : p.textPrimary,
                            decoration: task.steps[i].done ? TextDecoration.lineThrough : null,
                          ),
                        ),
                        secondary: Text(_duration(task.steps[i].minutes), style: text.bodySmall),
                      ),
                  ],
                ),
              ),
            const SizedBox(height: Gap.section),
            task.isDone
                ? OutlinedButton(onPressed: () => provider.toggleDone(task), child: const Text('Tandai belum selesai'))
                : FilledButton(onPressed: () => provider.toggleDone(task), child: const Text('Tandai selesai')),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value, this.valueColor});

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(width: 96, child: Text(label, style: text.bodyMedium)),
        Expanded(
          child: Text(
            value,
            style: text.bodyLarge?.copyWith(color: valueColor, fontFeatures: const [FontFeature.tabularFigures()]),
          ),
        ),
      ],
    );
  }
}
