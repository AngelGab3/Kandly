import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/kandly_theme.dart';
import '../../../core/widgets/kandly_grouped_list.dart';
import '../../../core/widgets/kandly_switch.dart';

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
    final textTheme = Theme.of(context).textTheme;
    final timeStr =
        '${notifHour.toString().padLeft(2, '0')}:${notifMinute.toString().padLeft(2, '0')}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const KandlySectionHeader(title: 'Sincronización y recordatorios'),
        KandlyGroupedList(
          children: [
            KandlyGroupedRow(
              leading: Icon(
                CupertinoIcons.arrow_2_circlepath,
                size: 20,
                color: k.inkSecondary,
              ),
              title: Text(
                'Operaciones pendientes',
                style: textTheme.bodyLarge?.copyWith(fontSize: 16),
              ),
              subtitle: Text(
                pendingSyncCount == 0
                    ? 'Todo sincronizado en almacenamiento local.'
                    : '$pendingSyncCount cambios esperando conexión.',
                style: textTheme.bodySmall,
              ),
              trailing: TextButton(
                onPressed: onFlushSync,
                child: const Text('Sincronizar'),
              ),
            ),
            KandlyGroupedRow(
              leading: Icon(
                CupertinoIcons.photo_on_rectangle,
                size: 20,
                color: k.inkSecondary,
              ),
              title: Text(
                'Caché de diagramas',
                style: textTheme.bodyLarge?.copyWith(fontSize: 16),
              ),
              subtitle: Text(
                'Limpia gráficos descargados si necesitas liberar espacio.',
                style: textTheme.bodySmall,
              ),
              trailing: TextButton(
                onPressed: onClearGraphics,
                child: const Text('Limpiar'),
              ),
            ),
            KandlyGroupedRow(
              leading: Icon(
                CupertinoIcons.bell,
                size: 20,
                color: k.inkSecondary,
              ),
              title: Text(
                'Recordatorio diario ($timeStr)',
                style: textTheme.bodyLarge?.copyWith(fontSize: 16),
              ),
              subtitle: Text(
                supportsNativeScheduling
                    ? 'Notificación local en este dispositivo.'
                    : 'En PWA de Safari el aviso matutino llega por correo.',
                style: textTheme.bodySmall,
              ),
              trailing: KandlySwitch(
                value: notifEnabled,
                onChanged: onToggleNotif,
                semanticLabel: 'Recordatorio diario',
              ),
            ),
          ],
        ),
      ],
    );
  }
}
