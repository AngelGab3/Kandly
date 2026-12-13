import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/kandly_theme.dart';
import '../../../core/widgets/editorial_card.dart';
import '../../../core/widgets/kandly_adaptive_scaffold.dart';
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
    await repo.updateConfig(repo.config.copyWith(
      mode: _mode,
      localBaseUrl: _localUrlCtrl.text.trim(),
      supabaseUrl: _sbUrlCtrl.text.trim(),
      supabaseAnonKey: _sbAnonCtrl.text.trim(),
      supabaseUserEmail: _sbEmailCtrl.text.trim(),
    ));
    final ok = await repo.checkHealth();
    if (!mounted) return;
    setState(() {
      _healthOk = ok;
      _statusMsg = ok
          ? 'Conexión guardada y verificada (/health OK).'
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
        _statusMsg = 'Sesión Supabase iniciada con refresh_token activo.';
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
    final notifs = ref.read(localNotificationServiceProvider);
    final k = context.kandly;

    return KandlyAdaptiveScaffold(
      activeTab: KandlyNavTab.settings,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 780),
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                Text('CONFIGURACIÓN', style: AppTheme.labelMeta(context, color: k.accentInk)),
                const SizedBox(height: 6),
                Text('Preferencias de Kandly', style: Theme.of(context).textTheme.headlineLarge),
                const SizedBox(height: 20),
                EditorialCard(
                  radius: 24,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('APARIENCIA EDITORIAL', style: AppTheme.labelMeta(context, color: k.secondary)),
                      const SizedBox(height: 12),
                      SegmentedButton<ThemeMode>(
                        segments: const [
                          ButtonSegment(value: ThemeMode.light, label: Text('Papel Claro')),
                          ButtonSegment(value: ThemeMode.dark, label: Text('Tinta Oscura')),
                          ButtonSegment(value: ThemeMode.system, label: Text('Sistema')),
                        ],
                        selected: {themeMode},
                        onSelectionChanged: (s) => ref.read(themeModeProvider.notifier).setMode(s.first),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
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
                const SizedBox(height: 16),
                SettingsSyncReminderSection(
                  pendingSyncCount: _pendingSyncCount,
                  notifEnabled: _notifEnabled,
                  notifHour: _notifHour,
                  notifMinute: _notifMinute,
                  supportsNativeScheduling: notifs.supportsNativeScheduling,
                  onFlushSync: () async {
                    final count = await ref.read(backendRepositoryProvider).flushPendingQueue();
                    await _loadDiagnostics();
                    if (!mounted) return;
                    setState(() => _statusMsg = 'Sincronizados $count elemento(s).');
                  },
                  onClearGraphics: () async {
                    await ref.read(graphicCacheStoreProvider).clear();
                    if (!mounted) return;
                    setState(() => _statusMsg = 'Caché de diagramas SVG/PNG limpiado.');
                  },
                  onToggleNotif: (v) async {
                    final u = await notifs.configureDailyReminder(enabled: v, hour: _notifHour, minute: _notifMinute);
                    if (mounted) setState(() => _notifEnabled = u.enabled);
                  },
                ),
                if (_statusMsg != null) ...[
                  const SizedBox(height: 14),
                  Text(_statusMsg!, style: Theme.of(context).textTheme.bodyMedium),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
