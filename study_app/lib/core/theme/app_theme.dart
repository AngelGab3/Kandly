import 'package:flutter/material.dart';

class AppTheme {
  static ThemeData light() {
    const cream = Color(0xFFFBF8F1);
    const charcoal = Color(0xFF1A1A1A);
    const orangeCta = Color(0xFFBD4B00);
    const navy = Color(0xFF1B365D);
    const peach = Color(0xFFFDF3EA);

    final scheme = ColorScheme.fromSeed(
      seedColor: orangeCta,
      brightness: Brightness.light,
      primary: orangeCta,
      onPrimary: Colors.white,
      secondary: navy,
      onSecondary: Colors.white,
      surface: cream,
      onSurface: charcoal,
      surfaceContainerLow: Colors.white,
      surfaceContainerHighest: peach,
      error: const Color(0xFFB3261E),
      errorContainer: const Color(0xFFFFEDE6),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: cream,
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: Color(0xFFE6DFD3)),
        ),
      ),
    );
  }

  static ThemeData dark() {
    const inkBg = Color(0xFF141210);
    const inkSurface = Color(0xFF1E1B18);
    const orangeDark = Color(0xFFFF7A26);
    const paperText = Color(0xFFF3EFE6);

    final scheme = ColorScheme.fromSeed(
      seedColor: orangeDark,
      brightness: Brightness.dark,
      primary: orangeDark,
      onPrimary: inkBg,
      secondary: const Color(0xFF91B4E8),
      surface: inkBg,
      onSurface: paperText,
      surfaceContainerLow: inkSurface,
      surfaceContainerHighest: const Color(0xFF2B221B),
      error: const Color(0xFFFF8A80),
      errorContainer: const Color(0xFF3A1E18),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: inkBg,
      cardTheme: CardThemeData(
        color: inkSurface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: Color(0xFF332D27)),
        ),
      ),
    );
  }
}
