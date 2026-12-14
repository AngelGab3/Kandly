import 'package:flutter/material.dart';

enum KandlyThemeId {
  paperLight(
    wire: 'paper',
    label: 'Papel Claro',
    subtitle: 'Crema editorial y acento naranja cálido',
    isDark: false,
  ),
  inkDark(
    wire: 'ink',
    label: 'Tinta Oscura',
    subtitle: 'Estudio nocturno de alto contraste suave',
    isDark: true,
  ),
  studyBlue(
    wire: 'study_blue',
    label: 'Azul Estudio',
    subtitle: 'Papel azulado nítido estilo cuaderno técnico',
    isDark: false,
  ),
  nordicNight(
    wire: 'nordic_night',
    label: 'Noche Nórdica',
    subtitle: 'Pizarra ártica profunda con acento escarcha',
    isDark: true,
  ),
  sageForest(
    wire: 'sage_forest',
    label: 'Bosque Salvia',
    subtitle: 'Tono botánico sereno para largas sesiones',
    isDark: false,
  ),
  sageNight(
    wire: 'sage_night',
    label: 'Bosque Nocturno',
    subtitle: 'Verde bosque profundo de baja fatiga visual',
    isDark: true,
  ),
  academicSepia(
    wire: 'academic_sepia',
    label: 'Sepia Académico',
    subtitle: 'Pergamino clásico de biblioteca universitaria',
    isDark: false,
  ),
  sepiaNight(
    wire: 'sepia_night',
    label: 'Sepia Nocturno',
    subtitle: 'Cuero espresso cálido de gabinete nocturno',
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
  final double grainOpacity;
  final SubjectTokens subject;

  List<BoxShadow> get elevationCard => [
        BoxShadow(
          color: shadowTint,
          blurRadius: 24,
          offset: const Offset(0, 8),
          spreadRadius: -4,
        ),
      ];

  List<BoxShadow> get elevationFloating => [
        BoxShadow(
          color: shadowTint,
          blurRadius: 30,
          offset: const Offset(0, 10),
          spreadRadius: -6,
        ),
      ];

  static const light = KandlyTheme(
    isDark: false,
    surface: Color(0xFFFBF8F1),
    surfaceRaised: Color(0xFFFFFDF9),
    surfaceSecondary: Color(0xFFF4EFE4),
    surfaceSunken: Color(0xFFEFE9DC),
    surfaceTinted: Color(0xFFFCEEE3),
    surfaceGlass: Color(0xC7FBF8F1),
    glassBorder: Color(0x8CFFFFFF),
    inkPrimary: Color(0xFF1A1816),
    inkSecondary: Color(0xFF544E47),
    inkMuted: Color(0xFF6D665E),
    accent: Color(0xFFE65C00),
    accentCta: Color(0xFFC44D00),
    onAccent: Color(0xFFFFFFFF),
    accentInk: Color(0xFFB84700),
    accentSoft: Color(0xFFFCEEE3),
    secondary: Color(0xFF1B365D),
    onSecondary: Color(0xFFFFFFFF),
    borderSubtle: Color(0x171A1816),
    borderStrong: Color(0x331A1816),
    shadowTint: Color(0x123A2818),
    success: Color(0xFF1F6B48),
    successSoft: Color(0xFFE6F2EC),
    warning: Color(0xFF8A5A00),
    warningSoft: Color(0xFFF9F0D6),
    danger: Color(0xFFB42318),
    dangerSoft: Color(0xFFFDECEB),
    sageSurface: Color(0xFFDCE8E3),
    lavenderSurface: Color(0xFFE9E3F2),
    butterSurface: Color(0xFFF7ECC4),
    grainOpacity: 0.025,
    subject: SubjectTokens(
      physics: SubjectTone(
        bg: Color(0xFFFCEEE3),
        fg: Color(0xFF544E47),
        dot: Color(0xFFD95B16),
      ),
      mathematics: SubjectTone(
        bg: Color(0xFFE6F2EC),
        fg: Color(0xFF544E47),
        dot: Color(0xFF2B6E68),
      ),
      computerScience: SubjectTone(
        bg: Color(0xFFE9E3F2),
        fg: Color(0xFF544E47),
        dot: Color(0xFF5E4FA2),
      ),
      interdisciplinary: SubjectTone(
        bg: Color(0xFFF9F0D6),
        fg: Color(0xFF544E47),
        dot: Color(0xFF966D14),
      ),
    ),
  );

  static const dark = KandlyTheme(
    isDark: true,
    surface: Color(0xFF141210),
    surfaceRaised: Color(0xFF1E1B18),
    surfaceSecondary: Color(0xFF191614),
    surfaceSunken: Color(0xFF100E0C),
    surfaceTinted: Color(0xFF2B1D13),
    surfaceGlass: Color(0xC71E1B18),
    glassBorder: Color(0x1FF3EDE2),
    inkPrimary: Color(0xFFF3EDE2),
    inkSecondary: Color(0xFFBEB5AA),
    inkMuted: Color(0xFF999086),
    accent: Color(0xFFFF7A26),
    accentCta: Color(0xFFFF7A26),
    onAccent: Color(0xFF141210),
    accentInk: Color(0xFFFF944D),
    accentSoft: Color(0xFF2B1D13),
    secondary: Color(0xFF8FB4E8),
    onSecondary: Color(0xFF141210),
    borderSubtle: Color(0x1AF3EDE2),
    borderStrong: Color(0x38F3EDE2),
    shadowTint: Color(0x52000000),
    success: Color(0xFF5CC48E),
    successSoft: Color(0xFF162820),
    warning: Color(0xFFE8BF5A),
    warningSoft: Color(0xFF2A2313),
    danger: Color(0xFFF47E75),
    dangerSoft: Color(0xFF301816),
    sageSurface: Color(0xFF1A2826),
    lavenderSurface: Color(0xFF231E2D),
    butterSurface: Color(0xFF2B2516),
    grainOpacity: 0.035,
    subject: SubjectTokens(
      physics: SubjectTone(
        bg: Color(0xFF2B1D13),
        fg: Color(0xFFBEB5AA),
        dot: Color(0xFFFF8A42),
      ),
      mathematics: SubjectTone(
        bg: Color(0xFF162820),
        fg: Color(0xFFBEB5AA),
        dot: Color(0xFF6FC2B8),
      ),
      computerScience: SubjectTone(
        bg: Color(0xFF231E2D),
        fg: Color(0xFFBEB5AA),
        dot: Color(0xFFB2A4E6),
      ),
      interdisciplinary: SubjectTone(
        bg: Color(0xFF2A2313),
        fg: Color(0xFFBEB5AA),
        dot: Color(0xFFE5C366),
      ),
    ),
  );

  static const studyBlue = KandlyTheme(
    isDark: false,
    surface: Color(0xFFF5F8FC),
    surfaceRaised: Color(0xFFFFFFFF),
    surfaceSecondary: Color(0xFFEBF1F8),
    surfaceSunken: Color(0xFFE2EAF4),
    surfaceTinted: Color(0xFFE8F0FE),
    surfaceGlass: Color(0xD6F5F8FC),
    glassBorder: Color(0x99FFFFFF),
    inkPrimary: Color(0xFF132033),
    inkSecondary: Color(0xFF475569),
    inkMuted: Color(0xFF64748B),
    accent: Color(0xFF2563EB),
    accentCta: Color(0xFF1D4ED8),
    onAccent: Color(0xFFFFFFFF),
    accentInk: Color(0xFF1E40AF),
    accentSoft: Color(0xFFE8F0FE),
    secondary: Color(0xFF0F766E),
    onSecondary: Color(0xFFFFFFFF),
    borderSubtle: Color(0x18132033),
    borderStrong: Color(0x33132033),
    shadowTint: Color(0x141E3A8A),
    success: Color(0xFF0F766E),
    successSoft: Color(0xFFE6F4F1),
    warning: Color(0xFF9A5B13),
    warningSoft: Color(0xFFFEF3C7),
    danger: Color(0xFFBE123C),
    dangerSoft: Color(0xFFFFE4E6),
    sageSurface: Color(0xFFDCEEEB),
    lavenderSurface: Color(0xFFEBE8FA),
    butterSurface: Color(0xFFFEF3C7),
    grainOpacity: 0.015,
    subject: SubjectTokens(
      physics: SubjectTone(
        bg: Color(0xFFE8F0FE),
        fg: Color(0xFF334155),
        dot: Color(0xFF2563EB),
      ),
      mathematics: SubjectTone(
        bg: Color(0xFFE6F4F1),
        fg: Color(0xFF334155),
        dot: Color(0xFF0F766E),
      ),
      computerScience: SubjectTone(
        bg: Color(0xFFEDE9FE),
        fg: Color(0xFF334155),
        dot: Color(0xFF6D28D9),
      ),
      interdisciplinary: SubjectTone(
        bg: Color(0xFFFEF3C7),
        fg: Color(0xFF334155),
        dot: Color(0xFFB45309),
      ),
    ),
  );

  static const nordicNight = KandlyTheme(
    isDark: true,
    surface: Color(0xFF141923),
    surfaceRaised: Color(0xFF1D2432),
    surfaceSecondary: Color(0xFF181E2A),
    surfaceSunken: Color(0xFF0F131B),
    surfaceTinted: Color(0xFF1E2D42),
    surfaceGlass: Color(0xCC1D2432),
    glassBorder: Color(0x24E6EDF7),
    inkPrimary: Color(0xFFE6EDF7),
    inkSecondary: Color(0xFFAAB8CE),
    inkMuted: Color(0xFF7D8EA8),
    accent: Color(0xFF6CB4EE),
    accentCta: Color(0xFF6CB4EE),
    onAccent: Color(0xFF0F172A),
    accentInk: Color(0xFF88C0D0),
    accentSoft: Color(0xFF1E2D42),
    secondary: Color(0xFF8FBCBB),
    onSecondary: Color(0xFF0F172A),
    borderSubtle: Color(0x1EE6EDF7),
    borderStrong: Color(0x3AE6EDF7),
    shadowTint: Color(0x60000000),
    success: Color(0xFFA3BE8C),
    successSoft: Color(0xFF1C2B22),
    warning: Color(0xFFEBCB8B),
    warningSoft: Color(0xFF2D2719),
    danger: Color(0xFFBF616A),
    dangerSoft: Color(0xFF311D20),
    sageSurface: Color(0xFF1B2B2D),
    lavenderSurface: Color(0xFF272235),
    butterSurface: Color(0xFF2D281B),
    grainOpacity: 0.025,
    subject: SubjectTokens(
      physics: SubjectTone(
        bg: Color(0xFF1E2D42),
        fg: Color(0xFFAAB8CE),
        dot: Color(0xFF6CB4EE),
      ),
      mathematics: SubjectTone(
        bg: Color(0xFF1A2C2E),
        fg: Color(0xFFAAB8CE),
        dot: Color(0xFF8FBCBB),
      ),
      computerScience: SubjectTone(
        bg: Color(0xFF272235),
        fg: Color(0xFFAAB8CE),
        dot: Color(0xFFB48EAD),
      ),
      interdisciplinary: SubjectTone(
        bg: Color(0xFF2D281B),
        fg: Color(0xFFAAB8CE),
        dot: Color(0xFFEBCB8B),
      ),
    ),
  );

  static const sageForest = KandlyTheme(
    isDark: false,
    surface: Color(0xFFF3F7F4),
    surfaceRaised: Color(0xFFFAFDFB),
    surfaceSecondary: Color(0xFFE9F1EC),
    surfaceSunken: Color(0xFFDFEBE4),
    surfaceTinted: Color(0xFFE3F0EA),
    surfaceGlass: Color(0xD4F3F7F4),
    glassBorder: Color(0x94FFFFFF),
    inkPrimary: Color(0xFF15241E),
    inkSecondary: Color(0xFF43594F),
    inkMuted: Color(0xFF5C7469),
    accent: Color(0xFF2A6F56),
    accentCta: Color(0xFF215A45),
    onAccent: Color(0xFFFFFFFF),
    accentInk: Color(0xFF1D523F),
    accentSoft: Color(0xFFE3F0EA),
    secondary: Color(0xFF264653),
    onSecondary: Color(0xFFFFFFFF),
    borderSubtle: Color(0x1815241E),
    borderStrong: Color(0x3315241E),
    shadowTint: Color(0x1415241E),
    success: Color(0xFF1F6B48),
    successSoft: Color(0xFFDCF2E7),
    warning: Color(0xFF8C5E14),
    warningSoft: Color(0xFFF7ECCE),
    danger: Color(0xFFB42318),
    dangerSoft: Color(0xFFFCE9E7),
    sageSurface: Color(0xFFD5E7DD),
    lavenderSurface: Color(0xFFE6E3F0),
    butterSurface: Color(0xFFF4ECC7),
    grainOpacity: 0.022,
    subject: SubjectTokens(
      physics: SubjectTone(
        bg: Color(0xFFE4EFF2),
        fg: Color(0xFF43594F),
        dot: Color(0xFF264653),
      ),
      mathematics: SubjectTone(
        bg: Color(0xFFE3F0EA),
        fg: Color(0xFF43594F),
        dot: Color(0xFF2A6F56),
      ),
      computerScience: SubjectTone(
        bg: Color(0xFFE8E4F2),
        fg: Color(0xFF43594F),
        dot: Color(0xFF6C5B7B),
      ),
      interdisciplinary: SubjectTone(
        bg: Color(0xFFF4ECC7),
        fg: Color(0xFF43594F),
        dot: Color(0xFF9A6B1A),
      ),
    ),
  );

  static const academicSepia = KandlyTheme(
    isDark: false,
    surface: Color(0xFFF4ECD8),
    surfaceRaised: Color(0xFFFAF4E6),
    surfaceSecondary: Color(0xFFECE1C7),
    surfaceSunken: Color(0xFFE4D6B8),
    surfaceTinted: Color(0xFFEFE0C9),
    surfaceGlass: Color(0xD4F4ECD8),
    glassBorder: Color(0x88FFFDF6),
    inkPrimary: Color(0xFF2C2119),
    inkSecondary: Color(0xFF5C4B3C),
    inkMuted: Color(0xFF7A6A55),
    accent: Color(0xFF8C3B24),
    accentCta: Color(0xFF77301C),
    onAccent: Color(0xFFFFFFFF),
    accentInk: Color(0xFF6E2B18),
    accentSoft: Color(0xFFEFE0C9),
    secondary: Color(0xFF2B4560),
    onSecondary: Color(0xFFFFFFFF),
    borderSubtle: Color(0x1D2C2119),
    borderStrong: Color(0x382C2119),
    shadowTint: Color(0x182C2119),
    success: Color(0xFF3E6346),
    successSoft: Color(0xFFE5ECDF),
    warning: Color(0xFF8A5A00),
    warningSoft: Color(0xFFF5E6C0),
    danger: Color(0xFFA3261A),
    dangerSoft: Color(0xFFF7DFDC),
    sageSurface: Color(0xFFDFEAD9),
    lavenderSurface: Color(0xFFE8DFEA),
    butterSurface: Color(0xFFF2E2B6),
    grainOpacity: 0.035,
    subject: SubjectTokens(
      physics: SubjectTone(
        bg: Color(0xFFEFE0C9),
        fg: Color(0xFF5C4B3C),
        dot: Color(0xFF8C3B24),
      ),
      mathematics: SubjectTone(
        bg: Color(0xFFE5ECDF),
        fg: Color(0xFF5C4B3C),
        dot: Color(0xFF4A6B52),
      ),
      computerScience: SubjectTone(
        bg: Color(0xFFE8DFEA),
        fg: Color(0xFF5C4B3C),
        dot: Color(0xFF6A4C6B),
      ),
      interdisciplinary: SubjectTone(
        bg: Color(0xFFF2E2B6),
        fg: Color(0xFF5C4B3C),
        dot: Color(0xFF2B4560),
      ),
    ),
  );

  static const sageNight = KandlyTheme(
    isDark: true,
    surface: Color(0xFF101915),
    surfaceRaised: Color(0xFF17231E),
    surfaceSecondary: Color(0xFF131E19),
    surfaceSunken: Color(0xFF0C1310),
    surfaceTinted: Color(0xFF1B2E26),
    surfaceGlass: Color(0xCC17231E),
    glassBorder: Color(0x22E4EFE9),
    inkPrimary: Color(0xFFE6F0EA),
    inkSecondary: Color(0xFFA8BDB2),
    inkMuted: Color(0xFF7B9387),
    accent: Color(0xFF56B88D),
    accentCta: Color(0xFF56B88D),
    onAccent: Color(0xFF0C1511),
    accentInk: Color(0xFF7AD0A9),
    accentSoft: Color(0xFF1B2E26),
    secondary: Color(0xFF7EB6C2),
    onSecondary: Color(0xFF0C1511),
    borderSubtle: Color(0x1DE6F0EA),
    borderStrong: Color(0x3AE6F0EA),
    shadowTint: Color(0x5E000000),
    success: Color(0xFF66C999),
    successSoft: Color(0xFF162B21),
    warning: Color(0xFFE5C169),
    warningSoft: Color(0xFF2B2516),
    danger: Color(0xFFF08178),
    dangerSoft: Color(0xFF311B19),
    sageSurface: Color(0xFF1B2E26),
    lavenderSurface: Color(0xFF221F2D),
    butterSurface: Color(0xFF2B2618),
    grainOpacity: 0.028,
    subject: SubjectTokens(
      physics: SubjectTone(
        bg: Color(0xFF1A2930),
        fg: Color(0xFFA8BDB2),
        dot: Color(0xFF7EB6C2),
      ),
      mathematics: SubjectTone(
        bg: Color(0xFF1B2E26),
        fg: Color(0xFFA8BDB2),
        dot: Color(0xFF56B88D),
      ),
      computerScience: SubjectTone(
        bg: Color(0xFF221F2D),
        fg: Color(0xFFA8BDB2),
        dot: Color(0xFFB39FD6),
      ),
      interdisciplinary: SubjectTone(
        bg: Color(0xFF2B2618),
        fg: Color(0xFFA8BDB2),
        dot: Color(0xFFE5C169),
      ),
    ),
  );

  static const sepiaNight = KandlyTheme(
    isDark: true,
    surface: Color(0xFF1A1511),
    surfaceRaised: Color(0xFF241D17),
    surfaceSecondary: Color(0xFF1F1914),
    surfaceSunken: Color(0xFF14100D),
    surfaceTinted: Color(0xFF2E2219),
    surfaceGlass: Color(0xCC241D17),
    glassBorder: Color(0x22F2E6D3),
    inkPrimary: Color(0xFFF1E6D4),
    inkSecondary: Color(0xFFC5B6A2),
    inkMuted: Color(0xFF978772),
    accent: Color(0xFFD97B59),
    accentCta: Color(0xFFD97B59),
    onAccent: Color(0xFF1A1511),
    accentInk: Color(0xFFE6987B),
    accentSoft: Color(0xFF2E2219),
    secondary: Color(0xFF8AA8C7),
    onSecondary: Color(0xFF1A1511),
    borderSubtle: Color(0x1FF1E6D4),
    borderStrong: Color(0x3AF1E6D4),
    shadowTint: Color(0x60000000),
    success: Color(0xFF7EB587),
    successSoft: Color(0xFF1E2B20),
    warning: Color(0xFFE2BA6B),
    warningSoft: Color(0xFF2E2514),
    danger: Color(0xFFE87E73),
    dangerSoft: Color(0xFF331B18),
    sageSurface: Color(0xFF1F2B21),
    lavenderSurface: Color(0xFF29212D),
    butterSurface: Color(0xFF302717),
    grainOpacity: 0.036,
    subject: SubjectTokens(
      physics: SubjectTone(
        bg: Color(0xFF2E2219),
        fg: Color(0xFFC5B6A2),
        dot: Color(0xFFD97B59),
      ),
      mathematics: SubjectTone(
        bg: Color(0xFF1F2B21),
        fg: Color(0xFFC5B6A2),
        dot: Color(0xFF7EB587),
      ),
      computerScience: SubjectTone(
        bg: Color(0xFF29212D),
        fg: Color(0xFFC5B6A2),
        dot: Color(0xFFB99AC2),
      ),
      interdisciplinary: SubjectTone(
        bg: Color(0xFF302717),
        fg: Color(0xFFC5B6A2),
        dot: Color(0xFF8AA8C7),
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
      grainOpacity: t < 0.5 ? grainOpacity : other.grainOpacity,
      subject: subject.lerp(other.subject, t),
    );
  }
}

extension KandlyThemeContext on BuildContext {
  KandlyTheme get kandly =>
      Theme.of(this).extension<KandlyTheme>() ?? KandlyTheme.light;
}
