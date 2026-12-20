import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/di/providers.dart';
import 'core/router/app_router.dart';
import 'core/sync/pencil_bridge_client.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/appearance_prefs.dart';
import 'core/theme/kandly_theme.dart';
import 'features/notebooks/presentation/mac_capture_sheet.dart';
import 'features/session/domain/study_models.dart';

class KandlyApp extends ConsumerStatefulWidget {
  const KandlyApp({super.key});

  @override
  ConsumerState<KandlyApp> createState() => _KandlyAppState();
}

class _KandlyAppState extends ConsumerState<KandlyApp>
    with WidgetsBindingObserver {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  late final _router = createAppRouter(navigatorKey: _navigatorKey);
  late final PencilBridgeClient _bridgeClient = PencilBridgeClient();
  StreamSubscription<PencilCaptureRequest>? _bridgeSub;
  bool _captureModalOpen = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _bridgeSub = _bridgeClient.requests.listen(_handleCaptureRequest);
    Future.microtask(() => _syncBridgeConfig(ref.read(backendConfigStateProvider)));
  }

  Future<void> _syncBridgeConfig(BackendConfig cfg) async {
    final token = await ref.read(tokenStoreProvider).readBridgeToken();
    if (!mounted) return;
    _bridgeClient.configure(config: cfg, token: token);
  }

  Future<void> _handleCaptureRequest(PencilCaptureRequest request) async {
    if (_captureModalOpen || !mounted) return;
    final ctx = _navigatorKey.currentContext;
    if (ctx == null) return;
    _captureModalOpen = true;
    try {
      await showMacCaptureSheet(
        ctx,
        request: request,
        onSubmit: (fmt, pngBytes, strokes, canvasSize) =>
            _bridgeClient.submitCapture(
              captureId: request.captureId,
              format: fmt,
              pngBytes: pngBytes,
              strokes: strokes,
              canvasSize: canvasSize,
              hint: request.hint,
            ),
        onCancel: () => _bridgeClient.cancelCapture(request.captureId),
      );
    } finally {
      _captureModalOpen = false;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _bridgeClient.setForeground(state == AppLifecycleState.resumed);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _bridgeSub?.cancel();
    unawaited(_bridgeClient.dispose());
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<BackendConfig>(
      backendConfigStateProvider,
      (_, next) => unawaited(_syncBridgeConfig(next)),
    );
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
