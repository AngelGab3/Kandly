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
    required this.geminiKeyCtrl,
    required this.geminiModelCtrl,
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
  final TextEditingController geminiKeyCtrl;
  final TextEditingController geminiModelCtrl;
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
        const KandlySectionHeader(title: 'Conexión e IA Autónoma (BYOK)'),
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
                        label: 'Mac local',
                        icon: CupertinoIcons.desktopcomputer,
                      ),
                      KandlySegmentItem(
                        value: BackendMode.supabaseCloud,
                        label: 'Supabase 24/7',
                        icon: CupertinoIcons.cloud,
                      ),
                      KandlySegmentItem(
                        value: BackendMode.directGemini,
                        label: 'IA Directa',
                        icon: CupertinoIcons.sparkles,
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
                  else if (mode == BackendMode.supabaseCloud) ...[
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
                  ] else ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: k.accentSoft,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        'Modo autónomo ideal para compartir con amigos: pega una clave gratuita de Google AI Studio (aistudio.google.com) para activar OCR → LaTeX, Documento Editorial, Lazo Cognitivo y Flashcards al instante sin configurar servidores.',
                        style: textTheme.bodySmall?.copyWith(
                          color: k.inkPrimary,
                        ),
                      ),
                    ),
                  ],

                  const SizedBox(height: 14),
                  // Always allow saving optional Gemini BYOK fallback key (encrypted in Keychain!)
                  TextField(
                    controller: geminiKeyCtrl,
                    obscureText: true,
                    style: AppTheme.monoData(context, color: k.inkPrimary),
                    decoration: const InputDecoration(
                      labelText: 'Clave API de Gemini (BYOK · Keychain seguro)',
                      hintText: 'AIzaSy… (opcional como respaldo automático)',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: geminiModelCtrl,
                    style: AppTheme.monoData(context, color: k.inkPrimary),
                    decoration: const InputDecoration(
                      labelText: 'Modelo Gemini',
                      hintText: 'gemini-2.5-flash',
                    ),
                  ),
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
