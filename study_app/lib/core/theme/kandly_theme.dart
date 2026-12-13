import 'package:flutter/material.dart';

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
