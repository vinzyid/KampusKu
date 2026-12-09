import 'package:flutter/material.dart';

import '../core/theme/app_spacing.dart';
import '../core/theme/app_theme.dart';

/// Shown instead of the app when Firebase is not configured yet.
class SetupErrorApp extends StatelessWidget {
  const SetupErrorApp({super.key, required this.error});

  final String error;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(Gap.xxl),
            child: Builder(builder: (context) {
              final text = Theme.of(context).textTheme;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Firebase belum terhubung', style: text.titleLarge),
                  const SizedBox(height: Gap.sm),
                  Text(
                    'Jalankan flutterfire configure di folder proyek, lalu jalankan ulang aplikasi. '
                    'Langkah lengkapnya ada di README.',
                    style: text.bodyMedium,
                  ),
                  const SizedBox(height: Gap.lg),
                  Text(error, style: text.bodySmall),
                ],
              );
            }),
          ),
        ),
      ),
    );
  }
}
