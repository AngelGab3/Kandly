import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/providers.dart';
import '../../../core/platform/mac_local_discovery.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/appearance_prefs.dart';
import '../../../core/theme/kandly_theme.dart';
import '../../../core/widgets/kandly_adaptive_scaffold.dart';
import '../../../core/widgets/kandly_grouped_list.dart';
import '../../../core/widgets/kandly_switch.dart';
import '../../session/domain/study_models.dart';
import '../../tutorial/tutorial_screen.dart';
import '../../notebooks/presentation/tool_popovers.dart';
import 'settings_backend_section.dart';
import 'settings_sync_reminder_section.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  late TextEditingController _localUrlCtrl;
  late TextEditingController _bridgeTokenCtrl;
  final MacLocalDiscoveryService _macDiscovery = MacLocalDiscoveryService();

  late BackendMode _mode;
  bool? _healthOk;
  int _pendingSyncCount = 0;
  bool _notifEnabled = false;
  int _notifHour = 9;
  int _notifMinute = 0;
  bool _discoveringMacs = false;
  List<DiscoveredMacServer> _discoveredMacs = const [];
  String? _statusMsg;

  @override
  void initState() {
    super.initState();
    final cfg = ref.read(backendRepositoryProvider).config;
    _mode = cfg.mode;
    _localUrlCtrl = TextEditingController(text: cfg.localBaseUrl);
    _bridgeTokenCtrl = TextEditingController();
    Future.microtask(_loadDiagnostics);
  }

  Future<void> _loadDiagnostics() async {
    final repo = ref.read(backendRepositoryProvider);
    final notifs = ref.read(localNotificationServiceProvider);
    final tokenStore = ref.read(tokenStoreProvider);
    final health = await repo.checkHealth();
    final pending = await repo.pendingQueueCount();
    final pref = await notifs.loadPreference();
    final bridgeToken = await tokenStore.readBridgeToken();
    if (!mounted) return;
    setState(() {
      _healthOk = health;
      _pendingSyncCount = pending;
      _notifEnabled = pref.enabled;
      _notifHour = pref.hour;
      _notifMinute = pref.minute;
      _bridgeTokenCtrl.text = bridgeToken;
    });
  }

  @override
  void dispose() {
    _localUrlCtrl.dispose();
    _bridgeTokenCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveConnection({BackendMode? overrideMode}) async {
    final nextMode = overrideMode ?? _mode;
    final repo = ref.read(backendRepositoryProvider);
    await ref
        .read(tokenStoreProvider)
        .saveBridgeToken(_bridgeTokenCtrl.text.trim());
    await repo.updateConfig(
      repo.config.copyWith(
        mode: nextMode,
        localBaseUrl: _localUrlCtrl.text.trim(),
      ),
    );
    final ok = await repo.checkHealth();
    if (ok && nextMode == BackendMode.localMac) {
      await ref.read(notebookRepositoryProvider).flushPendingOps();
      await repo.flushPendingQueue();
    }
    if (!mounted) return;
    setState(() {
      _mode = nextMode;
      _healthOk = ok;
      _statusMsg = ok
          ? (nextMode == BackendMode.localMac
              ? 'Conectado y sincronizado con tu Mac.'
              : 'Configuración guardada correctamente.')
          : 'Configuración guardada (servidor de Mac no accesible ahora).';
    });
    ref.invalidate(homeMetricsProvider);
    ref.invalidate(dueCardsPreviewProvider);
  }

  Future<void> _discoverMacs() async {
    setState(() {
      _discoveringMacs = true;
      _statusMsg = null;
    });
    final found = await _macDiscovery.discoverServers();
    if (!mounted) return;
    setState(() {
      _discoveringMacs = false;
      _discoveredMacs = found;
      if (found.isEmpty) {
        _statusMsg =
            'No se encontraron Macs en la red Wi-Fi. Abre "Conectar_Kandly_Mac" en tu Mac o escanea el QR.';
      }
    });
  }

  Future<void> _scanMacQr() async {
    final conn = await _macDiscovery.scanMacQrConnection();
    if (!mounted) return;
    if (conn == null || conn.url.isEmpty) {
      setState(() {
        _statusMsg =
            'No se leyó ningún código QR válido. Si estás en escritorio, usa "Buscar Mac en Wi-Fi" o "Ingresar dirección manual".';
      });
      return;
    }
    _localUrlCtrl.text = conn.url;
    if (conn.token != null && conn.token!.isNotEmpty) {
      _bridgeTokenCtrl.text = conn.token!;
    }
    await _saveConnection(overrideMode: BackendMode.localMac);
  }

  Future<void> _pickReminderTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: _notifHour, minute: _notifMinute),
    );
    if (picked == null || !mounted) return;
    final notifs = ref.read(localNotificationServiceProvider);
    final updated = await notifs.configureDailyReminder(
      enabled: _notifEnabled,
      hour: picked.hour,
      minute: picked.minute,
    );
    if (!mounted) return;
    setState(() {
      _notifHour = updated.hour;
      _notifMinute = updated.minute;
      _statusMsg =
          'Hora del recordatorio actualizada a ${updated.hour.toString().padLeft(2, '0')}:${updated.minute.toString().padLeft(2, '0')}.';
    });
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
    final localOnlyNoAi = ref.watch(localOnlyNoAiProvider);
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

                // Conexión Local con tu Mac (QR + Bonjour + Manual) & Modo sin IA
                SettingsBackendSection(
                  mode: _mode,
                  localUrlCtrl: _localUrlCtrl,
                  bridgeTokenCtrl: _bridgeTokenCtrl,
                  localOnlyNoAi: localOnlyNoAi,
                  healthOk: _healthOk,
                  discoveringMacs: _discoveringMacs,
                  discoveredMacs: _discoveredMacs,
                  onDiscoverMacs: _discoverMacs,
                  onScanQr: _scanMacQr,
                  onConnectDiscoveredMac: (mac) {
                    _localUrlCtrl.text = mac.url;
                    _saveConnection(overrideMode: BackendMode.localMac);
                  },
                  onDisconnectMac: () =>
                      _saveConnection(overrideMode: BackendMode.directGemini),
                  onToggleLocalOnlyNoAi: (v) async {
                    await ref.read(localOnlyNoAiProvider.notifier).setEnabled(v);
                    if (mounted) {
                      setState(() {
                        _statusMsg = v
                            ? 'Modo 100% local (sin IA) activado.'
                            : 'Modo 100% local (sin IA) desactivado.';
                      });
                    }
                  },
                  onSaveConnection: () =>
                      _saveConnection(overrideMode: BackendMode.localMac),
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
                    KandlyGroupedRow(
                      leading: Icon(
                        CupertinoIcons.volume_up,
                        size: 20,
                        color: k.inkSecondary,
                      ),
                      title: Text(
                        'Sonidos de escritura y herramientas',
                        style: textTheme.bodyLarge?.copyWith(fontSize: 16),
                      ),
                      subtitle: Text(
                        'Perfil acústico distinto por herramienta (lápiz, pluma, pincel, resaltador, borrador).',
                        style: textTheme.bodySmall,
                      ),
                      trailing: KandlySwitch(
                        value: ref.watch(writingSoundEnabledProvider),
                        onChanged: (v) => ref
                            .read(writingSoundEnabledProvider.notifier)
                            .setEnabled(v),
                        semanticLabel: 'Sonidos de escritura y herramientas',
                      ),
                    ),
                    if (ref.watch(writingSoundEnabledProvider))
                      const Padding(
                        padding: EdgeInsets.fromLTRB(16, 4, 16, 14),
                        child: WritingSoundControls(),
                      ),
                  ],
                ),
                const SizedBox(height: 24),

                // Sincronización y recordatorios
                SettingsSyncReminderSection(
                  pendingSyncCount: _pendingSyncCount,
                  notifEnabled: _notifEnabled,
                  notifHour: _notifHour,
                  notifMinute: _notifMinute,
                  supportsNativeScheduling: notifs.supportsNativeScheduling,
                  onPickNotifTime: _pickReminderTime,
                  onFlushSync: () async {
                    final nbFlushed = await ref
                        .read(notebookRepositoryProvider)
                        .flushPendingOps();
                    final count = await ref
                        .read(backendRepositoryProvider)
                        .flushPendingQueue();
                    await _loadDiagnostics();
                    if (!mounted) return;
                    setState(
                      () => _statusMsg =
                          'Sincronizados ${nbFlushed + count} elemento(s).',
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
    final w = MediaQuery.sizeOf(context).width;
    final cols = w >= 720 ? 4 : 2;
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: cols,
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: cols >= 4 ? 0.98 : 1.25,
      children: [
        for (final id in KandlyThemeId.values)
          () {
            final t = KandlyTheme.forId(id);
            final isSel = id == selected;
            return Semantics(
              button: true,
              selected: isSel,
              label: id.label,
              child: GestureDetector(
                onTap: () => onSelect(id),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: t.surface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isSel ? t.accentCta : t.borderStrong,
                      width: isSel ? 2.4 : 1.1,
                    ),
                    boxShadow: isSel
                        ? [
                            BoxShadow(
                              color: t.accentCta.withValues(alpha: 0.25),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ]
                        : null,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Mini stationery desk scene preview
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(7),
                          decoration: BoxDecoration(
                            color: t.surfaceSecondary,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: t.borderSubtle),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  for (final dot in [
                                    t.accent,
                                    t.accentSoft,
                                    t.secondary,
                                  ])
                                    Container(
                                      width: 10,
                                      height: 10,
                                      margin: const EdgeInsets.only(right: 4),
                                      decoration: BoxDecoration(
                                        color: dot,
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: t.borderStrong,
                                          width: 0.6,
                                        ),
                                      ),
                                    ),
                                  const Spacer(),
                                  if (isSel)
                                    Icon(
                                      CupertinoIcons.checkmark_circle_fill,
                                      size: 16,
                                      color: t.accentCta,
                                    )
                                  else
                                    Icon(
                                      id.isDark
                                          ? CupertinoIcons.moon_fill
                                          : CupertinoIcons.sun_max_fill,
                                      size: 12,
                                      color: t.inkMuted,
                                    ),
                                ],
                              ),
                              // Mini card mockup
                              Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: t.surfaceRaised,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: t.borderSubtle),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Container(
                                        height: 5,
                                        decoration: BoxDecoration(
                                          color: t.inkPrimary.withValues(
                                            alpha: 0.25,
                                          ),
                                          borderRadius:
                                              BorderRadius.circular(999),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Container(
                                      width: 18,
                                      height: 8,
                                      decoration: BoxDecoration(
                                        color: t.accentCta,
                                        borderRadius:
                                            BorderRadius.circular(999),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        id.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: AppTheme.fontDisplay,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: t.inkPrimary,
                        ),
                      ),
                      Text(
                        id.isDark ? 'Nocturno' : 'Claro',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: AppTheme.fontBody,
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: t.inkMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }(),
      ],
    );
  }
}
