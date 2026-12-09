import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';
import 'app_spacing.dart';

/// Builds the light and dark themes from the palette.
/// Weights stay at 400, 500 and 600; hierarchy comes from size and colour.
class AppTheme {
  AppTheme._();

  static ThemeData light() => _build(AppPalette.light, Brightness.light);
  static ThemeData dark() => _build(AppPalette.dark, Brightness.dark);

  static ThemeData _build(AppPalette p, Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final scheme = ColorScheme(
      brightness: brightness,
      primary: p.accent,
      onPrimary: isDark ? AppColors.pageDark : Colors.white,
      primaryContainer: p.accentSoft,
      onPrimaryContainer: p.textPrimary,
      secondary: p.textSecondary,
      onSecondary: p.card,
      error: AppColors.danger,
      onError: Colors.white,
      surface: p.card,
      onSurface: p.textPrimary,
      onSurfaceVariant: p.textSecondary,
      surfaceContainerHighest: p.raised,
      surfaceContainerHigh: p.raised,
      surfaceContainer: p.card,
      surfaceContainerLow: p.card,
      surfaceContainerLowest: p.page,
      outline: p.hairline,
      outlineVariant: p.hairline,
    );

    final base = GoogleFonts.figtreeTextTheme();
    TextStyle s(double size, double height, FontWeight w, Color c) =>
        base.bodyMedium!.copyWith(
          fontSize: size,
          height: height / size,
          fontWeight: w,
          color: c,
          letterSpacing: 0,
        );

    final text = TextTheme(
      headlineMedium: s(28, 32, FontWeight.w500, p.textPrimary),
      headlineSmall: s(24, 30, FontWeight.w500, p.textPrimary),
      titleLarge: s(20, 26, FontWeight.w500, p.textPrimary),
      titleMedium: s(16, 22, FontWeight.w500, p.textPrimary),
      titleSmall: s(15, 20, FontWeight.w500, p.textPrimary),
      bodyLarge: s(15, 22, FontWeight.w400, p.textPrimary),
      bodyMedium: s(14, 20, FontWeight.w400, p.textSecondary),
      bodySmall: s(13, 18, FontWeight.w400, p.textMuted),
      labelLarge: s(14, 20, FontWeight.w500, p.textPrimary),
      labelMedium: s(13, 16, FontWeight.w500, p.textSecondary),
      labelSmall: s(12, 16, FontWeight.w500, p.textMuted),
    );

    final controlShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(Radii.control),
    );
    final hairlineSide = BorderSide(color: p.hairline);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: p.page,
      textTheme: text,
      extensions: [p],
      splashFactory: InkSparkle.splashFactory,
      appBarTheme: AppBarTheme(
        backgroundColor: p.page,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: text.titleMedium,
        iconTheme: IconThemeData(color: p.textSecondary, size: 22),
      ),
      iconTheme: IconThemeData(color: p.textSecondary, size: 20),
      dividerTheme: DividerThemeData(color: p.hairline, thickness: 1, space: 1),
      cardTheme: CardThemeData(
        color: p.card,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.card),
          side: hairlineSide,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(48),
          shape: controlShape,
          textStyle: text.labelLarge,
          backgroundColor: p.accent,
          foregroundColor: scheme.onPrimary,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(48),
          shape: controlShape,
          side: BorderSide(color: p.textPrimary.withValues(alpha: 0.14)),
          foregroundColor: p.textPrimary,
          backgroundColor: p.raised.withValues(alpha: 0.4),
          textStyle: text.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: p.accent,
          shape: controlShape,
          textStyle: text.labelLarge,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.card,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: Gap.lg,
          vertical: 14,
        ),
        hintStyle: text.bodyMedium?.copyWith(color: p.textMuted),
        labelStyle: text.bodyMedium,
        floatingLabelStyle: text.labelMedium?.copyWith(color: p.accent),
        prefixIconColor: p.textMuted,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Radii.control),
          borderSide: BorderSide(color: p.textPrimary.withValues(alpha: 0.14)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Radii.control),
          borderSide: BorderSide(color: p.textPrimary.withValues(alpha: 0.14)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Radii.control),
          borderSide: BorderSide(color: p.accent, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Radii.control),
          borderSide: const BorderSide(color: AppColors.danger),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: p.card,
        selectedColor: p.accentSoft,
        side: hairlineSide,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.control),
        ),
        labelStyle: text.labelMedium,
        showCheckmark: false,
        padding: const EdgeInsets.symmetric(horizontal: Gap.sm, vertical: 6),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: p.card,
        surfaceTintColor: Colors.transparent,
        indicatorColor: p.accentSoft,
        height: 64,
        elevation: 0,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => text.labelSmall!.copyWith(
            color: states.contains(WidgetState.selected)
                ? p.textPrimary
                : p.textMuted,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            size: 22,
            color: states.contains(WidgetState.selected)
                ? p.accent
                : p.textMuted,
          ),
        ),
      ),
      drawerTheme: DrawerThemeData(
        backgroundColor: p.page,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.card,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.sheet)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.card,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.sheet),
        ),
        titleTextStyle: text.titleMedium,
        contentTextStyle: text.bodyMedium,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: isDark ? p.raised : AppColors.textPrimary,
        contentTextStyle: text.bodyMedium?.copyWith(
          color: isDark ? p.textPrimary : AppColors.page,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.control),
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
        side: BorderSide(color: p.textMuted, width: 1.5),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: p.accent,
        foregroundColor: scheme.onPrimary,
        elevation: 0,
        focusElevation: 0,
        hoverElevation: 0,
        highlightElevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.card),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          selectedBackgroundColor: p.accentSoft,
          selectedForegroundColor: p.textPrimary,
          foregroundColor: p.textSecondary,
          side: BorderSide(color: p.textPrimary.withValues(alpha: 0.14)),
          shape: controlShape,
          textStyle: text.labelMedium,
        ),
      ),
    );
  }
}
