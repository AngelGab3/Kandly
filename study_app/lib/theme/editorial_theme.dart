import 'package:flutter/material.dart';

class EditorialColors {
  EditorialColors._();

  static const Color creamBg = Color(0xFFFBF8F1);
  static const Color blackMain = Color(0xFF1A1A1A);
  static const Color orangeAcc = Color(0xFFE65C00);
  static const Color orangeBg = Color(0xFFFFF4EB);
  static const Color navyAcc = Color(0xFF1B365D);
  static const Color grayMuted = Color(0xFF7A746E);
  static const Color pureBlack = Color(0xFF0D0D0D);
  static const Color successGreen = Color(0xFF2E6F40);
  static const Color dangerRed = Color(0xFFB3261E);
}

ThemeData buildEditorialTheme() {
  final colorScheme = ColorScheme.fromSeed(
    seedColor: EditorialColors.orangeAcc,
    brightness: Brightness.light,
    surface: EditorialColors.creamBg,
    primary: EditorialColors.orangeAcc,
    secondary: EditorialColors.navyAcc,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: colorScheme,
    scaffoldBackgroundColor: EditorialColors.creamBg,
    appBarTheme: const AppBarTheme(
      backgroundColor: EditorialColors.creamBg,
      foregroundColor: EditorialColors.blackMain,
      elevation: 0,
      scrolledUnderElevation: 0.5,
      surfaceTintColor: Colors.transparent,
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: EditorialColors.grayMuted.withValues(alpha: 0.25),
        ),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: EditorialColors.orangeAcc,
        foregroundColor: Colors.white,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: EditorialColors.navyAcc,
        side: BorderSide(
          color: EditorialColors.navyAcc.withValues(alpha: 0.45),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(
          color: EditorialColors.grayMuted.withValues(alpha: 0.35),
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(
          color: EditorialColors.grayMuted.withValues(alpha: 0.35),
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(
          color: EditorialColors.orangeAcc,
          width: 1.6,
        ),
      ),
    ),
    textTheme: const TextTheme(
      headlineSmall: TextStyle(
        fontFamily: 'Georgia',
        fontWeight: FontWeight.w700,
        color: EditorialColors.blackMain,
        height: 1.25,
      ),
      titleLarge: TextStyle(
        fontFamily: 'Georgia',
        fontWeight: FontWeight.w700,
        color: EditorialColors.blackMain,
        height: 1.25,
      ),
      titleMedium: TextStyle(
        fontFamily: 'Georgia',
        fontWeight: FontWeight.w600,
        color: EditorialColors.blackMain,
      ),
      bodyLarge: TextStyle(
        color: EditorialColors.blackMain,
        fontSize: 16,
        height: 1.55,
      ),
      bodyMedium: TextStyle(
        color: EditorialColors.blackMain,
        fontSize: 14.5,
        height: 1.48,
      ),
    ),
  );
}
