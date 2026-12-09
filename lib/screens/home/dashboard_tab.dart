import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/date_helper.dart';
import '../../models/course.dart';
import '../../models/holiday.dart';
import '../../models/task.dart';
import '../../providers/auth_provider.dart';
import '../../providers/schedule_provider.dart';
import '../../providers/settings_provider.dart';
import '../../providers/task_provider.dart';
import '../../routes.dart';
import '../../services/holiday_service.dart';
import '../../widgets/app_card.dart';
import '../../widgets/course_tile.dart';
import '../../widgets/section_header.dart';
import '../../widgets/task_tile.dart';

/// Beranda: today's classes, near deadlines, and the next holiday.
class DashboardTab extends StatefulWidget {
  const DashboardTab({super.key, required this.onOpenTab});

  final ValueChanged<int> onOpenTab;

  @override
  State<DashboardTab> createState() => _DashboardTabState();
}

class _DashboardTabState extends State<DashboardTab> {
  late Future<Holiday?> _nextHoliday;

  @override
  void initState() {
    super.initState();
    _nextHoliday = _loadNextHoliday();
  }

  Future<Holiday?> _loadNextHoliday() async {
    final service = context.read<HolidayService>();
    final today = DateHelper.dateOnly(DateTime.now());
    for (final year in [today.year, today.year + 1]) {
      try {
        final result = await service.fetch(year);
        for (final h in result.holidays) {
          if (!h.date.isBefore(today)) return h;
        }
      } on HolidayException {
        continue;
      }
    }
    return null;
  }

  Future<void> _refresh() async {
    setState(() => _nextHoliday = _loadNextHoliday());
    await Future.wait([
      context.read<ScheduleProvider>().load(),
      context.read<TaskProvider>().load(),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final schedule = context.watch<ScheduleProvider>();
    final tasks = context.watch<TaskProvider>();
    final reminderDays = context.watch<SettingsProvider>().reminderDays;
    final today = schedule.forDay(now.weekday);
    final due = tasks.dueWithin(reminderDays);

    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(Gap.page, Gap.sm, Gap.page, Gap.section),
        children: [
          _Header(now: now),
          const SizedBox(height: Gap.lg),
          _SummaryStrip(
            classesToday: today.length,
            openTasks: tasks.openTasks.length,
            doneTasks: tasks.doneCount,
          ),
          if (tasks.nearest != null) ...[
            const SizedBox(height: Gap.md),
            _NearestDeadlineCard(
              task: tasks.nearest!,
              courseColor: _toneFor(schedule, tasks.nearest!),
            ),
          ],
          SectionHeader(
            title: 'Tenggat $reminderDays hari ke depan',
            actionLabel: 'Semua tugas',
            onAction: () => widget.onOpenTab(2),
          ),
          _DueList(tasks: due, schedule: schedule),
          SectionHeader(
            title: 'Kelas hari ini',
            actionLabel: 'Jadwal',
            onAction: () => widget.onOpenTab(1),
          ),
          _TodayClasses(courses: today, now: now),
          SectionHeader(
            title: 'Libur nasional berikutnya',
            actionLabel: 'Kalender libur',
            onAction: () => widget.onOpenTab(3),
          ),
          FutureBuilder<Holiday?>(
            future: _nextHoliday,
            builder: (context, snap) {
              if (snap.connectionState != ConnectionState.done) {
                return const AppCard(child: LinearProgressIndicator(minHeight: 2));
              }
              final holiday = snap.data;
              if (holiday == null) {
                return AppCard(
                  child: Text('Data libur belum bisa dimuat', style: Theme.of(context).textTheme.bodyMedium),
                );
              }
              return _HolidayCard(holiday: holiday);
            },
          ),
          const SizedBox(height: Gap.lg),
          _AssistantPrompt(
            onTap: () => Navigator.pushNamed(
              context,
              AppRoutes.assistant,
              arguments: 'Susun rencana belajar untuk 7 hari ke depan berdasarkan jadwal dan tugasku.',
            ),
          ),
        ],
      ),
    );
  }

  static Color? _toneFor(ScheduleProvider schedule, Task task) {
    final course = schedule.byId(task.courseId);
    return course == null ? null : AppColors.courseTone(course.colorIndex);
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.now});

  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final p = context.palette;
    final profile = context.watch<AuthProvider>().profile;

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(DateHelper.dayName(now.weekday), style: text.bodyMedium),
              const SizedBox(height: 2),
              Text(
                DateHelper.longDate(now).split(', ').last,
                style: text.headlineMedium,
              ),
            ],
          ),
        ),
        GestureDetector(
          onTap: () => Navigator.pushNamed(context, AppRoutes.profile),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: p.raised,
                child: Text(
                  profile?.initials.isNotEmpty == true ? profile!.initials : '?',
                  style: text.labelLarge,
                ),
              ),
              if (profile != null && profile.semester > 0)
                Positioned(
                  right: -4,
                  bottom: -4,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                    decoration: BoxDecoration(
                      color: p.card,
                      borderRadius: BorderRadius.circular(Radii.tag),
                      border: Border.all(color: p.hairline),
                    ),
                    child: Text('S${profile.semester}', style: text.labelSmall),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Three figures in one card, split by hairlines.
class _SummaryStrip extends StatelessWidget {
  const _SummaryStrip({required this.classesToday, required this.openTasks, required this.doneTasks});

  final int classesToday;
  final int openTasks;
  final int doneTasks;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    Widget divider() => Container(width: 1, height: 36, color: p.hairline);

    return AppCard(
      padding: const EdgeInsets.symmetric(vertical: Gap.lg),
      child: Row(
        children: [
          Expanded(child: _Figure(value: classesToday, label: 'Kelas hari ini')),
          divider(),
          Expanded(child: _Figure(value: openTasks, label: 'Tugas terbuka')),
          divider(),
          Expanded(child: _Figure(value: doneTasks, label: 'Selesai')),
        ],
      ),
    );
  }
}

class _Figure extends StatelessWidget {
  const _Figure({required this.value, required this.label});

  final int value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      children: [
        Text(
          '$value',
          style: text.headlineSmall?.copyWith(
            height: 1,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(height: Gap.xs),
        Text(label, style: text.bodySmall, textAlign: TextAlign.center),
      ],
    );
  }
}

/// The most urgent open task, with a countdown and step progress.
class _NearestDeadlineCard extends StatelessWidget {
  const _NearestDeadlineCard({required this.task, this.courseColor});

  final Task task;
  final Color? courseColor;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final p = context.palette;
    final urgent = task.isOverdue || task.deadline.difference(DateTime.now()).inHours < 48;
    final progress = task.steps.isEmpty ? null : task.doneSteps / task.steps.length;

    return AppCard(
      onTap: () => Navigator.pushNamed(context, AppRoutes.taskDetail, arguments: task.id),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Tenggat terdekat', style: text.bodySmall),
                    const SizedBox(height: Gap.xs),
                    Text(task.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: text.titleMedium),
                    if (task.courseName.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(task.courseName, style: text.bodyMedium),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: Gap.md),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    task.deadlineLabel,
                    style: text.labelLarge?.copyWith(
                      color: task.isOverdue ? AppColors.danger : (urgent ? AppColors.warning : p.textPrimary),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    DateHelper.dateTime(task.deadline),
                    style: text.bodySmall?.copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
                  ),
                ],
              ),
            ],
          ),
          if (progress != null) ...[
            const SizedBox(height: Gap.md),
            ClipRRect(
              borderRadius: BorderRadius.circular(2),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 4,
                backgroundColor: p.raised,
                color: courseColor ?? p.accent,
              ),
            ),
            const SizedBox(height: Gap.xs),
            Text('${task.doneSteps} dari ${task.steps.length} langkah selesai', style: text.bodySmall),
          ],
        ],
      ),
    );
  }
}

class _DueList extends StatelessWidget {
  const _DueList({required this.tasks, required this.schedule});

  final List<Task> tasks;
  final ScheduleProvider schedule;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    if (tasks.isEmpty) {
      return AppCard(child: Text('Tidak ada tenggat dalam waktu dekat', style: text.bodyMedium));
    }
    final taskProvider = context.read<TaskProvider>();
    final shown = tasks.take(4).toList();
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (var i = 0; i < shown.length; i++) ...[
            if (i > 0) const Divider(indent: Gap.md, endIndent: Gap.md),
            TaskTile(
              task: shown[i],
              courseColor: _DashboardTabState._toneFor(schedule, shown[i]),
              onToggle: () => taskProvider.toggleDone(shown[i]),
              onTap: () => Navigator.pushNamed(context, AppRoutes.taskDetail, arguments: shown[i].id),
            ),
          ],
        ],
      ),
    );
  }
}

class _TodayClasses extends StatelessWidget {
  const _TodayClasses({required this.courses, required this.now});

  final List<Course> courses;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    if (courses.isEmpty) {
      return AppCard(
        child: Text('Tidak ada kelas hari ini', style: Theme.of(context).textTheme.bodyMedium),
      );
    }
    final minutes = now.hour * 60 + now.minute;
    return AppCard(
      padding: const EdgeInsets.symmetric(vertical: Gap.xs),
      child: Column(
        children: [
          for (var i = 0; i < courses.length; i++) ...[
            if (i > 0) const Divider(indent: Gap.lg, endIndent: Gap.lg),
            CourseTile(
              course: courses[i],
              isNow: minutes >= courses[i].startMinutes && minutes < courses[i].endMinutes,
              onTap: () => Navigator.pushNamed(context, AppRoutes.courseForm, arguments: courses[i]),
            ),
          ],
        ],
      ),
    );
  }
}

class _HolidayCard extends StatelessWidget {
  const _HolidayCard({required this.holiday});

  final Holiday holiday;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final p = context.palette;
    final days = holiday.daysFromToday;

    return AppCard(
      child: Row(
        children: [
          Container(
            width: 48,
            padding: const EdgeInsets.symmetric(vertical: 6),
            decoration: BoxDecoration(
              color: p.raised,
              borderRadius: BorderRadius.circular(Radii.control),
            ),
            child: Column(
              children: [
                Text(
                  '${holiday.date.day}',
                  style: text.titleLarge?.copyWith(height: 1, fontFeatures: const [FontFeature.tabularFigures()]),
                ),
                const SizedBox(height: 2),
                Text(DateHelper.monthYear(holiday.date).substring(0, 3), style: text.labelSmall),
              ],
            ),
          ),
          const SizedBox(width: Gap.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(holiday.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: text.titleSmall),
                const SizedBox(height: 2),
                Text(
                  '${DateHelper.dayName(holiday.date.weekday)}${holiday.isCollectiveLeave ? ', cuti bersama' : ''}',
                  style: text.bodySmall,
                ),
              ],
            ),
          ),
          Text(
            days == 0 ? 'Hari ini' : '$days hari lagi',
            style: text.labelMedium?.copyWith(color: AppColors.holiday),
          ),
        ],
      ),
    );
  }
}

class _AssistantPrompt extends StatelessWidget {
  const _AssistantPrompt({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final p = context.palette;
    return AppCard(
      color: p.accentSoft,
      onTap: onTap,
      child: Row(
        children: [
          Icon(Icons.chat_bubble_outline, color: p.accent),
          const SizedBox(width: Gap.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Susun rencana belajar minggu ini', style: text.titleSmall),
                const SizedBox(height: 2),
                Text('Asisten membaca jadwal, tenggat, dan hari libur', style: text.bodySmall),
              ],
            ),
          ),
          Icon(Icons.chevron_right, color: p.textMuted),
        ],
      ),
    );
  }
}
