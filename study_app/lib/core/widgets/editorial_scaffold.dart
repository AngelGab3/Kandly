import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../theme/kandly_theme.dart';
import 'editorial_chrome.dart';
import 'paper_grain_overlay.dart';

enum KandlyNavTab { home, session, library, settings }

class EditorialScaffold extends StatelessWidget {
  const EditorialScaffold({
    super.key,
    required this.activeTab,
    required this.body,
    this.floatingActionButton,
    this.trailingAction,
  });

  final KandlyNavTab activeTab;
  final Widget body;
  final Widget? floatingActionButton;
  final Widget? trailingAction;

  void _navigate(BuildContext context, int idx) {
    switch (idx) {
      case 0:
        context.go('/');
      case 1:
        context.go('/session');
      case 2:
        context.go('/library');
      case 3:
        context.go('/settings');
    }
  }

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    final idx = activeTab.index;

    return PaperGrainOverlay(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          if (width >= 1024) {
            return Scaffold(
              backgroundColor: Colors.transparent,
              floatingActionButton: floatingActionButton,
              body: Row(
                children: [
                  SizedBox(
                    width: 96,
                    child: NavigationRail(
                      minWidth: 96,
                      selectedIndex: idx,
                      onDestinationSelected: (i) => _navigate(context, i),
                      labelType: NavigationRailLabelType.all,
                      leading: const Padding(
                        padding: EdgeInsets.only(top: 16, bottom: 20),
                        child: KandlyMonogram(),
                      ),
                      trailing: trailingAction != null
                          ? Expanded(
                              child: Align(
                                alignment: Alignment.bottomCenter,
                                child: Padding(
                                  padding: const EdgeInsets.only(bottom: 16),
                                  child: trailingAction!,
                                ),
                              ),
                            )
                          : null,
                      destinations: const [
                        NavigationRailDestination(
                          icon: Icon(Icons.auto_stories_outlined),
                          selectedIcon: Icon(Icons.auto_stories),
                          label: Text('Hoy'),
                        ),
                        NavigationRailDestination(
                          icon: Icon(Icons.bolt_outlined),
                          selectedIcon: Icon(Icons.bolt),
                          label: Text('Sesión'),
                        ),
                        NavigationRailDestination(
                          icon: Icon(Icons.collections_bookmark_outlined),
                          selectedIcon: Icon(Icons.collections_bookmark),
                          label: Text('Biblioteca'),
                        ),
                        NavigationRailDestination(
                          icon: Icon(Icons.tune_outlined),
                          selectedIcon: Icon(Icons.tune),
                          label: Text('Ajustes'),
                        ),
                      ],
                    ),
                  ),
                  VerticalDivider(width: 1, color: k.borderSubtle),
                  Expanded(child: body),
                ],
              ),
            );
          }

          final isMobile = width < 680;
          return Scaffold(
            backgroundColor: Colors.transparent,
            floatingActionButton: floatingActionButton,
            appBar: AppBar(
              titleSpacing: 16,
              title: Row(
                children: [
                  const KandlyMonogram(compact: true),
                  const SizedBox(width: 10),
                  Text('Kandly', style: Theme.of(context).textTheme.titleLarge),
                  if (!isMobile) ...[
                    const SizedBox(width: 24),
                    TopNavTabPill(label: 'Hoy', active: idx == 0, onTap: () => _navigate(context, 0)),
                    TopNavTabPill(label: 'Sesión', active: idx == 1, onTap: () => _navigate(context, 1)),
                    TopNavTabPill(label: 'Biblioteca', active: idx == 2, onTap: () => _navigate(context, 2)),
                    TopNavTabPill(label: 'Ajustes', active: idx == 3, onTap: () => _navigate(context, 3)),
                  ],
                ],
              ),
              actions: [
                if (trailingAction != null)
                  Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: trailingAction!,
                  ),
              ],
            ),
            body: body,
            bottomNavigationBar: isMobile
                ? NavigationBar(
                    selectedIndex: idx,
                    backgroundColor: k.surfaceRaised,
                    indicatorColor: k.surfaceTinted,
                    onDestinationSelected: (i) => _navigate(context, i),
                    destinations: const [
                      NavigationDestination(
                        icon: Icon(Icons.auto_stories_outlined),
                        selectedIcon: Icon(Icons.auto_stories),
                        label: 'Hoy',
                      ),
                      NavigationDestination(
                        icon: Icon(Icons.bolt_outlined),
                        selectedIcon: Icon(Icons.bolt),
                        label: 'Sesión',
                      ),
                      NavigationDestination(
                        icon: Icon(Icons.collections_bookmark_outlined),
                        selectedIcon: Icon(Icons.collections_bookmark),
                        label: 'Biblioteca',
                      ),
                      NavigationDestination(
                        icon: Icon(Icons.tune_outlined),
                        selectedIcon: Icon(Icons.tune),
                        label: 'Ajustes',
                      ),
                    ],
                  )
                : null,
          );
        },
      ),
    );
  }
}
