import 'package:flutter/material.dart';

enum KandlyThemeId {
  paperLight(
    wire: 'paper',
    label: 'Durazno Crema',
    subtitle: 'Crema soleada, coral suave y pasteles de papelería',
    isDark: false,
  ),
  inkDark(
    wire: 'ink',
    label: 'Cacao Nocturno',
    subtitle: 'Cacao tibio con acentos durazno suave',
    isDark: true,
  ),
  studyBlue(
    wire: 'study_blue',
    label: 'Cielo Algodón',
    subtitle: 'Azul nube luminoso con periwinkle y algodón',
    isDark: false,
  ),
  nordicNight(
    wire: 'nordic_night',
    label: 'Noche Índigo',
    subtitle: 'Índigo acogedor con destellos cielo pastel',
    isDark: true,
  ),
  sageForest(
    wire: 'sage_forest',
    label: 'Matcha Latte',
    subtitle: 'Crema matcha botánica con menta fresca y vainilla',
    isDark: false,
  ),
  sageNight(
    wire: 'sage_night',
    label: 'Bosque Matcha',
    subtitle: 'Verde matcha nocturno cálido y sereno',
    isDark: true,
  ),
  academicSepia(
    wire: 'academic_sepia',
    label: 'Lavanda Miel',
    subtitle: 'Crema lavanda suave con ciruela y miel',
    isDark: false,
  ),
  sepiaNight(
    wire: 'sepia_night',
    label: 'Ciruela Nocturna',
    subtitle: 'Ciruela oscura acogedora con lavanda tibia',
    isDark: true,
  );

  const KandlyThemeId({
    required this.wire,
    required this.label,
    required this.subtitle,
    required this.isDark,
  });

  final String wire;
  final String label;
  final String subtitle;
  final bool isDark;

  /// Natural light ↔ dark counterpart so toggling brightness preserves visual family.
  KandlyThemeId get pairedCounterpart => switch (this) {
        KandlyThemeId.paperLight => KandlyThemeId.inkDark,
        KandlyThemeId.inkDark => KandlyThemeId.paperLight,
        KandlyThemeId.studyBlue => KandlyThemeId.nordicNight,
        KandlyThemeId.nordicNight => KandlyThemeId.studyBlue,
        KandlyThemeId.sageForest => KandlyThemeId.sageNight,
        KandlyThemeId.sageNight => KandlyThemeId.sageForest,
        KandlyThemeId.academicSepia => KandlyThemeId.sepiaNight,
        KandlyThemeId.sepiaNight => KandlyThemeId.academicSepia,
      };

  static KandlyThemeId fromWire(String? raw) {
    for (final t in KandlyThemeId.values) {
      if (t.wire == raw || t.name == raw) return t;
    }
    return KandlyThemeId.paperLight;
  }
}

@immutable
class SubjectTone {
  const SubjectTone({
    required this.bg,
    required this.fg,
    required this.dot,
  });

  final Color bg;
  final Color fg;
  final Color dot;

  SubjectTone lerp(SubjectTone other, double t) => SubjectTone(
        bg: Color.lerp(bg, other.bg, t)!,
        fg: Color.lerp(fg, other.fg, t)!,
        dot: Color.lerp(dot, other.dot, t)!,
      );
}

@immutable
class SubjectTokens {
  const SubjectTokens({
    required this.physics,
    required this.mathematics,
    required this.computerScience,
    required this.interdisciplinary,
  });

  final SubjectTone physics;
  final SubjectTone mathematics;
  final SubjectTone computerScience;
  final SubjectTone interdisciplinary;

  SubjectTone forArea(String rawArea) {
    final s = rawArea.trim().toLowerCase();
    if (s.contains('phys') ||
        s.contains('fís') ||
        s.contains('fis') ||
        s.contains('mech') ||
        s.contains('quant')) {
      return physics;
    }
    if (s.contains('math') ||
        s.contains('mat') ||
        s.contains('alg') ||
        s.contains('geom') ||
        s.contains('calc')) {
      return mathematics;
    }
    if (s.contains('comp') ||
        s.contains('cs') ||
        s.contains('algo') ||
        s.contains('prog') ||
        s.contains('ml')) {
      return computerScience;
    }
    return interdisciplinary;
  }

  SubjectTokens lerp(SubjectTokens other, double t) => SubjectTokens(
        physics: physics.lerp(other.physics, t),
        mathematics: mathematics.lerp(other.mathematics, t),
        computerScience: computerScience.lerp(other.computerScience, t),
        interdisciplinary: interdisciplinary.lerp(other.interdisciplinary, t),
      );
}

@immutable
class KandlyTheme extends ThemeExtension<KandlyTheme> {
  const KandlyTheme({
    required this.isDark,
    required this.surface,
    required this.surfaceRaised,
    required this.surfaceSecondary,
    required this.surfaceSunken,
    required this.surfaceTinted,
    required this.surfaceGlass,
    required this.glassBorder,
    required this.inkPrimary,
    required this.inkSecondary,
    required this.inkMuted,
    required this.accent,
    required this.accentCta,
    required this.ctaDepth,
    required this.onAccent,
    required this.accentInk,
    required this.accentSoft,
    required this.secondary,
    required this.onSecondary,
    required this.borderSubtle,
    required this.borderStrong,
    required this.shadowTint,
    required this.success,
    required this.successSoft,
    required this.warning,
    required this.warningSoft,
    required this.danger,
    required this.dangerSoft,
    required this.sageSurface,
    required this.lavenderSurface,
    required this.butterSurface,
    required this.peachTint,
    required this.mintTint,
    required this.butterTint,
    required this.lavenderTint,
    required this.skyTint,
    required this.grainOpacity,
    required this.subject,
  });

  final bool isDark;
  final Color surface;
  final Color surfaceRaised;
  final Color surfaceSecondary;
  final Color surfaceSunken;
  final Color surfaceTinted;
  final Color surfaceGlass;
  final Color glassBorder;
  final Color inkPrimary;
  final Color inkSecondary;
  final Color inkMuted;
  final Color accent;
  final Color accentCta;
  final Color ctaDepth;
  final Color onAccent;
  final Color accentInk;
  final Color accentSoft;
  final Color secondary;
  final Color onSecondary;
  final Color borderSubtle;
  final Color borderStrong;
  final Color shadowTint;
  final Color success;
  final Color successSoft;
  final Color warning;
  final Color warningSoft;
  final Color danger;
  final Color dangerSoft;
  final Color sageSurface;
  final Color lavenderSurface;
  final Color butterSurface;
  final Color peachTint;
  final Color mintTint;
  final Color butterTint;
  final Color lavenderTint;
  final Color skyTint;
  final double grainOpacity;
  final SubjectTokens subject;

  /// Soft warm shadow for standard plush stationery cards.
  List<BoxShadow> get elevationSoft => [
        BoxShadow(
          color: shadowTint,
          blurRadius: 16,
          offset: const Offset(0, 5),
          spreadRadius: -4,
        ),
      ];

  /// Slightly lifted shadow for protagonist cards and covers.
  List<BoxShadow> get elevationCard => [
        BoxShadow(
          color: shadowTint,
          blurRadius: 24,
          offset: const Offset(0, 8),
          spreadRadius: -4,
        ),
      ];

  /// Floating shadow for docks, pills, and anchored popovers.
  List<BoxShadow> get elevationFloating => [
        BoxShadow(
          color: shadowTint,
          blurRadius: 30,
          offset: const Offset(0, 12),
          spreadRadius: -6,
        ),
      ];

  /// Returns a harmonious rotating pastel wash for bento cards and badges.
  Color pastelAt(int index) {
    final palette = [peachTint, mintTint, butterTint, lavenderTint, skyTint];
    return palette[index.abs() % palette.length];
  }

  /// Durazno Crema (default light cozy stationery theme).
  static const light = KandlyTheme(
    isDark: false,
    surface: Color(0xFFFFF9F2),
    surfaceRaised: Color(0xFFFFFFFF),
    surfaceSecondary: Color(0xFFFDF1E6),
    surfaceSunken: Color(0xFFF6E9DC),
    surfaceTinted: Color(0xFFFFEAE2),
    surfaceGlass: Color(0xD9FFF9F2),
    glassBorder: Color(0xB8FFFFFF),
    inkPrimary: Color(0xFF2A211C),
    inkSecondary: Color(0xFF61524B),
    inkMuted: Color(0xFF7B6B63),
    accent: Color(0xFFF07152),
    accentCta: Color(0xFFD9573B),
    ctaDepth: Color(0xFFB53E26),
    onAccent: Color(0xFFFFFFFF),
    accentInk: Color(0xFFB84229),
    accentSoft: Color(0xFFFFE8DF),
    secondary: Color(0xFF3E6C8E),
    onSecondary: Color(0xFFFFFFFF),
    borderSubtle: Color(0x185C3A26),
    borderStrong: Color(0x305C3A26),
    shadowTint: Color(0x168A4F30),
    success: Color(0xFF1F7A54),
    successSoft: Color(0xFFE1F5ED),
    warning: Color(0xFF8F620A),
    warningSoft: Color(0xFFFFF3C7),
    danger: Color(0xFFB8322E),
    dangerSoft: Color(0xFFFEE8E6),
    sageSurface: Color(0xFFE1F5ED),
    lavenderSurface: Color(0xFFEFE8FF),
    butterSurface: Color(0xFFFFF3C7),
    peachTint: Color(0xFFFFEAE2),
    mintTint: Color(0xFFE1F5ED),
    butterTint: Color(0xFFFFF3C7),
    lavenderTint: Color(0xFFEFE8FF),
    skyTint: Color(0xFFE4F0FF),
    grainOpacity: 0.018,
    subject: SubjectTokens(
      physics: SubjectTone(
        bg: Color(0xFFFFEAE2),
        fg: Color(0xFF61524B),
        dot: Color(0xFFE66B4C),
      ),
      mathematics: SubjectTone(
        bg: Color(0xFFE1F5ED),
        fg: Color(0xFF61524B),
        dot: Color(0xFF359471),
      ),
      computerScience: SubjectTone(
        bg: Color(0xFFEFE8FF),
        fg: Color(0xFF61524B),
        dot: Color(0xFF7D63CC),
      ),
      interdisciplinary: SubjectTone(
        bg: Color(0xFFFFF3C7),
        fg: Color(0xFF61524B),
        dot: Color(0xFFD69A24),
      ),
    ),
  );

  /// Cacao Nocturno (paired dark theme for Durazno Crema).
  static const dark = KandlyTheme(
    isDark: true,
    surface: Color(0xFF1B1614),
    surfaceRaised: Color(0xFF261F1C),
    surfaceSecondary: Color(0xFF201A17),
    surfaceSunken: Color(0xFF14100E),
    surfaceTinted: Color(0xFF35231E),
    surfaceGlass: Color(0xCC261F1C),
    glassBorder: Color(0x22FFF2E6),
    inkPrimary: Color(0xFFFAF0E6),
    inkSecondary: Color(0xFFCDBFB4),
    inkMuted: Color(0xFF9F9085),
    accent: Color(0xFFFF9472),
    accentCta: Color(0xFFFF8E6B),
    ctaDepth: Color(0xFFCC6345),
    onAccent: Color(0xFF1B1614),
    accentInk: Color(0xFFFFB095),
    accentSoft: Color(0xFF38251F),
    secondary: Color(0xFF8CC0E3),
    onSecondary: Color(0xFF1B1614),
    borderSubtle: Color(0x1EFAF0E6),
    borderStrong: Color(0x36FAF0E6),
    shadowTint: Color(0x5A000000),
    success: Color(0xFF6FD4A5),
    successSoft: Color(0xFF1D2E27),
    warning: Color(0xFFF2CC6D),
    warningSoft: Color(0xFF342B1A),
    danger: Color(0xFFF78E88),
    dangerSoft: Color(0xFF361D1C),
    sageSurface: Color(0xFF1D2E27),
    lavenderSurface: Color(0xFF2A2338),
    butterSurface: Color(0xFF342B1A),
    peachTint: Color(0xFF35231E),
    mintTint: Color(0xFF1D2E27),
    butterTint: Color(0xFF342B1A),
    lavenderTint: Color(0xFF2A2338),
    skyTint: Color(0xFF1E2838),
    grainOpacity: 0.022,
    subject: SubjectTokens(
      physics: SubjectTone(
        bg: Color(0xFF35231E),
        fg: Color(0xFFCDBFB4),
        dot: Color(0xFFFF9C7E),
      ),
      mathematics: SubjectTone(
        bg: Color(0xFF1D2E27),
        fg: Color(0xFFCDBFB4),
        dot: Color(0xFF6FD4A5),
      ),
      computerScience: SubjectTone(
        bg: Color(0xFF2A2338),
        fg: Color(0xFFCDBFB4),
        dot: Color(0xFFBBA6F0),
      ),
      interdisciplinary: SubjectTone(
        bg: Color(0xFF342B1A),
        fg: Color(0xFFCDBFB4),
        dot: Color(0xFFF2CC6D),
      ),
    ),
  );

  /// Cielo Algodón (bright sky/periwinkle pastel theme).
  static const studyBlue = KandlyTheme(
    isDark: false,
    surface: Color(0xFFF4F8FF),
    surfaceRaised: Color(0xFFFFFFFF),
    surfaceSecondary: Color(0xFFE8F0FE),
    surfaceSunken: Color(0xFFDCE7FA),
    surfaceTinted: Color(0xFFE5EEFF),
    surfaceGlass: Color(0xDCF4F8FF),
    glassBorder: Color(0xC2FFFFFF),
    inkPrimary: Color(0xFF1A2540),
    inkSecondary: Color(0xFF4C5B7A),
    inkMuted: Color(0xFF687899),
    accent: Color(0xFF5584F2),
    accentCta: Color(0xFF3F6CE0),
    ctaDepth: Color(0xFF2C51B5),
    onAccent: Color(0xFFFFFFFF),
    accentInk: Color(0xFF2E57C2),
    accentSoft: Color(0xFFE5EEFF),
    secondary: Color(0xFF2D8A82),
    onSecondary: Color(0xFFFFFFFF),
    borderSubtle: Color(0x18254180),
    borderStrong: Color(0x30254180),
    shadowTint: Color(0x152E529E),
    success: Color(0xFF1E7E6C),
    successSoft: Color(0xFFDFF4EF),
    warning: Color(0xFF94650B),
    warningSoft: Color(0xFFFFF4CC),
    danger: Color(0xFFC43B5E),
    dangerSoft: Color(0xFFFFE6EE),
    sageSurface: Color(0xFFDFF4EF),
    lavenderSurface: Color(0xFFEDE8FF),
    butterSurface: Color(0xFFFFF4CC),
    peachTint: Color(0xFFFFECE6),
    mintTint: Color(0xFFDFF4EF),
    butterTint: Color(0xFFFFF4CC),
    lavenderTint: Color(0xFFEDE8FF),
    skyTint: Color(0xFFE1EDFF),
    grainOpacity: 0.012,
    subject: SubjectTokens(
      physics: SubjectTone(
        bg: Color(0xFFE5EEFF),
        fg: Color(0xFF4C5B7A),
        dot: Color(0xFF4B7CF0),
      ),
      mathematics: SubjectTone(
        bg: Color(0xFFDFF4EF),
        fg: Color(0xFF4C5B7A),
        dot: Color(0xFF2D9683),
      ),
      computerScience: SubjectTone(
        bg: Color(0xFFEDE8FF),
        fg: Color(0xFF4C5B7A),
        dot: Color(0xFF7D63D6),
      ),
      interdisciplinary: SubjectTone(
        bg: Color(0xFFFFF4CC),
        fg: Color(0xFF4C5B7A),
        dot: Color(0xFFD19621),
      ),
    ),
  );

  /// Noche Índigo (paired dark theme for Cielo Algodón).
  static const nordicNight = KandlyTheme(
    isDark: true,
    surface: Color(0xFF141929),
    surfaceRaised: Color(0xFF1E253B),
    surfaceSecondary: Color(0xFF191F32),
    surfaceSunken: Color(0xFF0F1320),
    surfaceTinted: Color(0xFF212E4D),
    surfaceGlass: Color(0xCC1E253B),
    glassBorder: Color(0x26E6EEFF),
    inkPrimary: Color(0xFFECF1FF),
    inkSecondary: Color(0xFFB3C0DE),
    inkMuted: Color(0xFF8392B5),
    accent: Color(0xFF82ACFF),
    accentCta: Color(0xFF79A4FA),
    ctaDepth: Color(0xFF5179C9),
    onAccent: Color(0xFF111626),
    accentInk: Color(0xFF9EC0FF),
    accentSoft: Color(0xFF223052),
    secondary: Color(0xFF79CFC4),
    onSecondary: Color(0xFF111626),
    borderSubtle: Color(0x1FE6EEFF),
    borderStrong: Color(0x38E6EEFF),
    shadowTint: Color(0x62000000),
    success: Color(0xFF76D1B8),
    successSoft: Color(0xFF182C2E),
    warning: Color(0xFFF2D27C),
    warningSoft: Color(0xFF2E291A),
    danger: Color(0xFFF48BA6),
    dangerSoft: Color(0xFF341E2B),
    sageSurface: Color(0xFF182C2E),
    lavenderSurface: Color(0xFF26213B),
    butterSurface: Color(0xFF2E291A),
    peachTint: Color(0xFF332227),
    mintTint: Color(0xFF182C2E),
    butterTint: Color(0xFF2E291A),
    lavenderTint: Color(0xFF26213B),
    skyTint: Color(0xFF202E4C),
    grainOpacity: 0.018,
    subject: SubjectTokens(
      physics: SubjectTone(
        bg: Color(0xFF202E4C),
        fg: Color(0xFFB3C0DE),
        dot: Color(0xFF82ACFF),
      ),
      mathematics: SubjectTone(
        bg: Color(0xFF182C2E),
        fg: Color(0xFFB3C0DE),
        dot: Color(0xFF79CFC4),
      ),
      computerScience: SubjectTone(
        bg: Color(0xFF26213B),
        fg: Color(0xFFB3C0DE),
        dot: Color(0xFFB9A3EE),
      ),
      interdisciplinary: SubjectTone(
        bg: Color(0xFF2E291A),
        fg: Color(0xFFB3C0DE),
        dot: Color(0xFFF2D27C),
      ),
    ),
  );

  /// Matcha Latte (botanical mint/matcha pastel theme).
  static const sageForest = KandlyTheme(
    isDark: false,
    surface: Color(0xFFF4FAF4),
    surfaceRaised: Color(0xFFFFFFFF),
    surfaceSecondary: Color(0xFFE7F3E8),
    surfaceSunken: Color(0xFFDCECE0),
    surfaceTinted: Color(0xFFDFF4E8),
    surfaceGlass: Color(0xDCF4FAF4),
    glassBorder: Color(0xC2FFFFFF),
    inkPrimary: Color(0xFF1C2D24),
    inkSecondary: Color(0xFF476154),
    inkMuted: Color(0xFF627D70),
    accent: Color(0xFF42A378),
    accentCta: Color(0xFF2F855F),
    ctaDepth: Color(0xFF216145),
    onAccent: Color(0xFFFFFFFF),
    accentInk: Color(0xFF246E4E),
    accentSoft: Color(0xFFDFF4E8),
    secondary: Color(0xFF3B6E8C),
    onSecondary: Color(0xFFFFFFFF),
    borderSubtle: Color(0x181F4D37),
    borderStrong: Color(0x301F4D37),
    shadowTint: Color(0x1421593F),
    success: Color(0xFF207A54),
    successSoft: Color(0xFFD8F3E5),
    warning: Color(0xFF94640C),
    warningSoft: Color(0xFFFFF3CC),
    danger: Color(0xFFB83A33),
    dangerSoft: Color(0xFFFEE9E6),
    sageSurface: Color(0xFFD8F3E5),
    lavenderSurface: Color(0xFFECE7FA),
    butterSurface: Color(0xFFFFF3CC),
    peachTint: Color(0xFFFFECE3),
    mintTint: Color(0xFFDDF3E6),
    butterTint: Color(0xFFFFF3CC),
    lavenderTint: Color(0xFFECE7FA),
    skyTint: Color(0xFFE1F0FA),
    grainOpacity: 0.016,
    subject: SubjectTokens(
      physics: SubjectTone(
        bg: Color(0xFFE1F0FA),
        fg: Color(0xFF476154),
        dot: Color(0xFF3B7EA1),
      ),
      mathematics: SubjectTone(
        bg: Color(0xFFDDF3E6),
        fg: Color(0xFF476154),
        dot: Color(0xFF36916A),
      ),
      computerScience: SubjectTone(
        bg: Color(0xFFECE7FA),
        fg: Color(0xFF476154),
        dot: Color(0xFF7D66BD),
      ),
      interdisciplinary: SubjectTone(
        bg: Color(0xFFFFF3CC),
        fg: Color(0xFF476154),
        dot: Color(0xFFC99124),
      ),
    ),
  );

  /// Bosque Matcha (paired dark theme for Matcha Latte).
  static const sageNight = KandlyTheme(
    isDark: true,
    surface: Color(0xFF121C17),
    surfaceRaised: Color(0xFF1B2922),
    surfaceSecondary: Color(0xFF16221C),
    surfaceSunken: Color(0xFF0D1511),
    surfaceTinted: Color(0xFF1E362B),
    surfaceGlass: Color(0xCC1B2922),
    glassBorder: Color(0x24E2F5EB),
    inkPrimary: Color(0xFFEBF5EF),
    inkSecondary: Color(0xFFAEC7BA),
    inkMuted: Color(0xFF7F9A8C),
    accent: Color(0xFF6ED4A5),
    accentCta: Color(0xFF64C99A),
    ctaDepth: Color(0xFF429971),
    onAccent: Color(0xFF101A15),
    accentInk: Color(0xFF8BE0B8),
    accentSoft: Color(0xFF1E362B),
    secondary: Color(0xFF82C4E0),
    onSecondary: Color(0xFF101A15),
    borderSubtle: Color(0x1FE2F5EB),
    borderStrong: Color(0x38E2F5EB),
    shadowTint: Color(0x60000000),
    success: Color(0xFF73D6A8),
    successSoft: Color(0xFF193025),
    warning: Color(0xFFEFCE75),
    warningSoft: Color(0xFF2D2819),
    danger: Color(0xFFF38C84),
    dangerSoft: Color(0xFF331D1B),
    sageSurface: Color(0xFF1E362B),
    lavenderSurface: Color(0xFF242033),
    butterSurface: Color(0xFF2D2819),
    peachTint: Color(0xFF32231E),
    mintTint: Color(0xFF1C3227),
    butterTint: Color(0xFF2D2819),
    lavenderTint: Color(0xFF242033),
    skyTint: Color(0xFF1B2B36),
    grainOpacity: 0.02,
    subject: SubjectTokens(
      physics: SubjectTone(
        bg: Color(0xFF1B2B36),
        fg: Color(0xFFAEC7BA),
        dot: Color(0xFF82C4E0),
      ),
      mathematics: SubjectTone(
        bg: Color(0xFF1C3227),
        fg: Color(0xFFAEC7BA),
        dot: Color(0xFF6ED4A5),
      ),
      computerScience: SubjectTone(
        bg: Color(0xFF242033),
        fg: Color(0xFFAEC7BA),
        dot: Color(0xFFBA9FE6),
      ),
      interdisciplinary: SubjectTone(
        bg: Color(0xFF2D2819),
        fg: Color(0xFFAEC7BA),
        dot: Color(0xFFEFCE75),
      ),
    ),
  );

  /// Lavanda Miel (soft lilac cream + honey stationery theme).
  static const academicSepia = KandlyTheme(
    isDark: false,
    surface: Color(0xFFFAF6FF),
    surfaceRaised: Color(0xFFFFFFFF),
    surfaceSecondary: Color(0xFFF0E8FC),
    surfaceSunken: Color(0xFFE6DCF7),
    surfaceTinted: Color(0xFFEFE7FF),
    surfaceGlass: Color(0xDCFAF6FF),
    glassBorder: Color(0xC2FFFFFF),
    inkPrimary: Color(0xFF281F36),
    inkSecondary: Color(0xFF5D5070),
    inkMuted: Color(0xFF7A6B90),
    accent: Color(0xFF8B68DE),
    accentCta: Color(0xFF7451C9),
    ctaDepth: Color(0xFF5639A1),
    onAccent: Color(0xFFFFFFFF),
    accentInk: Color(0xFF6040B0),
    accentSoft: Color(0xFFEFE7FF),
    secondary: Color(0xFF3E7E78),
    onSecondary: Color(0xFFFFFFFF),
    borderSubtle: Color(0x18472A7A),
    borderStrong: Color(0x30472A7A),
    shadowTint: Color(0x154F3285),
    success: Color(0xFF247A5D),
    successSoft: Color(0xFFE0F4EC),
    warning: Color(0xFF94620B),
    warningSoft: Color(0xFFFFF1C7),
    danger: Color(0xFFC23663),
    dangerSoft: Color(0xFFFFE5EE),
    sageSurface: Color(0xFFE0F4EC),
    lavenderSurface: Color(0xFFEFE7FF),
    butterSurface: Color(0xFFFFF1C7),
    peachTint: Color(0xFFFFEAF0),
    mintTint: Color(0xFFE0F4EC),
    butterTint: Color(0xFFFFF1C7),
    lavenderTint: Color(0xFFEFE7FF),
    skyTint: Color(0xFFE5EEFF),
    grainOpacity: 0.015,
    subject: SubjectTokens(
      physics: SubjectTone(
        bg: Color(0xFFFFEAF0),
        fg: Color(0xFF5D5070),
        dot: Color(0xFFD96488),
      ),
      mathematics: SubjectTone(
        bg: Color(0xFFE0F4EC),
        fg: Color(0xFF5D5070),
        dot: Color(0xFF329173),
      ),
      computerScience: SubjectTone(
        bg: Color(0xFFEFE7FF),
        fg: Color(0xFF5D5070),
        dot: Color(0xFF7D5CD1),
      ),
      interdisciplinary: SubjectTone(
        bg: Color(0xFFFFF1C7),
        fg: Color(0xFF5D5070),
        dot: Color(0xFFD19521),
      ),
    ),
  );

  /// Ciruela Nocturna (paired dark theme for Lavanda Miel).
  static const sepiaNight = KandlyTheme(
    isDark: true,
    surface: Color(0xFF1B1626),
    surfaceRaised: Color(0xFF261F36),
    surfaceSecondary: Color(0xFF201A2E),
    surfaceSunken: Color(0xFF14101D),
    surfaceTinted: Color(0xFF312647),
    surfaceGlass: Color(0xCC261F36),
    glassBorder: Color(0x26EFE6FF),
    inkPrimary: Color(0xFFF3ECFF),
    inkSecondary: Color(0xFFC3B5DB),
    inkMuted: Color(0xFF9384AD),
    accent: Color(0xFFB89BFF),
    accentCta: Color(0xFFAE8FFF),
    ctaDepth: Color(0xFF8162CC),
    onAccent: Color(0xFF171222),
    accentInk: Color(0xFFCBB6FF),
    accentSoft: Color(0xFF32274B),
    secondary: Color(0xFF7AD4C1),
    onSecondary: Color(0xFF171222),
    borderSubtle: Color(0x1FEFE6FF),
    borderStrong: Color(0x38EFE6FF),
    shadowTint: Color(0x62000000),
    success: Color(0xFF76D4AE),
    successSoft: Color(0xFF1B302A),
    warning: Color(0xFFF2CD77),
    warningSoft: Color(0xFF30291B),
    danger: Color(0xFFF589AB),
    dangerSoft: Color(0xFF361D2A),
    sageSurface: Color(0xFF1B302A),
    lavenderSurface: Color(0xFF32274B),
    butterSurface: Color(0xFF30291B),
    peachTint: Color(0xFF36222E),
    mintTint: Color(0xFF1B302A),
    butterTint: Color(0xFF30291B),
    lavenderTint: Color(0xFF302546),
    skyTint: Color(0xFF202A42),
    grainOpacity: 0.02,
    subject: SubjectTokens(
      physics: SubjectTone(
        bg: Color(0xFF36222E),
        fg: Color(0xFFC3B5DB),
        dot: Color(0xFFF595B4),
      ),
      mathematics: SubjectTone(
        bg: Color(0xFF1B302A),
        fg: Color(0xFFC3B5DB),
        dot: Color(0xFF76D4AE),
      ),
      computerScience: SubjectTone(
        bg: Color(0xFF302546),
        fg: Color(0xFFC3B5DB),
        dot: Color(0xFFB89BFF),
      ),
      interdisciplinary: SubjectTone(
        bg: Color(0xFF30291B),
        fg: Color(0xFFC3B5DB),
        dot: Color(0xFFF2CD77),
      ),
    ),
  );

  static KandlyTheme forId(KandlyThemeId id) => switch (id) {
        KandlyThemeId.paperLight => light,
        KandlyThemeId.inkDark => dark,
        KandlyThemeId.studyBlue => studyBlue,
        KandlyThemeId.nordicNight => nordicNight,
        KandlyThemeId.sageForest => sageForest,
        KandlyThemeId.sageNight => sageNight,
        KandlyThemeId.academicSepia => academicSepia,
        KandlyThemeId.sepiaNight => sepiaNight,
      };

  @override
  KandlyTheme copyWith({bool? isDark}) => this;

  @override
  KandlyTheme lerp(covariant ThemeExtension<KandlyTheme>? other, double t) {
    if (other is! KandlyTheme) return this;
    return KandlyTheme(
      isDark: t < 0.5 ? isDark : other.isDark,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceRaised: Color.lerp(surfaceRaised, other.surfaceRaised, t)!,
      surfaceSecondary:
          Color.lerp(surfaceSecondary, other.surfaceSecondary, t)!,
      surfaceSunken: Color.lerp(surfaceSunken, other.surfaceSunken, t)!,
      surfaceTinted: Color.lerp(surfaceTinted, other.surfaceTinted, t)!,
      surfaceGlass: Color.lerp(surfaceGlass, other.surfaceGlass, t)!,
      glassBorder: Color.lerp(glassBorder, other.glassBorder, t)!,
      inkPrimary: Color.lerp(inkPrimary, other.inkPrimary, t)!,
      inkSecondary: Color.lerp(inkSecondary, other.inkSecondary, t)!,
      inkMuted: Color.lerp(inkMuted, other.inkMuted, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      accentCta: Color.lerp(accentCta, other.accentCta, t)!,
      ctaDepth: Color.lerp(ctaDepth, other.ctaDepth, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
      accentInk: Color.lerp(accentInk, other.accentInk, t)!,
      accentSoft: Color.lerp(accentSoft, other.accentSoft, t)!,
      secondary: Color.lerp(secondary, other.secondary, t)!,
      onSecondary: Color.lerp(onSecondary, other.onSecondary, t)!,
      borderSubtle: Color.lerp(borderSubtle, other.borderSubtle, t)!,
      borderStrong: Color.lerp(borderStrong, other.borderStrong, t)!,
      shadowTint: Color.lerp(shadowTint, other.shadowTint, t)!,
      success: Color.lerp(success, other.success, t)!,
      successSoft: Color.lerp(successSoft, other.successSoft, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      warningSoft: Color.lerp(warningSoft, other.warningSoft, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      dangerSoft: Color.lerp(dangerSoft, other.dangerSoft, t)!,
      sageSurface: Color.lerp(sageSurface, other.sageSurface, t)!,
      lavenderSurface: Color.lerp(lavenderSurface, other.lavenderSurface, t)!,
      butterSurface: Color.lerp(butterSurface, other.butterSurface, t)!,
      peachTint: Color.lerp(peachTint, other.peachTint, t)!,
      mintTint: Color.lerp(mintTint, other.mintTint, t)!,
      butterTint: Color.lerp(butterTint, other.butterTint, t)!,
      lavenderTint: Color.lerp(lavenderTint, other.lavenderTint, t)!,
      skyTint: Color.lerp(skyTint, other.skyTint, t)!,
      grainOpacity: t < 0.5 ? grainOpacity : other.grainOpacity,
      subject: subject.lerp(other.subject, t),
    );
  }
}

extension KandlyThemeContext on BuildContext {
  KandlyTheme get kandly =>
      Theme.of(this).extension<KandlyTheme>() ?? KandlyTheme.light;
}
