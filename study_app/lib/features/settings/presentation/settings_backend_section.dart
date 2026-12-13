import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/kandly_theme.dart';
import '../../../core/widgets/editorial_card.dart';
import '../../session/domain/study_models.dart';

class SettingsBackendSection extends StatelessWidget {
  const SettingsBackendSection({
    super.key,
    required this.mode,
    required this.localUrlCtrl,
    required this.sbUrlCtrl,
    required this.sbAnonCtrl,
    required this.sbEmailCtrl,
    required this.sbPassCtrl,
    required this.healthOk,
    required this.onModeChanged,
    required this.onSignInSupabase,
    required this.onSaveConnection,
  });

  final BackendMode mode;
  final TextEditingController localUrlCtrl;
  final TextEditingController sbUrlCtrl;
  final TextEditingController sbAnonCtrl;
  final TextEditingController sbEmailCtrl;
  final TextEditingController sbPassCtrl;
  final bool? healthOk;
  final ValueChanged<BackendMode> onModeChanged;
  final VoidCallback onSignInSupabase;
  final VoidCallback onSaveConnection;

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    return EditorialCard(
      radius: 24,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('CONEXIÓN DE ESTUDIO', style: AppTheme.labelMeta(context, color: k.secondary)),
          const SizedBox(height: 12),
          SegmentedButton<BackendMode>(
            segments: const [
              ButtonSegment(value: BackendMode.localMac, label: Text('Mac Local (FastAPI)')),
              ButtonSegment(value: BackendMode.supabaseCloud, label: Text('Supabase 24/7')),
            ],
            selected: {mode},
            onSelectionChanged: (s) => onModeChanged(s.first),
          ),
          const SizedBox(height: 14),
          if (mode == BackendMode.localMac)
            TextField(
              controller: localUrlCtrl,
              decoration: const InputDecoration(
                labelText: 'URL local de Mac (ej. http://127.0.0.1:8765)',
              ),
            )
          else ...[
            TextField(controller: sbUrlCtrl, decoration: const InputDecoration(labelText: 'SUPABASE_URL')),
            const SizedBox(height: 10),
            TextField(controller: sbAnonCtrl, decoration: const InputDecoration(labelText: 'SUPABASE_ANON_KEY')),
            const SizedBox(height: 10),
            TextField(controller: sbEmailCtrl, decoration: const InputDecoration(labelText: 'Email usuario')),
            const SizedBox(height: 10),
            TextField(
              controller: sbPassCtrl,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Contraseña'),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: onSignInSupabase,
              child: const Text('Iniciar sesión en Supabase'),
            ),
          ],
          const SizedBox(height: 14),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              FilledButton(
                onPressed: onSaveConnection,
                child: const Text('Guardar y probar /health'),
              ),
              if (healthOk != null)
                Chip(
                  backgroundColor: healthOk! ? k.successSoft : k.dangerSoft,
                  label: Text(
                    healthOk! ? 'Conectado' : 'Sin conexión',
                    style: AppTheme.microMeta(context, color: healthOk! ? k.success : k.danger),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
