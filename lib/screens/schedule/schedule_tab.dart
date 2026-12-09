import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/date_helper.dart';
import '../../models/course.dart';
import '../../providers/schedule_provider.dart';
import '../../routes.dart';
import '../../widgets/app_card.dart';
import '../../widgets/course_tile.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/inline_notice.dart';

/// Weekly schedule, one day at a time.
class ScheduleTab extends StatefulWidget {
  const ScheduleTab({super.key});

  @override
  State<ScheduleTab> createState() => _ScheduleTabState();
}

class _ScheduleTabState extends State<ScheduleTab> {
  int _day = DateTime.now().weekday;

  Future<void> _openForm([Course? course]) async {
    final result = await Navigator.pushNamed(context, AppRoutes.courseForm, arguments: course);
    if (!mounted || result == null) return;
    final message = switch (result) {
      Course c => '${c.name} disimpan untuk hari ${c.dayName}',
      'deleted' => 'Mata kuliah dihapus',
      _ => null,
    };
    if (result is Course) setState(() => _day = result.day);
    if (message != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final schedule = context.watch<ScheduleProvider>();
    final courses = schedule.forDay(_day);
    final text = Theme.of(context).textTheme;

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add),
        label: const Text('Mata kuliah'),
      ),
      body: RefreshIndicator(
        onRefresh: schedule.load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(Gap.page, Gap.sm, Gap.page, 96),
          children: [
            _DayPicker(
              selected: _day,
              counts: {for (final e in schedule.byDay.entries) e.key: e.value.length},
              onSelected: (d) => setState(() => _day = d),
            ),
            const SizedBox(height: Gap.lg),
            Row(
              children: [
                Expanded(child: Text(DateHelper.dayName(_day), style: text.titleMedium)),
                Text(
                  '${schedule.courses.length} mata kuliah  ·  ${schedule.totalCredits} SKS',
                  style: text.bodySmall?.copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
                ),
              ],
            ),
            const SizedBox(height: Gap.sm),
            if (schedule.error != null) ...[
              InlineNotice(message: schedule.error!, icon: Icons.cloud_off_outlined, onRetry: schedule.load),
              const SizedBox(height: Gap.sm),
            ],
            if (courses.isEmpty)
              EmptyState(
                icon: Icons.event_available_outlined,
                title: 'Tidak ada kelas',
                message: schedule.courses.isEmpty
                    ? 'Tambahkan mata kuliah pertamamu agar jadwal muncul di Beranda.'
                    : 'Hari ${DateHelper.dayName(_day)} kosong.',
                actionLabel: schedule.courses.isEmpty ? 'Tambah mata kuliah' : null,
                onAction: schedule.courses.isEmpty ? () => _openForm() : null,
              )
            else
              AppCard(
                padding: const EdgeInsets.symmetric(vertical: Gap.xs),
                child: ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: courses.length,
                  separatorBuilder: (_, _) => const Divider(indent: Gap.lg, endIndent: Gap.lg),
                  itemBuilder: (context, i) => CourseTile(
                    course: courses[i],
                    onTap: () => _openForm(courses[i]),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Seven day buttons laid out to fit the screen width.
class _DayPicker extends StatelessWidget {
  const _DayPicker({required this.selected, required this.counts, required this.onSelected});

  final int selected;
  final Map<int, int> counts;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final text = Theme.of(context).textTheme;
    final today = DateTime.now().weekday;

    return Row(
      children: [
        for (var day = 1; day <= 7; day++) ...[
          if (day > 1) const SizedBox(width: Gap.xs),
          Expanded(
            child: Material(
              color: day == selected ? p.accentSoft : p.card,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(Radii.control),
                side: BorderSide(color: day == selected ? p.accent.withValues(alpha: 0.35) : p.hairline),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(Radii.control),
                onTap: () => onSelected(day),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: Gap.sm),
                  child: Column(
                    children: [
                      Text(
                        DateHelper.dayName(day).substring(0, 3),
                        style: text.labelMedium?.copyWith(
                          color: day == selected ? p.textPrimary : p.textSecondary,
                        ),
                      ),
                      const SizedBox(height: Gap.xs),
                      SizedBox(
                        height: 6,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            for (var i = 0; i < (counts[day] ?? 0).clamp(0, 3); i++) ...[
                              if (i > 0) const SizedBox(width: 2),
                              Container(
                                width: 4,
                                height: 4,
                                decoration: BoxDecoration(
                                  color: day == today ? AppColors.accent : p.textMuted,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
