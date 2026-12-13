import 'package:flutter/material.dart';

import 'kandly_theme.dart';

class AppTheme {
  static const fontDisplay = 'Fraunces';
  static const fontBody = 'Inter';
  static const fontMono = 'JetBrainsMono';

  static TextStyle displayHero(BuildContext context) => TextStyle(
        fontFamily: fontDisplay,
        fontSize: 49,
        height: 1.08,
        letterSpacing: -1.5,
        fontWeight: FontWeight.w600,
        color: context.kandly.inkPrimary,
      );

  static TextStyle labelMeta(BuildContext context, {Color? color}) => TextStyle(
        fontFamily: fontMono,
        fontSize: 12,
        height: 1.35,
        letterSpacing: 0.6,
        fontWeight: FontWeight.w500,
        fontFeatures: const [FontFeature.tabularFigures()],
        color: color ?? context.kandly.inkMuted,
      );

  static TextStyle microMeta(BuildContext context, {Color? color}) => TextStyle(
        fontFamily: fontMono,
        fontSize: 11,
        height: 1.30,
        letterSpacing: 0.9,
        fontWeight: FontWeight.w600,
        fontFeatures: const [FontFeature.tabularFigures()],
        color: color ?? context.kandly.inkMuted,
      );

  static ThemeData light() => _build(KandlyTheme.light, Brightness.light);
  static ThemeData dark() => _build(KandlyTheme.dark, Brightness.dark);

  static ThemeData _build(KandlyTheme k, Brightness brightness) {
    final scheme = ColorScheme.fromSeed(
      seedColor: k.accentCta,
      brightness: brightness,
      primary: k.accentCta,
      onPrimary: k.onAccent,
      secondary: k.secondary,
      onSecondary: k.onSecondary,
      surface: k.surface,
      onSurface: k.inkPrimary,
      surfaceContainerLow: k.surfaceRaised,
      surfaceContainerHighest: k.surfaceSunken,
      secondaryContainer: k.accentSoft,
      onSecondaryContainer: k.inkPrimary,
      error: k.danger,
      onError: k.onAccent,
      errorContainer: k.dangerSoft,
      outline: k.borderStrong,
      outlineVariant: k.borderSubtle,
    );

    final textTheme = TextTheme(
      displayLarge: TextStyle(
        fontFamily: fontDisplay,
        fontSize: 39,
        height: 1.12,
        letterSpacing: -1.0,
        fontWeight: FontWeight.w600,
        color: k.inkPrimary,
      ),
      headlineLarge: TextStyle(
        fontFamily: fontDisplay,
        fontSize: 31,
        height: 1.18,
        letterSpacing: -0.6,
        fontWeight: FontWeight.w600,
        color: k.inkPrimary,
      ),
      headlineMedium: TextStyle(
        fontFamily: fontDisplay,
        fontSize: 25,
        height: 1.22,
        letterSpacing: -0.3,
        fontWeight: FontWeight.w600,
        color: k.inkPrimary,
      ),
      headlineSmall: TextStyle(
        fontFamily: fontDisplay,
        fontSize: 22,
        height: 1.24,
        letterSpacing: -0.2,
        fontWeight: FontWeight.w600,
        color: k.inkPrimary,
      ),
      titleLarge: TextStyle(
        fontFamily: fontDisplay,
        fontSize: 20,
        height: 1.28,
        letterSpacing: -0.1,
        fontWeight: FontWeight.w600,
        color: k.inkPrimary,
      ),
      titleMedium: TextStyle(
        fontFamily: fontBody,
        fontSize: 16,
        height: 1.45,
        fontWeight: FontWeight.w600,
        color: k.inkPrimary,
      ),
      titleSmall: TextStyle(
        fontFamily: fontBody,
        fontSize: 14,
        height: 1.4,
        fontWeight: FontWeight.w600,
        color: k.inkSecondary,
      ),
      bodyLarge: TextStyle(
        fontFamily: fontBody,
        fontSize: 16,
        height: 1.60,
        fontWeight: FontWeight.w400,
        color: k.inkPrimary,
      ),
      bodyMedium: TextStyle(
        fontFamily: fontBody,
        fontSize: 14,
        height: 1.52,
        fontWeight: FontWeight.w400,
        color: k.inkSecondary,
      ),
      bodySmall: TextStyle(
        fontFamily: fontBody,
        fontSize: 12.5,
        height: 1.45,
        fontWeight: FontWeight.w400,
        color: k.inkMuted,
      ),
      labelLarge: TextStyle(
        fontFamily: fontBody,
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: k.inkPrimary,
      ),
      labelMedium: TextStyle(
        fontFamily: fontMono,
        fontSize: 12,
        letterSpacing: 0.5,
        fontWeight: FontWeight.w500,
        color: k.inkMuted,
      ),
      labelSmall: TextStyle(
        fontFamily: fontMono,
        fontSize: 11,
        letterSpacing: 0.8,
        fontWeight: FontWeight.w600,
        color: k.inkMuted,
      ),
    );

    final pillShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(999),
    );

    return ThemeData(
      useMaterial3: true,
      fontFamily: fontBody,
      colorScheme: scheme,
      scaffoldBackgroundColor: k.surface,
      textTheme: textTheme,
      extensions: [k],
      appBarTheme: AppBarTheme(
        backgroundColor: k.surface,
        foregroundColor: k.inkPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: textTheme.titleLarge,
      ),
      cardTheme: CardThemeData(
        color: k.surfaceRaised,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: k.borderSubtle),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: k.borderSubtle,
        thickness: 1,
        space: 1,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: k.accentCta,
          foregroundColor: k.onAccent,
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
          shape: pillShape,
          textStyle: const TextStyle(
            fontFamily: fontBody,
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: k.inkPrimary,
          minimumSize: const Size(44, 44),
          side: BorderSide(color: k.borderStrong),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          shape: pillShape,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: k.accentInk,
          minimumSize: const Size(44, 44),
          shape: pillShape,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: k.surfaceSunken,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: BorderSide(color: k.borderSubtle),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: BorderSide(color: k.borderSubtle),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: BorderSide(color: k.accent, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: k.surface,
        indicatorColor: k.surfaceTinted,
        selectedIconTheme: IconThemeData(color: k.accentInk, size: 22),
        unselectedIconTheme: IconThemeData(color: k.inkMuted, size: 22),
        selectedLabelTextStyle: textTheme.labelMedium?.copyWith(color: k.accentInk),
        unselectedLabelTextStyle: textTheme.labelMedium,
      ),
    );
  }
}
