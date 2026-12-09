import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/date_helper.dart';
import '../../models/holiday.dart';
import '../../services/holiday_service.dart';
import '../../services/intent_service.dart';
import '../../widgets/app_card.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/inline_notice.dart';

/// National holidays for a year, from the REST API (FutureBuilder).
class HolidaysTab extends StatefulWidget {
  const HolidaysTab({super.key});

  @override
  State<HolidaysTab> createState() => _HolidaysTabState();
}

class _HolidaysTabState extends State<HolidaysTab> {
  int _year = DateTime.now().year;
  late Future<HolidayResult> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<HolidayResult> _load() => context.read<HolidayService>().fetch(_year);

  void _changeYear(int delta) {
    setState(() {
      _year += delta;
      _future = _load();
    });
  }

  void _retry() => setState(() => _future = _load());

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(Gap.page, Gap.sm, Gap.page, Gap.sm),
          child: Row(
            children: [
              IconButton(
                tooltip: 'Tahun sebelumnya',
                onPressed: () => _changeYear(-1),
                icon: const Icon(Icons.chevron_left),
              ),
              Expanded(
                child: Text(
                  '$_year',
                  textAlign: TextAlign.center,
                  style: text.titleLarge?.copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
                ),
              ),
              IconButton(
                tooltip: 'Tahun berikutnya',
                onPressed: () => _changeYear(1),
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
        ),
        Expanded(
          child: FutureBuilder<HolidayResult>(
            future: _future,
            builder: (context, snap) {
              if (snap.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator(strokeWidth: 2));
              }
              if (snap.hasError) {
                return Center(
                  child: EmptyState(
                    icon: Icons.cloud_off_outlined,
                    title: 'Data libur belum bisa dimuat',
                    message: '${snap.error}',
                    actionLabel: 'Coba lagi',
                    onAction: _retry,
                  ),
                );
              }
              final result = snap.data!;
              if (result.holidays.isEmpty) {
                return const Center(
                  child: EmptyState(
                    icon: Icons.event_busy_outlined,
                    title: 'Belum ada data',
                    message: 'Daftar libur tahun ini belum diterbitkan.',
                  ),
                );
              }
              return _HolidayList(result: result, onRefresh: () async => _retry());
            },
          ),
        ),
      ],
    );
  }
}

class _HolidayList extends StatelessWidget {
  const _HolidayList({required this.result, required this.onRefresh});

  final HolidayResult result;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final byMonth = <int, List<Holiday>>{};
    for (final h in result.holidays) {
      byMonth.putIfAbsent(h.date.month, () => []).add(h);
    }
    final official = result.holidays.where((h) => !h.isCollectiveLeave).length;

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(Gap.page, 0, Gap.page, Gap.section),
        children: [
          Text(
            '$official hari libur  ·  ${result.holidays.length - official} cuti bersama',
            style: text.bodySmall?.copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
            textAlign: TextAlign.center,
          ),
          if (result.fromCache) ...[
            const SizedBox(height: Gap.md),
            InlineNotice(
              icon: Icons.cloud_off_outlined,
              message: 'Menampilkan data tersimpan. ${result.note ?? ''}',
            ),
          ],
          for (final entry in byMonth.entries) ...[
            Padding(
              padding: const EdgeInsets.only(top: Gap.xxl, bottom: Gap.sm),
              child: Text(DateHelper.monthYear(entry.value.first.date), style: text.titleSmall),
            ),
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  for (var i = 0; i < entry.value.length; i++) ...[
                    if (i > 0) const Divider(indent: Gap.lg, endIndent: Gap.lg),
                    _HolidayRow(holiday: entry.value[i]),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _HolidayRow extends StatelessWidget {
  const _HolidayRow({required this.holiday});

  final Holiday holiday;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final p = context.palette;
    final days = holiday.daysFromToday;
    final past = days < 0;

    // Job 7: tapping a holiday opens it in the browser (ACTION_VIEW).
    return InkWell(
      onTap: () => _open(context),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Gap.lg, vertical: Gap.md),
        child: Row(
          children: [
            SizedBox(
              width: 36,
              child: Text(
                '${holiday.date.day}',
                style: text.titleMedium?.copyWith(
                  color: past ? p.textMuted : p.textPrimary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
            const SizedBox(width: Gap.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    holiday.name,
                    style: text.bodyLarge?.copyWith(color: past ? p.textMuted : p.textPrimary),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${DateHelper.dayName(holiday.date.weekday)}${holiday.isCollectiveLeave ? '  ·  Cuti bersama' : ''}',
                    style: text.bodySmall,
                  ),
                ],
              ),
            ),
            if (!past)
              Text(
                days == 0 ? 'Hari ini' : '$days hari',
                style: text.labelSmall?.copyWith(
                  color: days <= 14 ? AppColors.holiday : p.textMuted,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            const SizedBox(width: Gap.sm),
            Icon(Icons.open_in_new, size: 16, color: p.textMuted),
          ],
        ),
      ),
    );
  }

  Future<void> _open(BuildContext context) async {
    final opened = await IntentService.openHoliday(holiday);
    if (!opened && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tidak ada aplikasi untuk membuka tautan ini')),
      );
    }
  }
}
