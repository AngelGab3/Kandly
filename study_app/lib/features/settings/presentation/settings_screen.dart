import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/auth/google_auth_service.dart';
import '../../../core/di/providers.dart';
import '../../../core/sync/smart_sync_engine.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/appearance_prefs.dart';
import '../../../core/theme/kandly_theme.dart';
import '../../../core/widgets/kandly_adaptive_scaffold.dart';
import '../../../core/widgets/kandly_grouped_list.dart';
import '../../../core/widgets/kandly_switch.dart';
import '../../session/domain/study_models.dart';
import '../../tutorial/tutorial_screen.dart';
import 'settings_backend_section.dart';
import 'settings_sync_reminder_section.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  late TextEditingController _localUrlCtrl;
  late TextEditingController _sbUrlCtrl;
  late TextEditingController _sbAnonCtrl;
  late TextEditingController _sbEmailCtrl;
  late TextEditingController _geminiKeyCtrl;
  late TextEditingController _geminiModelCtrl;
  late TextEditingController _googleClientIdCtrl;
  final _sbPassCtrl = TextEditingController();
  bool _showGoogleClientConfig = false;
  bool _googleBusy = false;

  late BackendMode _mode;
  bool? _healthOk;
  int _pendingSyncCount = 0;
  bool _notifEnabled = false;
  int _notifHour = 6;
  int _notifMinute = 0;
  String? _statusMsg;

  @override
  void initState() {
    super.initState();
    final cfg = ref.read(backendRepositoryProvider).config;
    _mode = cfg.mode;
    _localUrlCtrl = TextEditingController(text: cfg.localBaseUrl);
    _sbUrlCtrl = TextEditingController(text: cfg.supabaseUrl);
    _sbAnonCtrl = TextEditingController(text: cfg.supabaseAnonKey);
    _sbEmailCtrl = TextEditingController(text: cfg.supabaseUserEmail);
    _geminiKeyCtrl = TextEditingController(text: cfg.geminiApiKey);
    _geminiModelCtrl = TextEditingController(
      text: cfg.geminiModel.isEmpty ? 'gemini-2.5-flash' : cfg.geminiModel,
    );
    _googleClientIdCtrl = TextEditingController(
      text: ref.read(googleAuthProvider.notifier).savedClientId,
    );
    Future.microtask(_loadDiagnostics);
  }

  Future<void> _loadDiagnostics() async {
    final repo = ref.read(backendRepositoryProvider);
    final notifs = ref.read(localNotificationServiceProvider);
    final health = await repo.checkHealth();
    final pending = await repo.pendingQueueCount();
    final pref = await notifs.loadPreference();
    if (!mounted) return;
    setState(() {
      _healthOk = health;
      _pendingSyncCount = pending;
      _notifEnabled = pref.enabled;
      _notifHour = pref.hour;
      _notifMinute = pref.minute;
    });
  }

  @override
  void dispose() {
    _localUrlCtrl.dispose();
    _sbUrlCtrl.dispose();
    _sbAnonCtrl.dispose();
    _sbEmailCtrl.dispose();
    _geminiKeyCtrl.dispose();
    _geminiModelCtrl.dispose();
    _googleClientIdCtrl.dispose();
    _sbPassCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveConnection() async {
    final repo = ref.read(backendRepositoryProvider);
    await repo.updateConfig(
      repo.config.copyWith(
        mode: _mode,
        localBaseUrl: _localUrlCtrl.text.trim(),
        supabaseUrl: _sbUrlCtrl.text.trim(),
        supabaseAnonKey: _sbAnonCtrl.text.trim(),
        supabaseUserEmail: _sbEmailCtrl.text.trim(),
        geminiApiKey: _geminiKeyCtrl.text.trim(),
        geminiModel: _geminiModelCtrl.text.trim().isEmpty
            ? 'gemini-2.5-flash'
            : _geminiModelCtrl.text.trim(),
      ),
    );
    final ok = await repo.checkHealth();
    if (!mounted) return;
    setState(() {
      _healthOk = ok;
      _statusMsg = ok
          ? 'Conexión guardada y verificada correctamente.'
          : 'Configuración guardada (servidor o clave no accesible ahora).';
    });
    ref.invalidate(homeMetricsProvider);
  }

  Future<void> _signInSupabase() async {
    try {
      await ref.read(backendRepositoryProvider).signInSupabase(
            supabaseUrl: _sbUrlCtrl.text.trim(),
            anonKey: _sbAnonCtrl.text.trim(),
            email: _sbEmailCtrl.text.trim(),
            password: _sbPassCtrl.text,
          );
      _sbPassCtrl.clear();
      if (!mounted) return;
      setState(() {
        _mode = BackendMode.supabaseCloud;
        _statusMsg = 'Sesión en Supabase iniciada correctamente.';
      });
      await _loadDiagnostics();
    } catch (e) {
      if (!mounted) return;
      setState(() => _statusMsg = 'Error Supabase: $e');
    }
  }

  Future<void> _connectGoogle() async {
    setState(() {
      _googleBusy = true;
      _statusMsg = null;
    });
    try {
      final session = await ref
          .read(googleAuthProvider.notifier)
          .signIn(clientId: _googleClientIdCtrl.text.trim());
      if (!mounted) return;
      setState(() {
        _statusMsg =
            'Cuenta de Google conectada: ${session.email}. Sincronización inteligente lista.';
      });
      await ref.read(smartSyncProvider.notifier).syncNow();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _statusMsg = '$e';
        if (_googleClientIdCtrl.text.trim().isEmpty) {
          _showGoogleClientConfig = true;
        }
      });
    } finally {
      if (mounted) setState(() => _googleBusy = false);
    }
  }

  Future<void> _syncGoogleDriveNow() async {
    final summary = await ref.read(smartSyncProvider.notifier).syncNow();
    if (!mounted) return;
    if (summary != null) {
      setState(() {
        _statusMsg =
            'Google Drive sincronizado: ${summary.uploadedPages} subida(s), '
            '${summary.downloadedPages} descargada(s), ${summary.skippedUnchangedPages} sin cambios.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final activeThemeId = ref.watch(kandlyThemeIdProvider);
    final syncGraphics = ref.watch(syncGraphicsWithUiThemeProvider);
    final graphicsThemeId = ref.watch(graphicsThemeIdProvider);
    final reduceTransparency = ref.watch(reduceTransparencyProvider);
    final defaultStylusOnly = ref.watch(defaultStylusOnlyProvider);
    final autoShapeEnabled = ref.watch(autoShapeEnabledProvider);
    final visionAutoOcr = ref.watch(appleVisionAutoOcrProvider);
    final googleSession = ref.watch(googleAuthProvider);
    final syncState = ref.watch(smartSyncProvider);
    final driveSyncEnabled = ref.read(googleAuthProvider.notifier).driveSyncEnabled;
    final notifs = ref.read(localNotificationServiceProvider);
    final k = context.kandly;
    final textTheme = Theme.of(context).textTheme;
    final compact = MediaQuery.sizeOf(context).width < 680;
    final hPad = compact ? 16.0 : 40.0;

    return KandlyAdaptiveScaffold(
      activeTab: KandlyNavTab.settings,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: ListView(
              padding: EdgeInsets.symmetric(
                horizontal: hPad,
                vertical: compact ? 16 : 32,
              ),
              children: [
                Text('Ajustes', style: textTheme.displayLarge),
                const SizedBox(height: 24),

                // 6-Theme Editorial Picker + Graphics Palette Sync
                const KandlySectionHeader(
                  title: 'Temas de interfaz y gráficos',
                ),
                KandlyGroupedList(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Tema de la aplicación',
                            style: textTheme.titleSmall,
                          ),
                          const SizedBox(height: 10),
                          _ThemePaletteGrid(
                            selected: activeThemeId,
                            onSelect: (id) {
                              HapticFeedback.selectionClick();
                              ref
                                  .read(kandlyThemeIdProvider.notifier)
                                  .setTheme(id);
                              ref
                                  .read(themeModeProvider.notifier)
                                  .setMode(
                                    id.isDark
                                        ? ThemeMode.dark
                                        : ThemeMode.light,
                                  );
                            },
                          ),
                        ],
                      ),
                    ),
                    KandlyGroupedRow(
                      leading: Icon(
                        CupertinoIcons.chart_bar_square,
                        size: 20,
                        color: k.inkSecondary,
                      ),
                      title: Text(
                        'Sincronizar paleta de gráficos (TikZ y Matplotlib)',
                        style: textTheme.bodyLarge?.copyWith(fontSize: 16),
                      ),
                      subtitle: Text(
                        syncGraphics
                            ? 'Los diagramas generados usan automáticamente "${activeThemeId.label}".'
                            : 'Paleta independiente seleccionada para gráficos: "${graphicsThemeId.label}".',
                        style: textTheme.bodySmall,
                      ),
                      trailing: KandlySwitch(
                        value: syncGraphics,
                        onChanged: (v) => ref
                            .read(syncGraphicsWithUiThemeProvider.notifier)
                            .setSynced(v),
                        semanticLabel: 'Sincronizar paleta de gráficos',
                      ),
                    ),
                    if (!syncGraphics)
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'Paleta independiente para gráficos generados',
                              style: textTheme.titleSmall,
                            ),
                            const SizedBox(height: 10),
                            _ThemePaletteGrid(
                              selected: graphicsThemeId,
                              onSelect: (id) {
                                HapticFeedback.selectionClick();
                                ref
                                    .read(graphicsThemeIdProvider.notifier)
                                    .setTheme(id);
                              },
                            ),
                          ],
                        ),
                      ),
                    KandlyGroupedRow(
                      leading: Icon(
                        CupertinoIcons.square_on_square,
                        size: 20,
                        color: k.inkSecondary,
                      ),
                      title: Text(
                        'Reducir transparencia',
                        style: textTheme.bodyLarge?.copyWith(fontSize: 16),
                      ),
                      subtitle: Text(
                        'Usa paneles sólidos en lugar de desenfoque translúcido.',
                        style: textTheme.bodySmall,
                      ),
                      trailing: KandlySwitch(
                        value: reduceTransparency,
                        onChanged: (v) => ref
                            .read(reduceTransparencyProvider.notifier)
                            .setEnabled(v),
                        semanticLabel: 'Reducir transparencia',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // Cuenta de Google y Sincronización Inteligente (Google Drive)
                const KandlySectionHeader(
                  title: 'Cuenta de Google y Sincronización',
                ),
                KandlyGroupedList(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: googleSession.isSignedIn
                                      ? k.successSoft
                                      : k.accentSoft,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: googleSession.isSignedIn
                                        ? k.success.withValues(alpha: 0.4)
                                        : k.accent.withValues(alpha: 0.35),
                                  ),
                                ),
                                child: Icon(
                                  googleSession.isSignedIn
                                      ? CupertinoIcons.checkmark_shield_fill
                                      : CupertinoIcons.person_crop_circle,
                                  size: 22,
                                  color: googleSession.isSignedIn
                                      ? k.success
                                      : k.accentInk,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      googleSession.isSignedIn
                                          ? googleSession.displayName
                                          : 'Conecta tu cuenta de Google',
                                      style: textTheme.titleSmall?.copyWith(
                                        color: k.inkPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      googleSession.isSignedIn
                                          ? '${googleSession.email} · Google Drive privado'
                                          : 'Sincronización incremental en Google Drive (solo páginas modificadas, SHA-256).',
                                      style: textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          if (!googleSession.isSignedIn) ...[
                            Wrap(
                              spacing: 10,
                              runSpacing: 8,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                FilledButton.icon(
                                  onPressed:
                                      _googleBusy ? null : _connectGoogle,
                                  icon: const Icon(
                                    CupertinoIcons.cloud_upload,
                                    size: 16,
                                  ),
                                  label: Text(
                                    _googleBusy
                                        ? 'Conectando…'
                                        : 'Iniciar sesión con Google',
                                  ),
                                ),
                                TextButton(
                                  onPressed: () => setState(
                                    () => _showGoogleClientConfig =
                                        !_showGoogleClientConfig,
                                  ),
                                  child: Text(
                                    _showGoogleClientConfig
                                        ? 'Ocultar Client ID'
                                        : 'Configurar OAuth Client ID',
                                    style: const TextStyle(fontSize: 13),
                                  ),
                                ),
                              ],
                            ),
                            if (_showGoogleClientConfig) ...[
                              const SizedBox(height: 12),
                              TextField(
                                controller: _googleClientIdCtrl,
                                style: AppTheme.monoData(
                                  context,
                                  color: k.inkPrimary,
                                ),
                                decoration: const InputDecoration(
                                  labelText: 'Google OAuth Client ID (iOS/macOS)',
                                  hintText:
                                      '1234567890-xxxx.apps.googleusercontent.com',
                                ),
                              ),
                            ],
                          ] else ...[
                            Wrap(
                              spacing: 10,
                              runSpacing: 8,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                FilledButton.tonalIcon(
                                  onPressed:
                                      syncState.phase == SmartSyncPhase.syncing
                                          ? null
                                          : _syncGoogleDriveNow,
                                  icon: const Icon(
                                    CupertinoIcons.arrow_2_circlepath,
                                    size: 15,
                                  ),
                                  label: Text(
                                    syncState.phase == SmartSyncPhase.syncing
                                        ? 'Sincronizando…'
                                        : 'Sincronizar Drive ahora',
                                  ),
                                ),
                                OutlinedButton(
                                  onPressed: () async {
                                    await ref
                                        .read(googleAuthProvider.notifier)
                                        .signOut();
                                    if (mounted) {
                                      setState(
                                        () => _statusMsg =
                                            'Sesión de Google cerrada.',
                                      );
                                    }
                                  },
                                  child: const Text('Cerrar sesión'),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (googleSession.isSignedIn)
                      KandlyGroupedRow(
                        leading: Icon(
                          CupertinoIcons.bolt_horizontal_circle,
                          size: 20,
                          color: k.accentInk,
                        ),
                        title: Text(
                          'Sincronización inteligente automática',
                          style: textTheme.bodyLarge?.copyWith(fontSize: 15.5),
                        ),
                        subtitle: Text(
                          'Agrupa trazos cada 3 s y sube únicamente páginas con hash SHA-256 distinto.',
                          style: textTheme.bodySmall,
                        ),
                        trailing: KandlySwitch(
                          value: driveSyncEnabled,
                          onChanged: (v) async {
                            await ref
                                .read(googleAuthProvider.notifier)
                                .setDriveSyncEnabled(v);
                            if (mounted) setState(() {});
                          },
                          semanticLabel: 'Sincronización inteligente automática',
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 24),

                // Estudio & Apple Pencil
                const KandlySectionHeader(title: 'Estudio y Apple Pencil'),
                KandlyGroupedList(
                  children: [
                    KandlyGroupedRow(
                      leading: Icon(
                        CupertinoIcons.doc_text_viewfinder,
                        size: 20,
                        color: k.accentInk,
                      ),
                      title: Text(
                        'OCR manuscrito local (Apple Vision)',
                        style: textTheme.bodyLarge?.copyWith(fontSize: 16),
                      ),
                      subtitle: Text(
                        'Reconoce tus apuntes 100% en tu dispositivo para búsqueda offline sin consumir APIs.',
                        style: textTheme.bodySmall,
                      ),
                      trailing: KandlySwitch(
                        value: visionAutoOcr,
                        onChanged: (v) => ref
                            .read(appleVisionAutoOcrProvider.notifier)
                            .setEnabled(v),
                        semanticLabel: 'OCR manuscrito local Apple Vision',
                      ),
                    ),
                    KandlyGroupedRow(
                      leading: Icon(
                        CupertinoIcons.pencil_outline,
                        size: 20,
                        color: k.inkSecondary,
                      ),
                      title: Text(
                        'Solo Apple Pencil por defecto',
                        style: textTheme.bodyLarge?.copyWith(fontSize: 16),
                      ),
                      subtitle: Text(
                        'El lápiz nunca desplaza la hoja; tus dedos navegan y hacen zoom.',
                        style: textTheme.bodySmall,
                      ),
                      trailing: KandlySwitch(
                        value: defaultStylusOnly,
                        onChanged: (v) => ref
                            .read(defaultStylusOnlyProvider.notifier)
                            .setEnabled(v),
                        semanticLabel: 'Solo Apple Pencil por defecto',
                      ),
                    ),
                    KandlyGroupedRow(
                      leading: Icon(
                        CupertinoIcons.skew,
                        size: 20,
                        color: k.inkSecondary,
                      ),
                      title: Text(
                        'Auto-Formas al mantener quieto (650 ms)',
                        style: textTheme.bodyLarge?.copyWith(fontSize: 16),
                      ),
                      subtitle: Text(
                        'Ajusta rectas, círculos y ejes solo cuando sostienes el lápiz deliberadamente.',
                        style: textTheme.bodySmall,
                      ),
                      trailing: KandlySwitch(
                        value: autoShapeEnabled,
                        onChanged: (v) => ref
                            .read(autoShapeEnabledProvider.notifier)
                            .setEnabled(v),
                        semanticLabel: 'Auto-Formas al mantener quieto',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // Conexión & Direct Gemini BYOK
                SettingsBackendSection(
                  mode: _mode,
                  localUrlCtrl: _localUrlCtrl,
                  sbUrlCtrl: _sbUrlCtrl,
                  sbAnonCtrl: _sbAnonCtrl,
                  sbEmailCtrl: _sbEmailCtrl,
                  sbPassCtrl: _sbPassCtrl,
                  geminiKeyCtrl: _geminiKeyCtrl,
                  geminiModelCtrl: _geminiModelCtrl,
                  healthOk: _healthOk,
                  onModeChanged: (m) => setState(() => _mode = m),
                  onSignInSupabase: _signInSupabase,
                  onSaveConnection: _saveConnection,
                ),
                const SizedBox(height: 24),

                // Sincronización y recordatorios
                SettingsSyncReminderSection(
                  pendingSyncCount: _pendingSyncCount,
                  notifEnabled: _notifEnabled,
                  notifHour: _notifHour,
                  notifMinute: _notifMinute,
                  supportsNativeScheduling: notifs.supportsNativeScheduling,
                  onFlushSync: () async {
                    final count = await ref
                        .read(backendRepositoryProvider)
                        .flushPendingQueue();
                    await _loadDiagnostics();
                    if (!mounted) return;
                    setState(
                      () => _statusMsg = 'Sincronizados $count elemento(s).',
                    );
                  },
                  onClearGraphics: () async {
                    await ref.read(graphicCacheStoreProvider).clear();
                    if (!mounted) return;
                    setState(
                      () => _statusMsg = 'Caché de diagramas limpiado.',
                    );
                  },
                  onToggleNotif: (v) async {
                    final u = await notifs.configureDailyReminder(
                      enabled: v,
                      hour: _notifHour,
                      minute: _notifMinute,
                    );
                    if (mounted) setState(() => _notifEnabled = u.enabled);
                  },
                ),
                const SizedBox(height: 24),

                // Tutorial y Guía para amigos
                const KandlySectionHeader(title: 'Ayuda y Bienvenida'),
                KandlyGroupedList(
                  children: [
                    KandlyGroupedRow(
                      onTap: () => context.go('/tutorial'),
                      leading: Icon(
                        CupertinoIcons.compass,
                        size: 20,
                        color: k.accentInk,
                      ),
                      title: Text(
                        'Abrir Tutorial y Guía de Uso',
                        style: textTheme.bodyLarge?.copyWith(fontSize: 16),
                      ),
                      subtitle: Text(
                        'Manual paso a paso, Cuaderno de Bienvenida e instrucciones para compartir.',
                        style: textTheme.bodySmall,
                      ),
                      trailing: Icon(
                        CupertinoIcons.chevron_right,
                        size: 16,
                        color: k.inkMuted,
                      ),
                    ),
                    KandlyGroupedRow(
                      onTap: () => showOnboardingWalkthrough(context, ref),
                      leading: Icon(
                        CupertinoIcons.play_circle,
                        size: 20,
                        color: k.inkSecondary,
                      ),
                      title: Text(
                        'Volver a ver recorrido de bienvenida',
                        style: textTheme.bodyLarge?.copyWith(fontSize: 16),
                      ),
                      trailing: Icon(
                        CupertinoIcons.chevron_right,
                        size: 16,
                        color: k.inkMuted,
                      ),
                    ),
                  ],
                ),

                if (_statusMsg != null) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: k.surfaceRaised,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: k.borderSubtle),
                    ),
                    child: Text(_statusMsg!, style: textTheme.bodyMedium),
                  ),
                ],
                const SizedBox(height: 32),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ThemePaletteGrid extends StatelessWidget {
  const _ThemePaletteGrid({
    required this.selected,
    required this.onSelect,
  });

  final KandlyThemeId selected;
  final ValueChanged<KandlyThemeId> onSelect;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: MediaQuery.sizeOf(context).width >= 600 ? 3 : 2,
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 1.95,
      children: [
        for (final id in KandlyThemeId.values)
          () {
            final t = KandlyTheme.forId(id);
            final isSel = id == selected;
            return GestureDetector(
              onTap: () => onSelect(id),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: t.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: isSel ? t.accent : t.borderStrong,
                    width: isSel ? 2.4 : 1.0,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 14,
                          height: 14,
                          decoration: BoxDecoration(
                            color: t.accent,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 5),
                        Container(
                          width: 14,
                          height: 14,
                          decoration: BoxDecoration(
                            color: t.secondary,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 5),
                        Container(
                          width: 14,
                          height: 14,
                          decoration: BoxDecoration(
                            color: t.surfaceRaised,
                            shape: BoxShape.circle,
                            border: Border.all(color: t.borderStrong),
                          ),
                        ),
                        const Spacer(),
                        if (isSel)
                          Icon(
                            CupertinoIcons.checkmark_circle_fill,
                            size: 16,
                            color: t.accent,
                          ),
                      ],
                    ),
                    Text(
                      id.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.labelMedium?.copyWith(
                        color: t.inkPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }(),
      ],
    );
  }
}
