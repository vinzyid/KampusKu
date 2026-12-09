import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/date_helper.dart';
import '../../core/utils/validators.dart';
import '../../models/course.dart';
import '../../providers/schedule_provider.dart';
import '../../services/intent_service.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/loading_button.dart';

/// Add or edit a course. Pops with the saved [Course] or 'deleted'.
class CourseFormScreen extends StatefulWidget {
  const CourseFormScreen({super.key, this.initial});

  final Course? initial;

  @override
  State<CourseFormScreen> createState() => _CourseFormScreenState();
}

class _CourseFormScreenState extends State<CourseFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _lecturer;
  late final TextEditingController _room;
  late int _day;
  late TimeOfDay _start;
  late TimeOfDay _end;
  late int _credits;
  late int _color;
  bool _saving = false;

  bool get _isEdit => widget.initial != null;

  @override
  void initState() {
    super.initState();
    final c = widget.initial;
    _name = TextEditingController(text: c?.name);
    _lecturer = TextEditingController(text: c?.lecturer);
    _room = TextEditingController(text: c?.room);
    _day = c?.day ?? DateTime.now().weekday.clamp(1, 6);
    _start = _parse(c?.startTime ?? '07:30');
    _end = _parse(c?.endTime ?? '09:10');
    _credits = c?.credits ?? 2;
    _color = c?.colorIndex ?? context.read<ScheduleProvider>().courses.length % AppColors.courseTones.length;
  }

  @override
  void dispose() {
    _name.dispose();
    _lecturer.dispose();
    _room.dispose();
    super.dispose();
  }

  TimeOfDay _parse(String hhmm) {
    final minutes = DateHelper.minutesOf(hhmm);
    return TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60);
  }

  String _fmt(TimeOfDay t) => DateHelper.formatTime(t.hour, t.minute);

  Future<void> _pickTime(bool isStart) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: isStart ? _start : _end,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (picked == null) return;
    setState(() => isStart ? _start = picked : _end = picked);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_end.hour * 60 + _end.minute <= _start.hour * 60 + _start.minute) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Jam selesai harus setelah jam mulai')),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      final course = Course(
        id: widget.initial?.id ?? '',
        name: _name.text.trim(),
        lecturer: _lecturer.text.trim(),
        room: _room.text.trim(),
        day: _day,
        startTime: _fmt(_start),
        endTime: _fmt(_end),
        credits: _credits,
        colorIndex: _color,
      );
      final saved = await context.read<ScheduleProvider>().save(course);
      if (mounted) Navigator.pop(context, saved);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal menyimpan: $e')));
    }
  }

  Future<void> _openMap() async {
    final opened = await IntentService.openMap(IntentService.campus);
    if (!opened && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tidak ada aplikasi peta atau browser')),
      );
    }
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus mata kuliah?'),
        content: Text('${widget.initial!.name} akan hilang dari jadwal. Tugas yang terkait tetap ada.'),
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
    await context.read<ScheduleProvider>().delete(widget.initial!.id);
    if (mounted) Navigator.pop(context, 'deleted');
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    const gap = SizedBox(height: Gap.lg);

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? 'Ubah mata kuliah' : 'Mata kuliah baru'),
        actions: [
          IconButton(
            tooltip: 'Lokasi kampus di peta',
            icon: const Icon(Icons.map_outlined),
            onPressed: _openMap,
          ),
          if (_isEdit)
            IconButton(tooltip: 'Hapus', icon: const Icon(Icons.delete_outline), onPressed: _delete),
        ],
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(Gap.page, Gap.sm, Gap.page, Gap.xxl),
            children: [
              AppTextField(
                label: 'Nama mata kuliah',
                controller: _name,
                hint: 'Pemrograman Mobile',
                validator: (v) => Validators.required(v, field: 'Nama mata kuliah'),
              ),
              gap,
              AppTextField(label: 'Dosen', controller: _lecturer, hint: 'Opsional'),
              gap,
              Row(
                children: [
                  Expanded(child: AppTextField(label: 'Ruang', controller: _room, hint: 'Lab 3')),
                  const SizedBox(width: Gap.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('SKS', style: text.labelMedium),
                        const SizedBox(height: Gap.sm - 2),
                        DropdownButtonFormField<int>(
                          initialValue: _credits,
                          items: [for (var i = 1; i <= 6; i++) DropdownMenuItem(value: i, child: Text('$i SKS'))],
                          onChanged: (v) => setState(() => _credits = v ?? 2),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              gap,
              Text('Hari', style: text.labelMedium),
              const SizedBox(height: Gap.sm),
              Wrap(
                spacing: Gap.sm,
                runSpacing: Gap.sm,
                children: [
                  for (var d = 1; d <= 7; d++)
                    ChoiceChip(
                      label: Text(DateHelper.dayName(d)),
                      selected: _day == d,
                      onSelected: (_) => setState(() => _day = d),
                    ),
                ],
              ),
              gap,
              Row(
                children: [
                  Expanded(child: _TimeField(label: 'Mulai', value: _fmt(_start), onTap: () => _pickTime(true))),
                  const SizedBox(width: Gap.md),
                  Expanded(child: _TimeField(label: 'Selesai', value: _fmt(_end), onTap: () => _pickTime(false))),
                ],
              ),
              gap,
              Text('Penanda warna', style: text.labelMedium),
              const SizedBox(height: Gap.sm),
              Wrap(
                spacing: Gap.md,
                children: [
                  for (var i = 0; i < AppColors.courseTones.length; i++)
                    GestureDetector(
                      onTap: () => setState(() => _color = i),
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: AppColors.courseTones[i],
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: _color == i ? context.palette.textPrimary : Colors.transparent,
                            width: 2,
                          ),
                        ),
                        child: _color == i ? const Icon(Icons.check, size: 16, color: Colors.white) : null,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: Gap.section),
              LoadingButton(label: 'Simpan', loading: _saving, onPressed: _save),
            ],
          ),
        ),
      ),
    );
  }
}

class _TimeField extends StatelessWidget {
  const _TimeField({required this.label, required this.value, required this.onTap});

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: text.labelMedium),
        const SizedBox(height: Gap.sm - 2),
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(Radii.control),
          child: InputDecorator(
            decoration: const InputDecoration(prefixIcon: Icon(Icons.schedule_outlined, size: 20)),
            child: Text(value, style: text.bodyLarge?.copyWith(fontFeatures: const [FontFeature.tabularFigures()])),
          ),
        ),
      ],
    );
  }
}
