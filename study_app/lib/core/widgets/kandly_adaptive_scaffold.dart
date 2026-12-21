import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../di/providers.dart';
import '../theme/app_theme.dart';
import '../theme/appearance_prefs.dart';
import '../theme/kandly_theme.dart';
import 'kandly_glass_bar.dart';
import 'kandly_icons.dart';
import 'paper_grain_overlay.dart';

enum KandlyNavTab { home, notebooks, session, library, tutorial, settings }

class _NavItemData {
  const _NavItemData({
    required this.tab,
    required this.label,
    required this.route,
    required this.glyph,
  });

  final KandlyNavTab tab;
  final String label;
  final String route;
  final KandlyGlyph glyph;
}

const _primaryNavItems = <_NavItemData>[
  _NavItemData(
    tab: KandlyNavTab.home,
    label: 'Hoy',
    route: '/',
    glyph: KandlyGlyph.today,
  ),
  _NavItemData(
    tab: KandlyNavTab.notebooks,
    label: 'Cuadernos',
    route: '/notebooks',
    glyph: KandlyGlyph.notebooks,
  ),
  _NavItemData(
    tab: KandlyNavTab.session,
    label: 'Sesión',
    route: '/session',
    glyph: KandlyGlyph.session,
  ),
  _NavItemData(
    tab: KandlyNavTab.library,
    label: 'Biblioteca',
    route: '/library',
    glyph: KandlyGlyph.library,
  ),
];

const _utilityNavItems = <_NavItemData>[
  _NavItemData(
    tab: KandlyNavTab.tutorial,
    label: 'Guía',
    route: '/tutorial',
    glyph: KandlyGlyph.guide,
  ),
  _NavItemData(
    tab: KandlyNavTab.settings,
    label: 'Ajustes',
    route: '/settings',
    glyph: KandlyGlyph.settings,
  ),
];

/// Compact-width header shortcut icons for `Guía`, `Ajustes`, and light↔dark
/// theme toggle (hidden on regular width where the sidebar footer hosts them).
class KandlyCompactHeaderActions extends ConsumerWidget {
  const KandlyCompactHeaderActions({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (MediaQuery.sizeOf(context).width >= 900) {
      return const SizedBox.shrink();
    }
    final k = context.kandly;
    final nextToggleLabel =
        ref.read(kandlyThemeIdProvider.notifier).nextToggleTarget.label;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _CompactHeaderIcon(
          tooltip: 'Guía',
          glyph: KandlyGlyph.guide,
          bg: k.surfaceRaised,
          fg: k.inkSecondary,
          onTap: () => context.go('/tutorial'),
        ),
        const SizedBox(width: 6),
        _CompactHeaderIcon(
          tooltip: 'Cambiar a $nextToggleLabel',
          icon: k.isDark ? CupertinoIcons.sun_max : CupertinoIcons.moon,
          bg: k.surfaceRaised,
          fg: k.accentInk,
          onTap: () async {
            HapticFeedback.selectionClick();
            final nextId =
                await ref.read(kandlyThemeIdProvider.notifier).toggleLightDark();
            await ref
                .read(themeModeProvider.notifier)
                .setMode(nextId.isDark ? ThemeMode.dark : ThemeMode.light);
          },
        ),
        const SizedBox(width: 6),
        _CompactHeaderIcon(
          tooltip: 'Ajustes',
          glyph: KandlyGlyph.settings,
          bg: k.surfaceRaised,
          fg: k.inkSecondary,
          onTap: () => context.go('/settings'),
        ),
      ],
    );
  }
}

class _CompactHeaderIcon extends StatelessWidget {
  const _CompactHeaderIcon({
    required this.tooltip,
    this.icon,
    this.glyph,
    required this.bg,
    required this.fg,
    required this.onTap,
  });

  final String tooltip;
  final IconData? icon;
  final KandlyGlyph? glyph;
  final Color bg;
  final Color fg;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    return IconButton(
      tooltip: tooltip,
      onPressed: onTap,
      style: IconButton.styleFrom(
        minimumSize: const Size(40, 40),
        padding: EdgeInsets.zero,
        backgroundColor: bg,
        side: BorderSide(color: k.borderSubtle),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      icon: glyph != null
          ? KandlyGlyphIcon(glyph: glyph!, size: 18, color: fg)
          : Icon(icon, size: 17, color: fg),
    );
  }
}

/// Adaptive cozy stationery shell harmonized to the active theme family:
/// - Regular width (>= 900): Soft 248 pt sidebar with 4 primary destinations
///   and discreet `Guía`, `Ajustes` & theme controls in the footer.
/// - Compact width (< 900): Floating rounded Liquid Glass dock with the 4
///   primary destinations only.
class KandlyAdaptiveScaffold extends ConsumerWidget {
  const KandlyAdaptiveScaffold({
    super.key,
    required this.activeTab,
    required this.body,
  });

  final KandlyNavTab activeTab;
  final Widget body;

  void _selectTab(BuildContext context, _NavItemData item) {
    if (item.tab != activeTab) {
      HapticFeedback.selectionClick();
    }
    context.go(item.route);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final k = context.kandly;
    final themeId = ref.watch(kandlyThemeIdProvider);

    return PaperGrainOverlay(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isRegular = constraints.maxWidth >= 900;
          if (isRegular) {
            return Scaffold(
              backgroundColor: Colors.transparent,
              body: Row(
                children: [
                  _Sidebar(
                    activeTab: activeTab,
                    themeLabel: themeId.label,
                    nextToggleLabel: ref
                        .read(kandlyThemeIdProvider.notifier)
                        .nextToggleTarget
                        .label,
                    onSelect: (item) => _selectTab(context, item),
                    onToggleTheme: () async {
                      HapticFeedback.selectionClick();
                      final nextId = await ref
                          .read(kandlyThemeIdProvider.notifier)
                          .toggleLightDark();
                      await ref.read(themeModeProvider.notifier).setMode(
                            nextId.isDark ? ThemeMode.dark : ThemeMode.light,
                          );
                    },
                  ),
                  VerticalDivider(width: 1, thickness: 1, color: k.borderSubtle),
                  Expanded(child: body),
                ],
              ),
            );
          }

          return Scaffold(
            backgroundColor: Colors.transparent,
            body: body,
            bottomNavigationBar: _FloatingBottomDock(
              activeTab: activeTab,
              onSelect: (item) => _selectTab(context, item),
            ),
          );
        },
      ),
    );
  }
}

class _Sidebar extends StatelessWidget {
  const _Sidebar({
    required this.activeTab,
    required this.themeLabel,
    required this.nextToggleLabel,
    required this.onSelect,
    required this.onToggleTheme,
  });

  final KandlyNavTab activeTab;
  final String themeLabel;
  final String nextToggleLabel;
  final ValueChanged<_NavItemData> onSelect;
  final VoidCallback onToggleTheme;

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      width: 248,
      color: k.surfaceSecondary,
      child: SafeArea(
        right: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 20, 14, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Brand header with transparent botanical Kandly logo
              Padding(
                padding: const EdgeInsets.fromLTRB(6, 2, 8, 22),
                child: Row(
                  children: [
                    SizedBox(
                      width: 44,
                      height: 44,
                      child: ColorFiltered(
                        colorFilter: ColorFilter.mode(
                          k.isDark ? k.inkPrimary : const Color(0xFF26384B),
                          BlendMode.srcIn,
                        ),
                        child: Image.asset(
                          'assets/branding/kandly_logo.png',
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Kandly',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.headlineMedium?.copyWith(
                          fontFamily: AppTheme.fontDisplay,
                          fontWeight: FontWeight.w800,
                          height: 1.08,
                          color: k.inkPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // 4 Primary destinations
              Expanded(
                child: ListView.separated(
                  itemCount: _primaryNavItems.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 6),
                  itemBuilder: (context, idx) {
                    final item = _primaryNavItems[idx];
                    final selected = item.tab == activeTab;

                    return Semantics(
                      button: true,
                      selected: selected,
                      label: item.label,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(18),
                        onTap: () => onSelect(item),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          constraints: const BoxConstraints(minHeight: 48),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: selected
                                ? k.surfaceRaised
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: selected
                                  ? k.accent.withValues(alpha: 0.25)
                                  : Colors.transparent,
                              width: 1.1,
                            ),
                            boxShadow: selected ? k.elevationSoft : null,
                          ),
                          child: Row(
                            children: [
                              if (selected)
                                Container(
                                  width: 32,
                                  height: 32,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: k.accentSoft,
                                    borderRadius: BorderRadius.circular(11),
                                    border: Border.all(
                                      color: k.accentInk.withValues(alpha: 0.18),
                                    ),
                                  ),
                                  child: KandlyGlyphIcon(
                                    glyph: item.glyph,
                                    size: 18,
                                    color: k.accentInk,
                                    accentColor: k.accent,
                                    filled: true,
                                  ),
                                )
                              else
                                SizedBox(
                                  width: 32,
                                  height: 32,
                                  child: Center(
                                    child: KandlyGlyphIcon(
                                      glyph: item.glyph,
                                      size: 19,
                                      color: k.inkSecondary,
                                      accentColor: k.accent,
                                    ),
                                  ),
                                ),
                              const SizedBox(width: 11),
                              Expanded(
                                child: Text(
                                  item.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontFamily: AppTheme.fontDisplay,
                                    fontSize: 15.5,
                                    color: selected
                                        ? k.inkPrimary
                                        : k.inkSecondary,
                                    fontWeight: selected
                                        ? FontWeight.w800
                                        : FontWeight.w600,
                                  ),
                                ),
                              ),
                              if (selected)
                                Container(
                                  width: 6,
                                  height: 6,
                                  margin: const EdgeInsets.only(right: 4),
                                  decoration: BoxDecoration(
                                    color: k.accent,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),

              Divider(color: k.borderSubtle),
              const SizedBox(height: 10),

              // Footer utility buttons: Guía & Ajustes
              Row(
                children: [
                  for (var i = 0; i < _utilityNavItems.length; i++) ...[
                    if (i > 0) const SizedBox(width: 8),
                    Expanded(
                      child: () {
                        final item = _utilityNavItems[i];
                        final selected = item.tab == activeTab;
                        return Semantics(
                          button: true,
                          selected: selected,
                          label: item.label,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: () => onSelect(item),
                            child: Container(
                              constraints: const BoxConstraints(minHeight: 40),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: selected
                                    ? k.accentSoft
                                    : k.surfaceRaised.withValues(alpha: 0.72),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: selected
                                      ? k.accent.withValues(alpha: 0.3)
                                      : k.borderSubtle,
                                ),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  KandlyGlyphIcon(
                                    glyph: item.glyph,
                                    size: 16,
                                    color: selected
                                        ? k.accentInk
                                        : k.inkSecondary,
                                    accentColor: k.accent,
                                    filled: selected,
                                  ),
                                  const SizedBox(width: 5),
                                  Flexible(
                                    child: Text(
                                      item.label,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontFamily: AppTheme.fontDisplay,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: selected
                                            ? k.inkPrimary
                                            : k.inkSecondary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }(),
                    ),
                  ],
                ],
              ),

              const SizedBox(height: 10),

              // Active theme family indicator + quick Light↔Dark switch
              Container(
                padding: const EdgeInsets.fromLTRB(10, 4, 4, 4),
                decoration: BoxDecoration(
                  color: k.surfaceRaised.withValues(alpha: 0.78),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: k.borderSubtle),
                ),
                child: Row(
                  children: [
                    _MiniPaletteDots(theme: k),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        themeLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodySmall?.copyWith(
                          color: k.inkSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Cambiar a $nextToggleLabel',
                      constraints: const BoxConstraints(
                        minWidth: 38,
                        minHeight: 38,
                      ),
                      padding: EdgeInsets.zero,
                      icon: Icon(
                        k.isDark
                            ? CupertinoIcons.sun_max_fill
                            : CupertinoIcons.moon_fill,
                        size: 16,
                        color: k.accentInk,
                      ),
                      onPressed: onToggleTheme,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniPaletteDots extends StatelessWidget {
  const _MiniPaletteDots({required this.theme});

  final KandlyTheme theme;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final c in [theme.accent, theme.accentSoft, theme.secondary])
          Container(
            width: 9,
            height: 9,
            margin: const EdgeInsets.only(right: 2.5),
            decoration: BoxDecoration(
              color: c,
              shape: BoxShape.circle,
              border: Border.all(color: theme.borderStrong, width: 0.6),
            ),
          ),
      ],
    );
  }
}

class _FloatingBottomDock extends StatelessWidget {
  const _FloatingBottomDock({
    required this.activeTab,
    required this.onSelect,
  });

  final KandlyNavTab activeTab;
  final ValueChanged<_NavItemData> onSelect;

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    final bottomPad = MediaQuery.paddingOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(14, 0, 14, bottomPad > 0 ? bottomPad : 10),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          boxShadow: k.elevationFloating,
        ),
        child: KandlyGlassBar(
          borderRadius: BorderRadius.circular(28),
          topBorder: true,
          bottomBorder: true,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Row(
            children: [
              for (final item in _primaryNavItems)
                Expanded(
                  child: () {
                    final selected = item.tab == activeTab;
                    final fg = selected ? k.accentInk : k.inkMuted;
                    return Semantics(
                      button: true,
                      selected: selected,
                      label: item.label,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(20),
                        onTap: () => onSelect(item),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          constraints: const BoxConstraints(minHeight: 50),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color:
                                selected ? k.accentSoft : Colors.transparent,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              KandlyGlyphIcon(
                                glyph: item.glyph,
                                size: 22,
                                color: fg,
                                accentColor: k.accent,
                                filled: selected,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                item.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontFamily: AppTheme.fontDisplay,
                                  fontSize: 11.5,
                                  color: selected ? k.inkPrimary : k.inkMuted,
                                  fontWeight: selected
                                      ? FontWeight.w800
                                      : FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }(),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
