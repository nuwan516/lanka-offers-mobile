import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';
import 'app_spacing.dart';
import 'app_text_styles.dart';

abstract final class AppTheme {
  static ThemeData get lightTheme => light();
  static ThemeData get darkTheme => dark();

  static ThemeData dark() => _build(
    brightness: Brightness.dark,
    bg: AppColors.dBackground,
    surface: AppColors.dSurface,
    surfaceHigh: AppColors.dSurfaceHigh,
    border: AppColors.dBorder,
    text: AppColors.dTextPrimary,
    textSecondary: AppColors.dTextSecondary,
  );

  static ThemeData light() => _build(
    brightness: Brightness.light,
    bg: AppColors.lBackground,
    surface: AppColors.lSurface,
    surfaceHigh: AppColors.lSurfaceHigh,
    border: AppColors.lBorder,
    text: AppColors.lTextPrimary,
    textSecondary: AppColors.lTextSecondary,
  );

  static ThemeData _build({
    required Brightness brightness,
    required Color bg,
    required Color surface,
    required Color surfaceHigh,
    required Color border,
    required Color text,
    required Color textSecondary,
  }) {
    final isDark = brightness == Brightness.dark;
    final scheme = ColorScheme(
      brightness: brightness,
      primary: isDark ? AppColors.brandRedLight : AppColors.brandRed,
      onPrimary: Colors.white,
      secondary: AppColors.brandYellow,
      onSecondary: AppColors.onYellow,
      error: AppColors.negative,
      onError: Colors.white,
      surface: surface,
      onSurface: text,
      surfaceContainerHighest: surfaceHigh,
      outline: border,
    );

    final base =
        isDark
            ? ThemeData.dark(useMaterial3: true)
            : ThemeData.light(useMaterial3: true);

    final textTheme = GoogleFonts.schibstedGroteskTextTheme(
      base.textTheme,
    ).copyWith(
      displayLarge: GoogleFonts.schibstedGrotesk(
        fontSize: 40,
        fontWeight: FontWeight.w700,
        letterSpacing: -1.0,
        color: text,
      ).copyWith(fontFamilyFallback: AppTextStyles.fontFallback),
      headlineMedium: GoogleFonts.schibstedGrotesk(
        fontSize: 28,
        fontWeight: FontWeight.w700,
        color: text,
      ).copyWith(fontFamilyFallback: AppTextStyles.fontFallback),
      headlineSmall: GoogleFonts.schibstedGrotesk(
        fontSize: 24,
        fontWeight: FontWeight.w700,
        color: text,
      ).copyWith(fontFamilyFallback: AppTextStyles.fontFallback),
      titleLarge: GoogleFonts.schibstedGrotesk(
        fontSize: 20,
        fontWeight: FontWeight.w600,
        color: text,
      ).copyWith(fontFamilyFallback: AppTextStyles.fontFallback),
      titleMedium: GoogleFonts.schibstedGrotesk(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: text,
      ).copyWith(fontFamilyFallback: AppTextStyles.fontFallback),
      titleSmall: GoogleFonts.schibstedGrotesk(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: text,
      ).copyWith(fontFamilyFallback: AppTextStyles.fontFallback),
      bodyLarge: GoogleFonts.schibstedGrotesk(
        fontSize: 16,
        height: 1.5,
        color: text,
      ).copyWith(fontFamilyFallback: AppTextStyles.fontFallback),
      bodyMedium: GoogleFonts.schibstedGrotesk(
        fontSize: 14,
        height: 1.5,
        color: textSecondary,
      ).copyWith(fontFamilyFallback: AppTextStyles.fontFallback),
      bodySmall: GoogleFonts.schibstedGrotesk(
        fontSize: 12,
        height: 1.45,
        color: textSecondary,
      ).copyWith(fontFamilyFallback: AppTextStyles.fontFallback),
      labelLarge: GoogleFonts.schibstedGrotesk(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        height: 1.4,
        color: text,
      ).copyWith(fontFamilyFallback: AppTextStyles.fontFallback),
      labelSmall: GoogleFonts.schibstedGrotesk(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        height: 1.4,
        color: textSecondary,
      ).copyWith(fontFamilyFallback: AppTextStyles.fontFallback),
    );

    return base.copyWith(
      colorScheme: scheme,
      scaffoldBackgroundColor: bg,
      textTheme: textTheme,
      splashFactory: NoSplash.splashFactory,
      dividerColor: border,
      appBarTheme: AppBarTheme(
        backgroundColor: bg.withValues(alpha: 0.95),
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge,
        iconTheme: IconThemeData(color: text),
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.lg),
          side: BorderSide(color: border, width: 1),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.accent,
          foregroundColor: AppColors.onAccent,
          elevation: 0,
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(Radii.md),
          ),
          textStyle: textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.brandRed,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(Radii.md),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: text,
          side: BorderSide(color: border),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(Radii.md),
          ),
          textStyle: textTheme.titleMedium,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.brandRed,
          textStyle: textTheme.labelLarge,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Radii.md),
          borderSide: BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Radii.md),
          borderSide: BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Radii.md),
          borderSide: const BorderSide(color: AppColors.brandRed, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Radii.md),
          borderSide: const BorderSide(color: AppColors.negative),
        ),
        hintStyle: textTheme.bodyMedium,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: surface,
        modalBackgroundColor: surface,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.xl)),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        height: 62,
        // The filled red icon and label mark the open tab; no pill behind it.
        indicatorColor: Colors.transparent,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontSize: 12,
            fontWeight:
                states.contains(WidgetState.selected)
                    ? FontWeight.w700
                    : FontWeight.w500,
            color:
                states.contains(WidgetState.selected)
                    ? (isDark ? AppColors.brandRedLight : AppColors.brandRed)
                    : textSecondary,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color:
                states.contains(WidgetState.selected)
                    ? (isDark ? AppColors.brandRedLight : AppColors.brandRed)
                    : textSecondary,
            size: 24,
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: surface,
        selectedColor: AppColors.brandRedSoft,
        checkmarkColor: AppColors.brandRed,
        side: BorderSide(color: border, width: 0.8),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.chip),
        ),
        labelStyle: textTheme.labelLarge?.copyWith(fontSize: 13),
        secondaryLabelStyle: textTheme.labelLarge?.copyWith(
          fontSize: 13,
          color: AppColors.brandRed,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: surfaceHigh,
        actionTextColor: isDark ? AppColors.brandRedLight : AppColors.brandRed,
        contentTextStyle: textTheme.bodyLarge,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.md),
        ),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: CupertinoPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        },
      ),
    );
  }
}
