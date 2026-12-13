import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/di/providers.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/appearance_prefs.dart';
import 'core/theme/kandly_theme.dart';

class KandlyApp extends ConsumerStatefulWidget {
  const KandlyApp({super.key});

  @override
  ConsumerState<KandlyApp> createState() => _KandlyAppState();
}

class _KandlyAppState extends ConsumerState<KandlyApp> {
  late final _router = createAppRouter();

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(themeModeProvider);
    final themeId = ref.watch(kandlyThemeIdProvider);

    final useSystemSplit =
        themeMode == ThemeMode.system &&
        (themeId == KandlyThemeId.paperLight || themeId == KandlyThemeId.inkDark);

    final resolvedTheme = AppTheme.forThemeId(themeId);

    return MaterialApp.router(
      title: 'Kandly',
      debugShowCheckedModeBanner: false,
      themeMode: useSystemSplit
          ? ThemeMode.system
          : (themeId.isDark ? ThemeMode.dark : ThemeMode.light),
      theme: useSystemSplit ? AppTheme.light() : resolvedTheme,
      darkTheme: useSystemSplit ? AppTheme.dark() : resolvedTheme,
      routerConfig: _router,
    );
  }
}
