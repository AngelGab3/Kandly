import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'kandly_theme.dart';

class AppTheme {
  static const fontDisplay = 'Fraunces';
  static const fontBody = 'Inter';
  static const fontMono = 'JetBrainsMono';

  /// Monospace style strictly for raw LaTeX, code, server URLs, and tabular figures.
  static TextStyle monoData(
    BuildContext context, {
    Color? color,
    double fontSize = 13,
  }) =>
      TextStyle(
        fontFamily: fontMono,
        fontSize: fontSize,
        height: 1.35,
        fontWeight: FontWeight.w500,
        fontFeatures: const [FontFeature.tabularFigures()],
        color: color ?? context.kandly.inkPrimary,
      );

  static TextStyle displayHero(BuildContext context) => TextStyle(
        fontFamily: fontDisplay,
        fontSize: 34,
        height: 1.15,
        letterSpacing: -0.6,
        fontWeight: FontWeight.w600,
        color: context.kandly.inkPrimary,
      );

  static TextStyle labelMeta(BuildContext context, {Color? color}) =>
      monoData(context, color: color ?? context.kandly.inkMuted, fontSize: 13);

  static TextStyle microMeta(BuildContext context, {Color? color}) =>
      monoData(context, color: color ?? context.kandly.inkMuted, fontSize: 12);

  static ThemeData light() => _build(KandlyTheme.light, Brightness.light);
  static ThemeData dark() => _build(KandlyTheme.dark, Brightness.dark);

  static ThemeData _build(KandlyTheme k, Brightness brightness) {
    final scheme = ColorScheme.fromSeed(
      seedColor: k.accentCta,
      brightness: brightness,
      primary: k.accentCta,
      onPrimary: k.onAccent,
      secondary: k.accentInk,
      onSecondary: k.onAccent,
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
      // Large Title (Hoy, Biblioteca, Ajustes, Sesión completada)
      displayLarge: TextStyle(
        fontFamily: fontDisplay,
        fontSize: 34,
        height: 1.15,
        letterSpacing: -0.6,
        fontWeight: FontWeight.w600,
        color: k.inkPrimary,
      ),
      // Concept Title (títulos de concepto)
      headlineLarge: TextStyle(
        fontFamily: fontDisplay,
        fontSize: 28,
        height: 1.20,
        letterSpacing: -0.4,
        fontWeight: FontWeight.w600,
        color: k.inkPrimary,
      ),
      // Title 2 (encabezados de sección o tarjetas principales)
      headlineMedium: TextStyle(
        fontFamily: fontBody,
        fontSize: 22,
        height: 1.25,
        letterSpacing: -0.3,
        fontWeight: FontWeight.w600,
        color: k.inkPrimary,
      ),
      // Title 3 (subsecciones y diálogos)
      titleLarge: TextStyle(
        fontFamily: fontBody,
        fontSize: 20,
        height: 1.28,
        letterSpacing: -0.2,
        fontWeight: FontWeight.w600,
        color: k.inkPrimary,
      ),
      // Headline
      titleMedium: TextStyle(
        fontFamily: fontBody,
        fontSize: 17,
        height: 1.35,
        letterSpacing: -0.15,
        fontWeight: FontWeight.w600,
        color: k.inkPrimary,
      ),
      // Subheadline semibold
      titleSmall: TextStyle(
        fontFamily: fontBody,
        fontSize: 15,
        height: 1.40,
        fontWeight: FontWeight.w600,
        color: k.inkSecondary,
      ),
      // Body
      bodyLarge: TextStyle(
        fontFamily: fontBody,
        fontSize: 17,
        height: 1.55,
        fontWeight: FontWeight.w400,
        color: k.inkPrimary,
      ),
      // Subheadline / Callout
      bodyMedium: TextStyle(
        fontFamily: fontBody,
        fontSize: 15,
        height: 1.45,
        fontWeight: FontWeight.w400,
        color: k.inkSecondary,
      ),
      // Footnote
      bodySmall: TextStyle(
        fontFamily: fontBody,
        fontSize: 13,
        height: 1.38,
        fontWeight: FontWeight.w400,
        color: k.inkMuted,
      ),
      labelLarge: TextStyle(
        fontFamily: fontBody,
        fontSize: 15,
        height: 1.33,
        fontWeight: FontWeight.w600,
        color: k.inkPrimary,
      ),
      labelMedium: TextStyle(
        fontFamily: fontBody,
        fontSize: 13,
        height: 1.35,
        fontWeight: FontWeight.w500,
        color: k.inkSecondary,
      ),
      // Caption
      labelSmall: TextStyle(
        fontFamily: fontBody,
        fontSize: 12,
        height: 1.33,
        letterSpacing: 0.1,
        fontWeight: FontWeight.w500,
        color: k.inkMuted,
      ),
    );

    final pillShape = const StadiumBorder();
    final cardShape = ContinuousRectangleBorder(
      borderRadius: BorderRadius.circular(28),
      side: BorderSide(color: k.borderSubtle),
    );
    final inputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: k.borderSubtle),
    );

    return ThemeData(
      useMaterial3: true,
      fontFamily: fontBody,
      colorScheme: scheme,
      scaffoldBackgroundColor: k.surface,
      textTheme: textTheme,
      extensions: [k],
      cupertinoOverrideTheme: CupertinoThemeData(
        brightness: brightness,
        primaryColor: k.accentCta,
        scaffoldBackgroundColor: k.surface,
      ),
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
        shape: cardShape,
      ),
      dividerTheme: DividerThemeData(
        color: k.borderSubtle,
        thickness: 1,
        space: 1,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return k.onAccent;
          return k.surfaceRaised;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return k.accentCta;
          return k.surfaceSunken;
        }),
        trackOutlineColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return k.accentCta;
          return k.borderStrong;
        }),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: k.accentCta,
          foregroundColor: k.onAccent,
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 13),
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
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
          shape: pillShape,
          textStyle: const TextStyle(
            fontFamily: fontBody,
            fontSize: 15,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: k.accentInk,
          minimumSize: const Size(44, 44),
          shape: pillShape,
          textStyle: const TextStyle(
            fontFamily: fontBody,
            fontSize: 15,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: k.surfaceSunken,
        border: inputBorder,
        enabledBorder: inputBorder,
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: k.accent, width: 1.5),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: k.inkPrimary,
        contentTextStyle: textTheme.bodyMedium?.copyWith(color: k.surface),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }
}
