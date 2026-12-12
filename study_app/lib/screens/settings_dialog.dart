import 'package:flutter/material.dart';

import '../models/study_models.dart';
import '../services/backend_service.dart';
import '../theme/editorial_theme.dart';

class SettingsDialog extends StatefulWidget {
  const SettingsDialog({super.key, required this.backend});

  final StudyBackend backend;

  @override
  State<SettingsDialog> createState() => _SettingsDialogState();
}

class _SettingsDialogState extends State<SettingsDialog> {
  late BackendMode _mode;
  late TextEditingController _localUrlCtrl;
  late TextEditingController _supaUrlCtrl;
  late TextEditingController _supaAnonCtrl;
  final TextEditingController _emailCtrl = TextEditingController();
  final TextEditingController _passCtrl = TextEditingController();

  bool _saving = false;
  String? _statusMsg;

  @override
  void initState() {
    super.initState();
    final cfg = widget.backend.config;
    _mode = cfg.mode;
    _localUrlCtrl = TextEditingController(text: cfg.localBaseUrl);
    _supaUrlCtrl = TextEditingController(text: cfg.supabaseUrl);
    _supaAnonCtrl = TextEditingController(text: cfg.supabaseAnonKey);
    _emailCtrl.text = cfg.supabaseUserEmail;
  }

  @override
  void dispose() {
    _localUrlCtrl.dispose();
    _supaUrlCtrl.dispose();
    _supaAnonCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveOnly() async {
    setState(() {
      _saving = true;
      _statusMsg = null;
    });
    final updated = widget.backend.config.copyWith(
      mode: _mode,
      localBaseUrl: _localUrlCtrl.text.trim(),
      supabaseUrl: _supaUrlCtrl.text.trim(),
      supabaseAnonKey: _supaAnonCtrl.text.trim(),
    );
    await widget.backend.updateConfig(updated);
    if (!mounted) return;
    Navigator.of(context).pop(true);
  }

  Future<void> _signInSupabase() async {
    setState(() {
      _saving = true;
      _statusMsg = null;
    });
    try {
      await widget.backend.signInSupabase(
        supabaseUrl: _supaUrlCtrl.text.trim(),
        anonKey: _supaAnonCtrl.text.trim(),
        email: _emailCtrl.text.trim(),
        password: _passCtrl.text,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _statusMsg = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: EditorialColors.creamBg,
      title: const Text(
        'Conexión del Tutor',
        style: TextStyle(fontFamily: 'Georgia', fontWeight: FontWeight.w700),
      ),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SegmentedButton<BackendMode>(
                segments: const [
                  ButtonSegment(
                    value: BackendMode.localMac,
                    label: Text('Mac Local'),
                    icon: Icon(Icons.laptop_mac, size: 17),
                  ),
                  ButtonSegment(
                    value: BackendMode.supabaseCloud,
                    label: Text('Supabase 24/7'),
                    icon: Icon(Icons.cloud_outlined, size: 17),
                  ),
                ],
                selected: {_mode},
                onSelectionChanged: (sel) => setState(() => _mode = sel.first),
              ),
              const SizedBox(height: 16),
              if (_mode == BackendMode.localMac) ...[
                TextField(
                  controller: _localUrlCtrl,
                  decoration: const InputDecoration(
                    labelText: 'URL de studio_worker serve-local',
                    hintText: 'http://127.0.0.1:8765 (o IP de tu Mac en Wi-Fi)',
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'En Safari del iPad, usa la IP local de tu Mac (ej. http://192.168.1.X:8765) cuando corras `serve-local --host 0.0.0.0`.',
                  style: TextStyle(fontSize: 12.5, color: EditorialColors.grayMuted),
                ),
              ] else ...[
                TextField(
                  controller: _supaUrlCtrl,
                  decoration: const InputDecoration(
                    labelText: 'SUPABASE_URL',
                    hintText: 'https://xxxx.supabase.co',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _supaAnonCtrl,
                  decoration: const InputDecoration(
                    labelText: 'SUPABASE_ANON_KEY',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _emailCtrl,
                  decoration: const InputDecoration(labelText: 'Email usuario'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _passCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'Contraseña'),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: _saving ? null : _signInSupabase,
                  icon: const Icon(Icons.login, size: 18),
                  label: const Text('Iniciar sesión en Supabase y activar'),
                ),
              ],
              if (_statusMsg != null) ...[
                const SizedBox(height: 10),
                Text(
                  _statusMsg!,
                  style: const TextStyle(
                    color: EditorialColors.dangerRed,
                    fontSize: 12.5,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancelar'),
        ),
        ElevatedButton(
          onPressed: _saving ? null : _saveOnly,
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}
