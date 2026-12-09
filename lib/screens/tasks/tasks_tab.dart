import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../models/task.dart';
import '../../providers/schedule_provider.dart';
import '../../providers/settings_provider.dart';
import '../../providers/task_provider.dart';
import '../../routes.dart';
import '../../widgets/app_card.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/inline_notice.dart';
import '../../widgets/task_tile.dart';

/// Task list with search, filter, swipe to delete, and undo.
class TasksTab extends StatefulWidget {
  const TasksTab({super.key});

  @override
  State<TasksTab> createState() => _TasksTabState();
}

class _TasksTabState extends State<TasksTab> {
  late TaskFilter _filter;
  final _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    _filter = context.read<SettingsProvider>().hideDoneTasks ? TaskFilter.open : TaskFilter.all;
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _openForm() async {
    final saved = await Navigator.pushNamed(context, AppRoutes.taskForm, arguments: const TaskFormArgs());
    if (saved is Task && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Tugas ditambahkan, tenggat ${saved.deadlineLabel.toLowerCase()}')),
      );
    }
  }

  Future<void> _openDetail(Task task) async {
    final result = await Navigator.pushNamed(context, AppRoutes.taskDetail, arguments: task.id);
    if (result is Task && mounted) _showUndo(result);
  }

  Future<void> _delete(Task task) async {
    await context.read<TaskProvider>().delete(task.id);
    if (mounted) _showUndo(task);
  }

  void _showUndo(Task deleted) {
    final provider = context.read<TaskProvider>();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text('"${deleted.title}" dihapus'),
        action: SnackBarAction(label: 'Urungkan', onPressed: () => provider.restore(deleted)),
      ));
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TaskProvider>();
    final schedule = context.watch<ScheduleProvider>();
    final tasks = provider.filtered(_filter, query: _search.text);
    final p = context.palette;

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openForm,
        icon: const Icon(Icons.add),
        label: const Text('Tugas'),
      ),
      body: RefreshIndicator(
        onRefresh: provider.load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(Gap.page, Gap.sm, Gap.page, 96),
          children: [
            TextField(
              controller: _search,
              onChanged: (_) => setState(() {}),
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Cari tugas atau mata kuliah',
                prefixIcon: const Icon(Icons.search, size: 20),
                suffixIcon: _search.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Hapus pencarian',
                        icon: const Icon(Icons.close, size: 18),
                        onPressed: () => setState(_search.clear),
                      ),
              ),
            ),
            const SizedBox(height: Gap.md),
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<TaskFilter>(
                segments: [
                  for (final f in TaskFilter.values) ButtonSegment(value: f, label: Text(f.label)),
                ],
                selected: {_filter},
                showSelectedIcon: false,
                onSelectionChanged: (s) => setState(() => _filter = s.first),
              ),
            ),
            const SizedBox(height: Gap.md),
            if (provider.error != null) ...[
              InlineNotice(message: provider.error!, icon: Icons.cloud_off_outlined, onRetry: provider.load),
              const SizedBox(height: Gap.md),
            ],
            if (tasks.isEmpty)
              EmptyState(
                icon: Icons.checklist_outlined,
                title: _search.text.isNotEmpty ? 'Tidak ditemukan' : 'Belum ada tugas',
                message: _search.text.isNotEmpty
                    ? 'Coba kata kunci lain.'
                    : 'Catat tugas dan tenggatnya agar muncul di pengingat Beranda.',
                actionLabel: _search.text.isEmpty && _filter != TaskFilter.done ? 'Tambah tugas' : null,
                onAction: _openForm,
              )
            else
              AppCard(
                padding: EdgeInsets.zero,
                child: ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: tasks.length,
                  separatorBuilder: (_, _) => const Divider(indent: Gap.md, endIndent: Gap.md),
                  itemBuilder: (context, i) {
                    final task = tasks[i];
                    final course = schedule.byId(task.courseId);
                    return Dismissible(
                      key: ValueKey(task.id),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        color: AppColors.danger.withValues(alpha: 0.12),
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: Gap.xl),
                        child: Icon(Icons.delete_outline, color: AppColors.danger.withValues(alpha: 0.9)),
                      ),
                      onDismissed: (_) => _delete(task),
                      child: TaskTile(
                        task: task,
                        courseColor: course == null ? p.textMuted : AppColors.courseTone(course.colorIndex),
                        onToggle: () => provider.toggleDone(task),
                        onTap: () => _openDetail(task),
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
