import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/kandly_theme.dart';
import '../../../core/widgets/editorial_card.dart';

class SettingsSyncReminderSection extends StatelessWidget {
  const SettingsSyncReminderSection({
    super.key,
    required this.pendingSyncCount,
    required this.notifEnabled,
    required this.notifHour,
    required this.notifMinute,
    required this.supportsNativeScheduling,
    required this.onFlushSync,
    required this.onClearGraphics,
    required this.onToggleNotif,
  });

  final int pendingSyncCount;
  final bool notifEnabled;
  final int notifHour;
  final int notifMinute;
  final bool supportsNativeScheduling;
  final VoidCallback onFlushSync;
  final VoidCallback onClearGraphics;
  final ValueChanged<bool> onToggleNotif;

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    return EditorialCard(
      radius: 24,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('SINCRONIZACIÓN Y RECORDATORIO', style: AppTheme.labelMeta(context, color: k.secondary)),
          const SizedBox(height: 10),
          Text('Operaciones en cola offline: $pendingSyncCount', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: [
              OutlinedButton(
                onPressed: onFlushSync,
                child: const Text('Sincronizar ahora'),
              ),
              TextButton(
                onPressed: onClearGraphics,
                child: const Text('Limpiar caché gráficos'),
              ),
            ],
          ),
          Divider(height: 28, color: k.borderSubtle),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(
              'Recordatorio diario (${notifHour.toString().padLeft(2, '0')}:${notifMinute.toString().padLeft(2, '0')})',
            ),
            subtitle: Text(
              supportsNativeScheduling
                  ? 'Activa en macOS / iOS / iPadOS nativo.'
                  : 'En Web/PWA el recordatorio matutino llega vía Resend Email + macOS launchd.',
            ),
            value: notifEnabled,
            onChanged: onToggleNotif,
          ),
        ],
      ),
    );
  }
}
