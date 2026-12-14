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
import 'paper_grain_overlay.dart';

enum KandlyNavTab { home, notebooks, session, library, tutorial, settings }

class _NavItemData {
  const _NavItemData({
    required this.tab,
    required this.label,
    required this.route,
    required this.icon,
    required this.activeIcon,
  });

  final KandlyNavTab tab;
  final String label;
  final String route;
  final IconData icon;
  final IconData activeIcon;
}

const _navItems = <_NavItemData>[
  _NavItemData(
    tab: KandlyNavTab.home,
    label: 'Hoy',
    route: '/',
    icon: CupertinoIcons.book,
    activeIcon: CupertinoIcons.book_fill,
  ),
  _NavItemData(
    tab: KandlyNavTab.notebooks,
    label: 'Cuadernos',
    route: '/notebooks',
    icon: CupertinoIcons.doc_richtext,
    activeIcon: CupertinoIcons.doc_richtext,
  ),
  _NavItemData(
    tab: KandlyNavTab.session,
    label: 'Sesión',
    route: '/session',
    icon: CupertinoIcons.bolt,
    activeIcon: CupertinoIcons.bolt_fill,
  ),
  _NavItemData(
    tab: KandlyNavTab.library,
    label: 'Biblioteca',
    route: '/library',
    icon: CupertinoIcons.square_stack_3d_up,
    activeIcon: CupertinoIcons.square_stack_3d_up_fill,
  ),
  _NavItemData(
    tab: KandlyNavTab.tutorial,
    label: 'Guía',
    route: '/tutorial',
    icon: CupertinoIcons.compass,
    activeIcon: CupertinoIcons.compass_fill,
  ),
  _NavItemData(
    tab: KandlyNavTab.settings,
    label: 'Ajustes',
    route: '/settings',
    icon: CupertinoIcons.slider_horizontal_3,
    activeIcon: CupertinoIcons.slider_horizontal_3,
  ),
];

/// Adaptive iPadOS navigation shell:
/// - Regular width (>= 900): NavigationSplitView-style 240 pt sidebar.
/// - Compact width (< 900): Clean bottom Liquid Glass tab bar.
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
    final themeMode = ref.watch(themeModeProvider);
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
                    themeMode: themeMode,
                    themeLabel: themeId.label,
                    nextToggleLabel:
                        ref
                            .read(kandlyThemeIdProvider.notifier)
                            .nextToggleTarget
                            .label,
                    onSelect: (item) => _selectTab(context, item),
                    onToggleTheme: () async {
                      HapticFeedback.selectionClick();
                      final nextId = await ref
                          .read(kandlyThemeIdProvider.notifier)
                          .toggleLightDark();
                      await ref
                          .read(themeModeProvider.notifier)
                          .setMode(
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
            bottomNavigationBar: _BottomTabBar(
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
    required this.themeMode,
    required this.themeLabel,
    required this.nextToggleLabel,
    required this.onSelect,
    required this.onToggleTheme,
  });

  final KandlyNavTab activeTab;
  final ThemeMode themeMode;
  final String themeLabel;
  final String nextToggleLabel;
  final ValueChanged<_NavItemData> onSelect;
  final VoidCallback onToggleTheme;

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      width: 240,
      color: k.surfaceSecondary,
      child: SafeArea(
        right: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 20, 14, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 4, 10, 20),
                child: Row(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        color: k.surfaceRaised,
                        borderRadius: BorderRadius.circular(9),
                        border: Border.all(color: k.borderSubtle),
                      ),
                      child: Image.asset(
                        'assets/branding/kandly_logo.png',
                        fit: BoxFit.contain,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Kandly',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.titleLarge?.copyWith(
                              fontFamily: AppTheme.fontDisplay,
                              fontWeight: FontWeight.w600,
                              height: 1.1,
                            ),
                          ),
                          Text(
                            'ATELIER EDITORIAL',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.labelSmall?.copyWith(
                              fontSize: 9.5,
                              letterSpacing: 1.2,
                              color: k.inkMuted,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView.separated(
                  itemCount: _navItems.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 4),
                  itemBuilder: (context, idx) {
                    final item = _navItems[idx];
                    final selected = item.tab == activeTab;
                    return Semantics(
                      button: true,
                      selected: selected,
                      label: item.label,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => onSelect(item),
                        child: Container(
                          constraints: const BoxConstraints(minHeight: 44),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: selected
                                ? k.surfaceRaised
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(11),
                            border: selected
                                ? Border.all(color: k.borderSubtle)
                                : null,
                          ),
                          child: Row(
                            children: [
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 160),
                                width: 3,
                                height: selected ? 18 : 0,
                                margin: const EdgeInsets.only(right: 9),
                                decoration: BoxDecoration(
                                  color: k.accent,
                                  borderRadius: BorderRadius.circular(99),
                                ),
                              ),
                              Icon(
                                selected ? item.activeIcon : item.icon,
                                size: 19,
                                color:
                                    selected ? k.accentInk : k.inkSecondary,
                              ),
                              const SizedBox(width: 11),
                              Expanded(
                                child: Text(
                                  item.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: textTheme.bodyMedium?.copyWith(
                                    color: selected
                                        ? k.inkPrimary
                                        : k.inkSecondary,
                                    fontWeight: selected
                                        ? FontWeight.w600
                                        : FontWeight.w500,
                                  ),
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
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        themeLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodySmall?.copyWith(
                          color: k.inkSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Cambiar a $nextToggleLabel',
                      constraints: const BoxConstraints(
                        minWidth: 44,
                        minHeight: 44,
                      ),
                      icon: Icon(
                        k.isDark
                            ? CupertinoIcons.sun_max
                            : CupertinoIcons.moon,
                        size: 18,
                        color: k.inkSecondary,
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

class _BottomTabBar extends StatelessWidget {
  const _BottomTabBar({
    required this.activeTab,
    required this.onSelect,
  });

  final KandlyNavTab activeTab;
  final ValueChanged<_NavItemData> onSelect;

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    final textTheme = Theme.of(context).textTheme;

    return KandlyGlassBar(
      padding: EdgeInsets.only(
        left: 8,
        right: 8,
        top: 6,
        bottom: 6 + MediaQuery.paddingOf(context).bottom,
      ),
      child: Row(
        children: [
          for (final item in _navItems)
            Expanded(
              child: Semantics(
                button: true,
                selected: item.tab == activeTab,
                label: item.label,
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => onSelect(item),
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 48),
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          item.tab == activeTab ? item.activeIcon : item.icon,
                          size: 22,
                          color: item.tab == activeTab
                              ? k.accentInk
                              : k.inkMuted,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          item.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.labelSmall?.copyWith(
                            color: item.tab == activeTab
                                ? k.accentInk
                                : k.inkMuted,
                            fontWeight: item.tab == activeTab
                                ? FontWeight.w600
                                : FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
