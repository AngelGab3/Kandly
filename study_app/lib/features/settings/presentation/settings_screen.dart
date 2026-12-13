import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/providers.dart';
import '../../session/domain/study_models.dart';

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
    final updated = repo.config.copyWith(
      mode: _mode,
      localBaseUrl: _localUrlCtrl.text.trim(),
      supabaseUrl: _sbUrlCtrl.text.trim(),
      supabaseAnonKey: _sbAnonCtrl.text.trim(),
      supabaseUserEmail: _sbEmailCtrl.text.trim(),
    );
    await repo.updateConfig(updated);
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
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.go('/'),
        ),
        title: const Text('Ajustes'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text('Apariencia Editorial', style: theme.textTheme.titleMedium),
              const SizedBox(height: 8),
              SegmentedButton<ThemeMode>(
                segments: const [
                  ButtonSegment(value: ThemeMode.light, label: Text('Papel Claro')),
                  ButtonSegment(value: ThemeMode.dark, label: Text('Tinta Oscura')),
                  ButtonSegment(value: ThemeMode.system, label: Text('Sistema')),
                ],
                selected: {themeMode},
                onSelectionChanged: (s) =>
                    ref.read(themeModeProvider.notifier).setMode(s.first),
              ),
              const SizedBox(height: 22),
              Text('Backend de Estudio', style: theme.textTheme.titleMedium),
              const SizedBox(height: 8),
              SegmentedButton<BackendMode>(
                segments: const [
                  ButtonSegment(
                    value: BackendMode.localMac,
                    label: Text('Mac Local (FastAPI)'),
                  ),
                  ButtonSegment(
                    value: BackendMode.supabaseCloud,
                    label: Text('Supabase 24/7'),
                  ),
                ],
                selected: {_mode},
                onSelectionChanged: (s) => setState(() => _mode = s.first),
              ),
              const SizedBox(height: 12),
              if (_mode == BackendMode.localMac)
                TextField(
                  controller: _localUrlCtrl,
                  decoration: const InputDecoration(
                    labelText: 'URL local de Mac (ej. http://127.0.0.1:8765)',
                  ),
                )
              else ...[
                TextField(
                  controller: _sbUrlCtrl,
                  decoration: const InputDecoration(labelText: 'SUPABASE_URL'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _sbAnonCtrl,
                  decoration: const InputDecoration(labelText: 'SUPABASE_ANON_KEY'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _sbEmailCtrl,
                  decoration: const InputDecoration(labelText: 'Email usuario'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _sbPassCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'Contraseña'),
                ),
                const SizedBox(height: 10),
                OutlinedButton(
                  onPressed: _signInSupabase,
                  child: const Text('Iniciar sesión en Supabase'),
                ),
              ],
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  FilledButton(
                    onPressed: _saveConnection,
                    child: const Text('Guardar y probar /health'),
                  ),
                  if (_healthOk != null)
                    Chip(
                      label: Text(_healthOk! ? 'Conectado' : 'Sin conexión'),
                    ),
                ],
              ),
              const Divider(height: 32),
              Text('Sincronización Offline (Drift)', style: theme.textTheme.titleMedium),
              const SizedBox(height: 8),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('Operaciones en cola: $_pendingSyncCount'),
                trailing: Wrap(
                  spacing: 8,
                  children: [
                    OutlinedButton(
                      onPressed: () async {
                        final count = await ref
                            .read(backendRepositoryProvider)
                            .flushPendingQueue();
                        await _loadDiagnostics();
                        if (!mounted) return;
                        setState(() => _statusMsg = 'Sincronizados $count elemento(s).');
                      },
                      child: const Text('Sincronizar ahora'),
                    ),
                    TextButton(
                      onPressed: () async {
                        await ref.read(graphicCacheStoreProvider).clear();
                        if (!mounted) return;
                        setState(() => _statusMsg = 'Caché de diagramas SVG/PNG limpiado.');
                      },
                      child: const Text('Limpiar caché gráficos'),
                    ),
                  ],
                ),
              ),
              const Divider(height: 32),
              Text('Recordatorio Diario', style: theme.textTheme.titleMedium),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  'Notificación local (${_notifHour.toString().padLeft(2, '0')}:${_notifMinute.toString().padLeft(2, '0')})',
                ),
                subtitle: Text(
                  notifs.supportsNativeScheduling
                      ? 'Activa en macOS / iOS / iPadOS nativo.'
                      : 'En Web/PWA el recordatorio matutino llega vía Resend Email + macOS launchd.',
                ),
                value: _notifEnabled,
                onChanged: (v) async {
                  final updated = await notifs.configureDailyReminder(
                    enabled: v,
                    hour: _notifHour,
                    minute: _notifMinute,
                  );
                  if (!mounted) return;
                  setState(() => _notifEnabled = updated.enabled);
                },
              ),
              if (_statusMsg != null) ...[
                const SizedBox(height: 12),
                Text(_statusMsg!, style: theme.textTheme.bodyMedium),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
