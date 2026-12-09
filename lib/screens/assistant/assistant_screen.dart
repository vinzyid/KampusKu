import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../models/chat_message.dart';
import '../../providers/assistant_provider.dart';
import '../../providers/schedule_provider.dart';
import '../../providers/task_provider.dart';

/// Chat with the study assistant. It sees the schedule, open tasks and holidays.
class AssistantScreen extends StatefulWidget {
  const AssistantScreen({super.key, this.initialPrompt});

  final String? initialPrompt;

  @override
  State<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends State<AssistantScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();

  static const _suggestions = [
    'Tugas mana yang sebaiknya kukerjakan dulu?',
    'Susun rencana belajar untuk 7 hari ke depan',
    'Kapan libur nasional terdekat dan bagaimana memanfaatkannya?',
    'Hari apa jadwalku paling longgar minggu ini?',
  ];

  @override
  void initState() {
    super.initState();
    final prompt = widget.initialPrompt;
    if (prompt != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _send(prompt));
    }
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _send(String text) async {
    if (text.trim().isEmpty) return;
    _input.clear();
    final future = context.read<AssistantProvider>().send(
          text,
          courses: context.read<ScheduleProvider>().courses,
          openTasks: context.read<TaskProvider>().openTasks,
        );
    _scrollToEnd();
    await future;
    _scrollToEnd();
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: const Cubic(0.22, 1, 0.36, 1),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final assistant = context.watch<AssistantProvider>();
    final messages = assistant.messages;
    final text = Theme.of(context).textTheme;
    final p = context.palette;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Asisten belajar'),
        actions: [
          if (messages.isNotEmpty)
            IconButton(tooltip: 'Percakapan baru', icon: const Icon(Icons.refresh), onPressed: assistant.clear),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: messages.isEmpty
                  ? ListView(
                      padding: const EdgeInsets.all(Gap.page),
                      children: [
                        Text('Tanya soal jadwal dan tugasmu', style: text.titleMedium),
                        const SizedBox(height: Gap.xs),
                        Text(
                          'Asisten membaca jadwal kuliah, tugas yang belum selesai, dan hari libur nasional. '
                          'Jawaban dibuat oleh AI, periksa lagi sebelum dipakai.',
                          style: text.bodyMedium,
                        ),
                        const SizedBox(height: Gap.xxl),
                        for (final s in _suggestions) ...[
                          OutlinedButton(
                            onPressed: () => _send(s),
                            style: OutlinedButton.styleFrom(
                              alignment: Alignment.centerLeft,
                              padding: const EdgeInsets.symmetric(horizontal: Gap.lg, vertical: Gap.md),
                            ),
                            child: Text(s, style: text.bodyLarge),
                          ),
                          const SizedBox(height: Gap.sm),
                        ],
                      ],
                    )
                  : ListView.builder(
                      controller: _scroll,
                      padding: const EdgeInsets.fromLTRB(Gap.page, Gap.lg, Gap.page, Gap.lg),
                      itemCount: messages.length + (assistant.thinking ? 1 : 0),
                      itemBuilder: (context, i) {
                        if (i == messages.length) return const _TypingRow();
                        return _Bubble(message: messages[i]);
                      },
                    ),
            ),
            Container(
              decoration: BoxDecoration(
                color: p.card,
                border: Border(top: BorderSide(color: p.hairline)),
              ),
              padding: const EdgeInsets.fromLTRB(Gap.lg, Gap.sm, Gap.sm, Gap.sm),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: TextField(
                      controller: _input,
                      minLines: 1,
                      maxLines: 4,
                      textInputAction: TextInputAction.send,
                      onSubmitted: _send,
                      decoration: const InputDecoration(
                        hintText: 'Tulis pertanyaan',
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        filled: false,
                        contentPadding: EdgeInsets.symmetric(vertical: Gap.md),
                      ),
                    ),
                  ),
                  IconButton.filled(
                    tooltip: 'Kirim',
                    onPressed: assistant.thinking ? null : () => _send(_input.text),
                    icon: const Icon(Icons.arrow_upward, size: 20),
                    style: IconButton.styleFrom(
                      backgroundColor: p.accent,
                      foregroundColor: Theme.of(context).colorScheme.onPrimary,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.control)),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.message});

  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final text = Theme.of(context).textTheme;
    final isUser = message.role == ChatRole.user;
    final maxWidth = MediaQuery.sizeOf(context).width * 0.82;

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(maxWidth: maxWidth),
        margin: const EdgeInsets.only(bottom: Gap.md),
        padding: const EdgeInsets.symmetric(horizontal: Gap.lg, vertical: Gap.md),
        decoration: BoxDecoration(
          color: isUser ? p.accentSoft : p.card,
          borderRadius: BorderRadius.circular(Radii.card),
          border: Border.all(color: message.isError ? AppColors.danger.withValues(alpha: 0.4) : p.hairline),
        ),
        child: SelectableText.rich(
          TextSpan(children: isUser ? [TextSpan(text: message.text)] : _lightMarkdown(message.text)),
          style: text.bodyLarge?.copyWith(color: message.isError ? AppColors.danger : p.textPrimary),
        ),
      ),
    );
  }
}

/// Models sometimes answer in Markdown. Keep the reply readable: headings
/// lose their #, "* " bullets become "- ", and **bold** is rendered as bold.
List<TextSpan> _lightMarkdown(String raw) {
  final cleaned = raw
      .split('\n')
      .map((line) => line
          .replaceFirst(RegExp(r'^\s*#{1,6}\s+'), '')
          .replaceFirst(RegExp(r'^(\s*)[*•]\s+'), r'$1- '))
      .join('\n');

  final spans = <TextSpan>[];
  final bold = RegExp(r'\*\*(.+?)\*\*', dotAll: true);
  var last = 0;
  for (final m in bold.allMatches(cleaned)) {
    if (m.start > last) spans.add(TextSpan(text: cleaned.substring(last, m.start)));
    spans.add(TextSpan(text: m.group(1), style: const TextStyle(fontWeight: FontWeight.w600)));
    last = m.end;
  }
  if (last < cleaned.length) spans.add(TextSpan(text: cleaned.substring(last)));
  return spans;
}

class _TypingRow extends StatelessWidget {
  const _TypingRow();

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: Gap.md),
      child: Row(
        children: [
          const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2)),
          const SizedBox(width: Gap.sm),
          Text('Asisten sedang menulis', style: text.bodySmall),
        ],
      ),
    );
  }
}
