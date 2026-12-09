import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_spacing.dart';
import '../models/task.dart';
import 'status_dot.dart';

/// One task row: checkbox, title, course, and the deadline on the right.
class TaskTile extends StatelessWidget {
  const TaskTile({
    super.key,
    required this.task,
    required this.onToggle,
    this.onTap,
    this.courseColor,
  });

  final Task task;
  final VoidCallback onToggle;
  final VoidCallback? onTap;
  final Color? courseColor;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final text = Theme.of(context).textTheme;
    final deadlineColor = task.isDone
        ? p.textMuted
        : task.isOverdue
            ? AppColors.danger
            : task.deadline.difference(DateTime.now()).inHours < 48
                ? AppColors.warning
                : p.textSecondary;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Gap.md, vertical: Gap.md),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 32,
              height: 24,
              child: Checkbox(
                value: task.isDone,
                onChanged: (_) => onToggle(),
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                visualDensity: VisualDensity.compact,
              ),
            ),
            const SizedBox(width: Gap.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    task.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w500,
                      color: task.isDone ? p.textMuted : p.textPrimary,
                      decoration: task.isDone ? TextDecoration.lineThrough : null,
                      decorationColor: p.textMuted,
                    ),
                  ),
                  const SizedBox(height: Gap.xs),
                  Row(
                    children: [
                      if (task.courseName.isNotEmpty) ...[
                        StatusDot(color: courseColor ?? p.textMuted, size: 6),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            task.courseName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: text.bodySmall,
                          ),
                        ),
                      ],
                      if (task.steps.isNotEmpty) ...[
                        Text('  ·  ', style: text.bodySmall),
                        Text(
                          '${task.doneSteps}/${task.steps.length} langkah',
                          style: text.bodySmall?.copyWith(
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: Gap.md),
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                task.isDone ? 'Selesai' : task.deadlineLabel,
                style: text.labelSmall?.copyWith(
                  color: deadlineColor,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
