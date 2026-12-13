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
    if (s.contains('phys') || s.contains('fís') || s.contains('fis') || s.contains('mech') || s.contains('quant')) {
      return physics;
    }
    if (s.contains('math') || s.contains('mat') || s.contains('alg') || s.contains('geom') || s.contains('calc')) {
      return mathematics;
    }
    if (s.contains('comp') || s.contains('cs') || s.contains('algo') || s.contains('prog') || s.contains('ml')) {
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
    required this.surfaceSunken,
    required this.surfaceTinted,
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
  final Color surfaceSunken;
  final Color surfaceTinted;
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
          blurRadius: 36,
          offset: const Offset(0, 14),
          spreadRadius: -6,
        ),
      ];

  static const light = KandlyTheme(
    isDark: false,
    surface: Color(0xFFFBF8F1),
    surfaceRaised: Color(0xFFFFFDF9),
    surfaceSunken: Color(0xFFF3EDE1),
    surfaceTinted: Color(0xFFF7E3D4),
    inkPrimary: Color(0xFF1A1A1A),
    inkSecondary: Color(0xFF4A443E),
    inkMuted: Color(0xFF6B655F),
    accent: Color(0xFFE65C00),
    accentCta: Color(0xFFBD4B00),
    onAccent: Color(0xFFFFFFFF),
    accentInk: Color(0xFFBD4B00),
    accentSoft: Color(0xFFFFF4EB),
    secondary: Color(0xFF1B365D),
    onSecondary: Color(0xFFFFFFFF),
    borderSubtle: Color(0x1A1A1A1A),
    borderStrong: Color(0x381A1A1A),
    shadowTint: Color(0x143A2818),
    success: Color(0xFF276348),
    successSoft: Color(0xFFDCE8E3),
    warning: Color(0xFF8C6208),
    warningSoft: Color(0xFFF7ECC4),
    danger: Color(0xFFA6241C),
    dangerSoft: Color(0xFFFCE6E3),
    sageSurface: Color(0xFFDCE8E3),
    lavenderSurface: Color(0xFFE9E3F2),
    butterSurface: Color(0xFFF7ECC4),
    grainOpacity: 0.035,
    subject: SubjectTokens(
      physics: SubjectTone(
        bg: Color(0xFFF7E3D4),
        fg: Color(0xFF9E3C00),
        dot: Color(0xFFE65C00),
      ),
      mathematics: SubjectTone(
        bg: Color(0xFFDCE8E3),
        fg: Color(0xFF1B365D),
        dot: Color(0xFF3E6E6A),
      ),
      computerScience: SubjectTone(
        bg: Color(0xFFE9E3F2),
        fg: Color(0xFF4E3E6B),
        dot: Color(0xFF6B5B8A),
      ),
      interdisciplinary: SubjectTone(
        bg: Color(0xFFF7ECC4),
        fg: Color(0xFF735208),
        dot: Color(0xFFB08418),
      ),
    ),
  );

  static const dark = KandlyTheme(
    isDark: true,
    surface: Color(0xFF141210),
    surfaceRaised: Color(0xFF1D1A17),
    surfaceSunken: Color(0xFF0E0C0B),
    surfaceTinted: Color(0xFF281D16),
    inkPrimary: Color(0xFFF3EDE2),
    inkSecondary: Color(0xFFC7BEB4),
    inkMuted: Color(0xFF9E968D),
    accent: Color(0xFFFF7A26),
    accentCta: Color(0xFFFF7A26),
    onAccent: Color(0xFF141210),
    accentInk: Color(0xFFFF9652),
    accentSoft: Color(0xFF2B1D14),
    secondary: Color(0xFF8FB4E8),
    onSecondary: Color(0xFF141210),
    borderSubtle: Color(0x1FF3EDE2),
    borderStrong: Color(0x3DF3EDE2),
    shadowTint: Color(0x59000000),
    success: Color(0xFF74C69D),
    successSoft: Color(0xFF182921),
    warning: Color(0xFFE5C56B),
    warningSoft: Color(0xFF2B2516),
    danger: Color(0xFFF28B82),
    dangerSoft: Color(0xFF331917),
    sageSurface: Color(0xFF1A2826),
    lavenderSurface: Color(0xFF231E2D),
    butterSurface: Color(0xFF2B2516),
    grainOpacity: 0.045,
    subject: SubjectTokens(
      physics: SubjectTone(
        bg: Color(0xFF2F1F16),
        fg: Color(0xFFFFB082),
        dot: Color(0xFFFF7A26),
      ),
      mathematics: SubjectTone(
        bg: Color(0xFF1A2826),
        fg: Color(0xFF85B8B2),
        dot: Color(0xFF85B8B2),
      ),
      computerScience: SubjectTone(
        bg: Color(0xFF231E2D),
        fg: Color(0xFFC4B5E3),
        dot: Color(0xFFB6A6D6),
      ),
      interdisciplinary: SubjectTone(
        bg: Color(0xFF2B2516),
        fg: Color(0xFFE5C56B),
        dot: Color(0xFFE5C56B),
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
      surfaceSunken: Color.lerp(surfaceSunken, other.surfaceSunken, t)!,
      surfaceTinted: Color.lerp(surfaceTinted, other.surfaceTinted, t)!,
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
