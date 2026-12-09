import 'package:flutter/material.dart';

/// Warm paper neutrals with one moss-green accent.
/// Colour lives in the accent, course dots and status, never on surfaces.
class AppColors {
  AppColors._();

  // Light
  static const page = Color(0xFFF7F4EE);
  static const card = Color(0xFFFDFBF7);
  static const raised = Color(0xFFEFE9DF);
  static const textPrimary = Color(0xFF1F1B16);
  static const textSecondary = Color(0xFF5E554A);
  static const textMuted = Color(0xFF7B7266);
  static const hairline = Color(0x141F1B16); // 8% of text

  // Dark
  static const pageDark = Color(0xFF161513);
  static const cardDark = Color(0xFF1C1A18);
  static const raisedDark = Color(0xFF262421);
  static const textPrimaryDark = Color(0xFFEFE9DE);
  static const textSecondaryDark = Color(0xFFAAA398);
  static const textMutedDark = Color(0xFF8A847A);
  static const hairlineDark = Color(0x14EFE9DE);

  // Accent and status
  static const accent = Color(0xFF2F6B4F);
  static const accentDark = Color(0xFF7FB89A);
  static const accentSoft = Color(0xFFE3ECE5);
  static const accentSoftDark = Color(0xFF223229);
  static const danger = Color(0xFFC0392B);
  static const warning = Color(0xFFB7791F);
  static const holiday = Color(0xFFB5543C);

  /// Muted tones used only as small dots that tell courses apart.
  static const courseTones = <Color>[
    Color(0xFF2F6B4F), // moss
    Color(0xFF3B5B8C), // ink blue
    Color(0xFFB5543C), // clay
    Color(0xFFB7791F), // ochre
    Color(0xFF7A4E7E), // plum
    Color(0xFF2F7A7A), // teal
    Color(0xFF5E6B78), // slate
  ];

  static Color courseTone(int index) =>
      courseTones[index.abs() % courseTones.length];
}

/// Text and surface roles that change with the theme.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.page,
    required this.card,
    required this.raised,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.hairline,
    required this.accent,
    required this.accentSoft,
  });

  final Color page;
  final Color card;
  final Color raised;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color hairline;
  final Color accent;
  final Color accentSoft;

  static const light = AppPalette(
    page: AppColors.page,
    card: AppColors.card,
    raised: AppColors.raised,
    textPrimary: AppColors.textPrimary,
    textSecondary: AppColors.textSecondary,
    textMuted: AppColors.textMuted,
    hairline: AppColors.hairline,
    accent: AppColors.accent,
    accentSoft: AppColors.accentSoft,
  );

  static const dark = AppPalette(
    page: AppColors.pageDark,
    card: AppColors.cardDark,
    raised: AppColors.raisedDark,
    textPrimary: AppColors.textPrimaryDark,
    textSecondary: AppColors.textSecondaryDark,
    textMuted: AppColors.textMutedDark,
    hairline: AppColors.hairlineDark,
    accent: AppColors.accentDark,
    accentSoft: AppColors.accentSoftDark,
  );

  @override
  AppPalette copyWith({Color? page, Color? card}) => this;

  @override
  AppPalette lerp(ThemeExtension<AppPalette>? other, double t) {
    if (other is! AppPalette) return this;
    return AppPalette(
      page: Color.lerp(page, other.page, t)!,
      card: Color.lerp(card, other.card, t)!,
      raised: Color.lerp(raised, other.raised, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      hairline: Color.lerp(hairline, other.hairline, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      accentSoft: Color.lerp(accentSoft, other.accentSoft, t)!,
    );
  }
}

extension AppPaletteX on BuildContext {
  AppPalette get palette => Theme.of(this).extension<AppPalette>()!;
}
