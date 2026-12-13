import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../core/theme/appearance_prefs.dart';
import '../../../core/theme/kandly_theme.dart';
import '../../../core/widgets/kandly_adaptive_scaffold.dart';
import '../../../core/widgets/kandly_grouped_list.dart';
import '../../../core/widgets/kandly_segmented_control.dart';
import '../../../core/widgets/kandly_switch.dart';
import '../../session/domain/study_models.dart';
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
  final _sbPassCtrl = TextEditingController();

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
      ),
    );
    final ok = await repo.checkHealth();
    if (!mounted) return;
    setState(() {
      _healthOk = ok;
      _statusMsg = ok
          ? 'Conexión guardada y verificada.'
          : 'Configuración guardada (servidor no accesible ahora).';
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

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(themeModeProvider);
    final reduceTransparency = ref.watch(reduceTransparencyProvider);
    final defaultStylusOnly = ref.watch(defaultStylusOnlyProvider);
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
            constraints: const BoxConstraints(maxWidth: 740),
            child: ListView(
              padding: EdgeInsets.symmetric(
                horizontal: hPad,
                vertical: compact ? 16 : 32,
              ),
              children: [
                Text('Ajustes', style: textTheme.displayLarge),
                const SizedBox(height: 24),

                // Apariencia y accesibilidad
                const KandlySectionHeader(title: 'Apariencia'),
                KandlyGroupedList(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: KandlySegmentedControl<ThemeMode>(
                        selected: themeMode,
                        onSelected: (m) =>
                            ref.read(themeModeProvider.notifier).setMode(m),
                        items: const [
                          KandlySegmentItem(
                            value: ThemeMode.light,
                            label: 'Claro',
                            icon: CupertinoIcons.sun_max,
                          ),
                          KandlySegmentItem(
                            value: ThemeMode.dark,
                            label: 'Oscuro',
                            icon: CupertinoIcons.moon,
                          ),
                          KandlySegmentItem(
                            value: ThemeMode.system,
                            label: 'Sistema',
                            icon: CupertinoIcons.device_laptop,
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

                // Estudio
                const KandlySectionHeader(title: 'Estudio'),
                KandlyGroupedList(
                  children: [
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
                        'Ignora toques con el dedo al escribir en el pizarrón.',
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
                  ],
                ),
                const SizedBox(height: 24),

                // Conexión
                SettingsBackendSection(
                  mode: _mode,
                  localUrlCtrl: _localUrlCtrl,
                  sbUrlCtrl: _sbUrlCtrl,
                  sbAnonCtrl: _sbAnonCtrl,
                  sbEmailCtrl: _sbEmailCtrl,
                  sbPassCtrl: _sbPassCtrl,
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
              ],
            ),
          ),
        ),
      ),
    );
  }
}
