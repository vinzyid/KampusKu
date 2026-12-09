import 'package:flutter/material.dart';

import '../core/theme/app_spacing.dart';

/// App logo next to the wordmark.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 40, this.showName = true});

  final double size;
  final bool showName;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(size * 0.22),
          child: Image.asset('assets/images/logo.png', width: size, height: size),
        ),
        if (showName) ...[
          const SizedBox(width: Gap.md),
          Text(
            'KampusKu',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600),
          ),
        ],
      ],
    );
  }
}
