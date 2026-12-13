import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/kandly_theme.dart';
import '../../../core/widgets/kandly_grouped_list.dart';
import '../../../core/widgets/kandly_segmented_control.dart';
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
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const KandlySectionHeader(title: 'Conexión y servidor'),
        KandlyGroupedList(
          children: [
            Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  KandlySegmentedControl<BackendMode>(
                    selected: mode,
                    onSelected: onModeChanged,
                    items: const [
                      KandlySegmentItem(
                        value: BackendMode.localMac,
                        label: 'Mac local (FastAPI)',
                        icon: CupertinoIcons.desktopcomputer,
                      ),
                      KandlySegmentItem(
                        value: BackendMode.supabaseCloud,
                        label: 'Supabase 24/7',
                        icon: CupertinoIcons.cloud,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (mode == BackendMode.localMac)
                    TextField(
                      controller: localUrlCtrl,
                      style: AppTheme.monoData(context, color: k.inkPrimary),
                      decoration: const InputDecoration(
                        labelText: 'URL local de Mac',
                        hintText: 'http://127.0.0.1:8765',
                      ),
                    )
                  else ...[
                    TextField(
                      controller: sbUrlCtrl,
                      style: AppTheme.monoData(context, color: k.inkPrimary),
                      decoration: const InputDecoration(
                        labelText: 'URL de proyecto Supabase',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: sbAnonCtrl,
                      style: AppTheme.monoData(context, color: k.inkPrimary),
                      decoration: const InputDecoration(
                        labelText: 'Clave pública (Anon Key)',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: sbEmailCtrl,
                      style: textTheme.bodyLarge,
                      decoration: const InputDecoration(
                        labelText: 'Correo electrónico',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: sbPassCtrl,
                      obscureText: true,
                      style: textTheme.bodyLarge,
                      decoration: const InputDecoration(
                        labelText: 'Contraseña',
                      ),
                    ),
                    const SizedBox(height: 12),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: OutlinedButton(
                        onPressed: onSignInSupabase,
                        child: const Text('Iniciar sesión en Supabase'),
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 12,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      FilledButton(
                        onPressed: onSaveConnection,
                        child: const Text('Guardar y probar conexión'),
                      ),
                      if (healthOk != null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: healthOk! ? k.successSoft : k.dangerSoft,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                healthOk!
                                    ? CupertinoIcons.checkmark_circle_fill
                                    : CupertinoIcons.xmark_circle_fill,
                                size: 15,
                                color: healthOk! ? k.success : k.danger,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                healthOk! ? 'Conectado' : 'Sin conexión',
                                style: textTheme.bodySmall?.copyWith(
                                  color: healthOk! ? k.success : k.danger,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}
