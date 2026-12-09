import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_spacing.dart';
import '../models/course.dart';

/// A class meeting with a time column on the left, like a planner page.
class CourseTile extends StatelessWidget {
  const CourseTile({super.key, required this.course, this.onTap, this.isNow = false});

  final Course course;
  final VoidCallback? onTap;
  final bool isNow;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final text = Theme.of(context).textTheme;
    final tabular = const [FontFeature.tabularFigures()];

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Gap.lg, vertical: Gap.md),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                width: 48,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(course.startTime,
                        style: text.labelLarge?.copyWith(fontFeatures: tabular)),
                    const SizedBox(height: 2),
                    Text(course.endTime,
                        style: text.bodySmall?.copyWith(fontFeatures: tabular)),
                  ],
                ),
              ),
              const SizedBox(width: Gap.md),
              Container(
                width: 3,
                decoration: BoxDecoration(
                  color: AppColors.courseTone(course.colorIndex),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: Gap.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            course.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: text.bodyLarge?.copyWith(fontWeight: FontWeight.w500, color: p.textPrimary),
                          ),
                        ),
                        if (isNow) ...[
                          const SizedBox(width: Gap.sm),
                          Text('Berlangsung',
                              style: text.labelSmall?.copyWith(color: p.accent)),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      [course.room, course.lecturer].where((s) => s.isNotEmpty).join('  ·  '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
