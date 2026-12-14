import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/kandly_theme.dart';
import '../../../core/widgets/kandly_grouped_list.dart';
import '../../../core/widgets/kandly_segmented_control.dart';
import '../../session/domain/study_models.dart';

/// Phase 3 simplified AI + Advanced Connections section:
/// - Primary card: optional on-demand Gemini BYOK key (only used when invoking AI actions).
/// - Collapsed "Conexión avanzada (Mac LAN / Supabase)" disclosure keeping power-user transports accessible without clutter.
class SettingsBackendSection extends StatefulWidget {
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
  State<SettingsBackendSection> createState() => _SettingsBackendSectionState();
}

class _SettingsBackendSectionState extends State<SettingsBackendSection> {
  bool _advancedExpanded = false;

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const KandlySectionHeader(title: 'IA bajo demanda (Opcional)'),
        KandlyGroupedList(
          children: [
            Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: k.surfaceSecondary,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: k.borderSubtle),
                    ),
                    child: Text(
                      'Tu escritura, búsqueda local con Apple Vision y sincronización con Google Drive funcionan sin APIs. '
                      'Agrega una clave de Gemini solo si deseas usar funciones de IA bajo demanda (LaTeX avanzado, diagramas SVG, auditoría socrática o flashcards IA).',
                      style: textTheme.bodySmall?.copyWith(color: k.inkPrimary),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: widget.geminiKeyCtrl,
                    obscureText: true,
                    style: AppTheme.monoData(context, color: k.inkPrimary),
                    decoration: const InputDecoration(
                      labelText: 'Clave API de Gemini (BYOK · Keychain seguro)',
                      hintText: 'AIzaSy… (opcional)',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: widget.geminiModelCtrl,
                    style: AppTheme.monoData(context, color: k.inkPrimary),
                    decoration: const InputDecoration(
                      labelText: 'Modelo Gemini',
                      hintText: 'gemini-2.5-flash',
                    ),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 12,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      FilledButton(
                        onPressed: widget.onSaveConnection,
                        child: const Text('Guardar y probar'),
                      ),
                      if (widget.healthOk != null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: widget.healthOk!
                                ? k.successSoft
                                : k.surfaceSunken,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                widget.healthOk!
                                    ? CupertinoIcons.checkmark_circle_fill
                                    : CupertinoIcons.info_circle,
                                size: 15,
                                color: widget.healthOk!
                                    ? k.success
                                    : k.inkMuted,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                widget.healthOk!
                                    ? 'Conectado'
                                    : 'Modo local offline',
                                style: textTheme.bodySmall?.copyWith(
                                  color: widget.healthOk!
                                      ? k.success
                                      : k.inkSecondary,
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
        const SizedBox(height: 18),

        // Collapsed Advanced Connection section (Mac LAN / Supabase)
        KandlyGroupedList(
          children: [
            KandlyGroupedRow(
              onTap: () => setState(() => _advancedExpanded = !_advancedExpanded),
              leading: Icon(
                CupertinoIcons.gear_alt,
                size: 20,
                color: k.inkSecondary,
              ),
              title: Text(
                'Conexión avanzada (Mac LAN / Supabase)',
                style: textTheme.bodyLarge?.copyWith(fontSize: 15.5),
              ),
              subtitle: Text(
                'Opcional para usuarios con servidor local en Mac o proyecto Supabase propio.',
                style: textTheme.bodySmall,
              ),
              trailing: Icon(
                _advancedExpanded
                    ? CupertinoIcons.chevron_up
                    : CupertinoIcons.chevron_down,
                size: 16,
                color: k.inkMuted,
              ),
            ),
            if (_advancedExpanded)
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 6, 18, 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    KandlySegmentedControl<BackendMode>(
                      selected: widget.mode,
                      onSelected: widget.onModeChanged,
                      items: const [
                        KandlySegmentItem(
                          value: BackendMode.directGemini,
                          label: 'Autónomo',
                          icon: CupertinoIcons.sparkles,
                        ),
                        KandlySegmentItem(
                          value: BackendMode.localMac,
                          label: 'Mac LAN',
                          icon: CupertinoIcons.desktopcomputer,
                        ),
                        KandlySegmentItem(
                          value: BackendMode.supabaseCloud,
                          label: 'Supabase',
                          icon: CupertinoIcons.cloud,
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    if (widget.mode == BackendMode.localMac)
                      TextField(
                        controller: widget.localUrlCtrl,
                        style: AppTheme.monoData(context, color: k.inkPrimary),
                        decoration: const InputDecoration(
                          labelText: 'URL local de Mac',
                          hintText: 'http://127.0.0.1:8765',
                        ),
                      )
                    else if (widget.mode == BackendMode.supabaseCloud) ...[
                      TextField(
                        controller: widget.sbUrlCtrl,
                        style: AppTheme.monoData(context, color: k.inkPrimary),
                        decoration: const InputDecoration(
                          labelText: 'URL de proyecto Supabase',
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: widget.sbAnonCtrl,
                        style: AppTheme.monoData(context, color: k.inkPrimary),
                        decoration: const InputDecoration(
                          labelText: 'Clave pública (Anon Key)',
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: widget.sbEmailCtrl,
                        style: textTheme.bodyLarge,
                        decoration: const InputDecoration(
                          labelText: 'Correo electrónico',
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: widget.sbPassCtrl,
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
                          onPressed: widget.onSignInSupabase,
                          child: const Text('Iniciar sesión en Supabase'),
                        ),
                      ),
                    ] else
                      Text(
                        'Modo autónomo activo: Kandly funciona 100% local en tu dispositivo y sincroniza por Google Drive cuando inicias sesión.',
                        style: textTheme.bodySmall,
                      ),
                    const SizedBox(height: 14),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: OutlinedButton(
                        onPressed: widget.onSaveConnection,
                        child: const Text('Guardar conexión avanzada'),
                      ),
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
