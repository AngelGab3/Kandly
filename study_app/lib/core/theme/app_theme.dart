import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'kandly_theme.dart';

class AppTheme {
  static const fontDisplay = 'Nunito';
  static const fontBody = 'PlusJakartaSans';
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

  static ThemeData light() => _build(KandlyTheme.light, Brightness.light);
  static ThemeData dark() => _build(KandlyTheme.dark, Brightness.dark);

  static ThemeData forThemeId(KandlyThemeId id) {
    final k = KandlyTheme.forId(id);
    return _build(k, k.isDark ? Brightness.dark : Brightness.light);
  }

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
      // Large Title (Hoy, Cuadernos, Biblioteca, Ajustes, Sesión completada)
      displayLarge: TextStyle(
        fontFamily: fontDisplay,
        fontSize: 33,
        height: 1.12,
        letterSpacing: -0.5,
        fontWeight: FontWeight.w800,
        color: k.inkPrimary,
      ),
      // Concept Title (títulos de concepto y portada)
      headlineLarge: TextStyle(
        fontFamily: fontDisplay,
        fontSize: 27,
        height: 1.18,
        letterSpacing: -0.35,
        fontWeight: FontWeight.w700,
        color: k.inkPrimary,
      ),
      // Title 2 (encabezados de sección o tarjetas principales)
      headlineMedium: TextStyle(
        fontFamily: fontDisplay,
        fontSize: 22,
        height: 1.22,
        letterSpacing: -0.25,
        fontWeight: FontWeight.w700,
        color: k.inkPrimary,
      ),
      // Title 3 (subsecciones y diálogos)
      titleLarge: TextStyle(
        fontFamily: fontDisplay,
        fontSize: 20,
        height: 1.25,
        letterSpacing: -0.15,
        fontWeight: FontWeight.w700,
        color: k.inkPrimary,
      ),
      // Headline
      titleMedium: TextStyle(
        fontFamily: fontDisplay,
        fontSize: 17,
        height: 1.32,
        fontWeight: FontWeight.w700,
        color: k.inkPrimary,
      ),
      // Subheadline semibold
      titleSmall: TextStyle(
        fontFamily: fontDisplay,
        fontSize: 15,
        height: 1.36,
        fontWeight: FontWeight.w700,
        color: k.inkSecondary,
      ),
      // Body
      bodyLarge: TextStyle(
        fontFamily: fontBody,
        fontSize: 16.5,
        height: 1.52,
        fontWeight: FontWeight.w400,
        color: k.inkPrimary,
      ),
      // Subheadline / Callout
      bodyMedium: TextStyle(
        fontFamily: fontBody,
        fontSize: 14.5,
        height: 1.45,
        fontWeight: FontWeight.w400,
        color: k.inkSecondary,
      ),
      // Footnote
      bodySmall: TextStyle(
        fontFamily: fontBody,
        fontSize: 13,
        height: 1.38,
        fontWeight: FontWeight.w500,
        color: k.inkMuted,
      ),
      labelLarge: TextStyle(
        fontFamily: fontDisplay,
        fontSize: 15,
        height: 1.28,
        fontWeight: FontWeight.w700,
        color: k.inkPrimary,
      ),
      labelMedium: TextStyle(
        fontFamily: fontBody,
        fontSize: 13,
        height: 1.32,
        fontWeight: FontWeight.w600,
        color: k.inkSecondary,
      ),
      // Caption
      labelSmall: TextStyle(
        fontFamily: fontBody,
        fontSize: 12,
        height: 1.3,
        letterSpacing: 0.1,
        fontWeight: FontWeight.w600,
        color: k.inkMuted,
      ),
    );

    final pillShape = const StadiumBorder();
    final roundedButtonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(18),
    );
    final cardShape = ContinuousRectangleBorder(
      borderRadius: BorderRadius.circular(34),
      side: BorderSide(color: k.borderSubtle),
    );
    final inputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(18),
      borderSide: BorderSide(color: k.borderSubtle, width: 1.2),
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
          shape: roundedButtonShape,
          elevation: 0,
          textStyle: const TextStyle(
            fontFamily: fontDisplay,
            fontSize: 15.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: k.inkPrimary,
          backgroundColor: k.surfaceRaised,
          minimumSize: const Size(44, 44),
          side: BorderSide(color: k.borderStrong, width: 1.2),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
          shape: roundedButtonShape,
          textStyle: const TextStyle(
            fontFamily: fontDisplay,
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: k.accentInk,
          minimumSize: const Size(44, 44),
          shape: pillShape,
          textStyle: const TextStyle(
            fontFamily: fontDisplay,
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: k.surfaceRaised,
        selectedColor: k.accentSoft,
        side: BorderSide(color: k.borderSubtle),
        shape: const StadiumBorder(),
        labelStyle: textTheme.labelMedium,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: k.surfaceRaised,
        border: inputBorder,
        enabledBorder: inputBorder,
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: k.accent, width: 1.8),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: k.inkPrimary,
        contentTextStyle: textTheme.bodyMedium?.copyWith(color: k.surface),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
    );
  }
}
