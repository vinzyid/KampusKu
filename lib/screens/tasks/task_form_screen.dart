import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/utils/date_helper.dart';
import '../../core/utils/validators.dart';
import '../../models/task.dart';
import '../../providers/schedule_provider.dart';
import '../../providers/task_provider.dart';
import '../../routes.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/loading_button.dart';

/// Add or edit a task. Pops with the saved [Task].
class TaskFormScreen extends StatefulWidget {
  const TaskFormScreen({super.key, required this.args});

  final TaskFormArgs args;

  @override
  State<TaskFormScreen> createState() => _TaskFormScreenState();
}

class _TaskFormScreenState extends State<TaskFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _note;
  late DateTime _deadline;
  late TaskPriority _priority;
  String? _courseId;
  bool _saving = false;

  Task? get _initial => widget.args.task;

  @override
  void initState() {
    super.initState();
    final t = _initial;
    _title = TextEditingController(text: t?.title ?? widget.args.title);
    _note = TextEditingController(text: t?.note ?? widget.args.note);
    final tomorrow = DateTime.now().add(const Duration(days: 1));
    _deadline = t?.deadline ?? DateTime(tomorrow.year, tomorrow.month, tomorrow.day, 23, 59);
    _priority = t?.priority ?? TaskPriority.medium;
    _courseId = t?.courseId ?? widget.args.courseId;
  }

  @override
  void dispose() {
    _title.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _pickDeadline() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _deadline,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 365 * 2)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_deadline),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    setState(() {
      _deadline = DateTime(
        date.year,
        date.month,
        date.day,
        time?.hour ?? _deadline.hour,
        time?.minute ?? _deadline.minute,
      );
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final course = context.read<ScheduleProvider>().byId(_courseId);
    final base = _initial ?? Task(id: '', title: '', deadline: _deadline);
    final task = base.copyWith(
      title: _title.text.trim(),
      note: _note.text.trim(),
      deadline: _deadline,
      priority: _priority,
      courseId: course?.id,
      courseName: course?.name ?? '',
    );
    try {
      final saved = await context.read<TaskProvider>().save(task);
      if (mounted) Navigator.pop(context, saved);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal menyimpan: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final courses = context.watch<ScheduleProvider>().courses;
    const gap = SizedBox(height: Gap.lg);

    return Scaffold(
      appBar: AppBar(title: Text(_initial == null ? 'Tugas baru' : 'Ubah tugas')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(Gap.page, Gap.sm, Gap.page, Gap.xxl),
            children: [
              AppTextField(
                label: 'Judul tugas',
                controller: _title,
                hint: 'Laporan praktikum 5',
                validator: (v) => Validators.required(v, field: 'Judul'),
              ),
              gap,
              Text('Mata kuliah', style: text.labelMedium),
              const SizedBox(height: Gap.sm - 2),
              DropdownButtonFormField<String?>(
                initialValue: courses.any((c) => c.id == _courseId) ? _courseId : null,
                isExpanded: true,
                hint: const Text('Pilih mata kuliah'),
                items: [
                  const DropdownMenuItem<String?>(value: null, child: Text('Tanpa mata kuliah')),
                  for (final c in courses)
                    DropdownMenuItem<String?>(value: c.id, child: Text(c.name, overflow: TextOverflow.ellipsis)),
                ],
                onChanged: (v) => setState(() => _courseId = v),
              ),
              gap,
              Text('Tenggat', style: text.labelMedium),
              const SizedBox(height: Gap.sm - 2),
              InkWell(
                onTap: _pickDeadline,
                borderRadius: BorderRadius.circular(Radii.control),
                child: InputDecorator(
                  decoration: const InputDecoration(prefixIcon: Icon(Icons.event_outlined, size: 20)),
                  child: Text(
                    '${DateHelper.longDate(_deadline)}, ${DateHelper.formatTime(_deadline.hour, _deadline.minute)}',
                    style: text.bodyLarge?.copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
                  ),
                ),
              ),
              gap,
              Text('Prioritas', style: text.labelMedium),
              const SizedBox(height: Gap.sm),
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<TaskPriority>(
                  segments: [for (final p in TaskPriority.values) ButtonSegment(value: p, label: Text(p.label))],
                  selected: {_priority},
                  showSelectedIcon: false,
                  onSelectionChanged: (s) => setState(() => _priority = s.first),
                ),
              ),
              gap,
              AppTextField(
                label: 'Catatan',
                controller: _note,
                hint: 'Format pengumpulan, bab yang dibahas, dan lainnya',
                maxLines: 4,
                textInputAction: TextInputAction.newline,
                keyboardType: TextInputType.multiline,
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
