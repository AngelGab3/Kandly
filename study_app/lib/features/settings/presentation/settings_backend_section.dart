import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../core/ai/ai_provider_config.dart';
import '../../../core/platform/mac_local_discovery.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/kandly_theme.dart';
import '../../../core/widgets/kandly_grouped_list.dart';
import '../../../core/widgets/kandly_switch.dart';
import '../../session/domain/study_models.dart';

/// Frictionless Local Mac Sync + Optional On-Demand Gemini BYOK section.
/// Zero cloud account/OAuth/Supabase clutter.
class SettingsBackendSection extends StatefulWidget {
  const SettingsBackendSection({
    super.key,
    required this.mode,
    required this.localUrlCtrl,
    this.bridgeTokenCtrl,
    required this.geminiKeyCtrl,
    required this.selectedGeminiModel,
    required this.localOnlyNoAi,
    required this.healthOk,
    required this.discoveringMacs,
    required this.discoveredMacs,
    required this.onDiscoverMacs,
    required this.onScanQr,
    required this.onConnectDiscoveredMac,
    required this.onDisconnectMac,
    required this.onSelectGeminiModel,
    required this.onToggleLocalOnlyNoAi,
    required this.onSaveConnection,
    required this.onSaveAiProvider,
  });

  final BackendMode mode;
  final TextEditingController localUrlCtrl;
  final TextEditingController? bridgeTokenCtrl;
  final TextEditingController geminiKeyCtrl;
  final String selectedGeminiModel;
  final bool localOnlyNoAi;
  final bool? healthOk;
  final bool discoveringMacs;
  final List<DiscoveredMacServer> discoveredMacs;
  final VoidCallback onDiscoverMacs;
  final VoidCallback onScanQr;
  final ValueChanged<DiscoveredMacServer> onConnectDiscoveredMac;
  final VoidCallback onDisconnectMac;
  final ValueChanged<String> onSelectGeminiModel;
  final ValueChanged<bool> onToggleLocalOnlyNoAi;
  final VoidCallback onSaveConnection;
  final VoidCallback onSaveAiProvider;

  @override
  State<SettingsBackendSection> createState() => _SettingsBackendSectionState();
}

class _SettingsBackendSectionState extends State<SettingsBackendSection> {
  bool _manualUrlExpanded = false;
  bool _aiExpanded = false;

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    final textTheme = Theme.of(context).textTheme;
    final isLocalMacConnected =
        widget.mode == BackendMode.localMac && widget.healthOk == true;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const KandlySectionHeader(title: 'Conectar con tu Mac (Local)'),
        KandlyGroupedList(
          children: [
            Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: isLocalMacConnected
                              ? k.successSoft
                              : k.accentSoft,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(
                          CupertinoIcons.desktopcomputer,
                          size: 21,
                          color: isLocalMacConnected ? k.success : k.accentInk,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isLocalMacConnected
                                  ? 'Conectado a tu Mac'
                                  : 'Sincronización local en Wi-Fi',
                              style: textTheme.titleSmall?.copyWith(
                                color: k.inkPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              isLocalMacConnected
                                  ? 'Guardando cuadernos en ${widget.localUrlCtrl.text.trim()}'
                                  : 'Abre "Conectar_Kandly_Mac" en tu Mac y escanea el QR o búscala en Wi-Fi.',
                              style: textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      if (widget.healthOk != null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: isLocalMacConnected
                                ? k.successSoft
                                : k.surfaceSunken,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                isLocalMacConnected
                                    ? CupertinoIcons.checkmark_circle_fill
                                    : CupertinoIcons.circle,
                                size: 13,
                                color: isLocalMacConnected
                                    ? k.success
                                    : k.inkMuted,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                isLocalMacConnected ? 'Activo' : 'Solo iPad',
                                style: textTheme.labelSmall?.copyWith(
                                  color: isLocalMacConnected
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
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      FilledButton.icon(
                        onPressed: widget.onScanQr,
                        icon: const Icon(
                          CupertinoIcons.qrcode_viewfinder,
                          size: 17,
                        ),
                        label: const Text('Escanear QR de mi Mac'),
                      ),
                      OutlinedButton.icon(
                        onPressed:
                            widget.discoveringMacs ? null : widget.onDiscoverMacs,
                        icon: widget.discoveringMacs
                            ? SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: k.accent,
                                ),
                              )
                            : const Icon(CupertinoIcons.wifi, size: 15),
                        label: Text(
                          widget.discoveringMacs
                              ? 'Buscando Mac…'
                              : 'Buscar Mac en Wi-Fi',
                        ),
                      ),
                      if (widget.mode == BackendMode.localMac)
                        TextButton(
                          onPressed: widget.onDisconnectMac,
                          child: const Text('Usar solo local'),
                        ),
                    ],
                  ),

                  if (widget.discoveredMacs.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: k.surfaceSecondary,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: k.borderSubtle),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Macs encontradas en tu red',
                            style: textTheme.labelMedium?.copyWith(
                              color: k.inkSecondary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          for (final mac in widget.discoveredMacs)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: Row(
                                children: [
                                  Icon(
                                    CupertinoIcons.desktopcomputer,
                                    size: 16,
                                    color: k.accentInk,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      '${mac.name} (${mac.host}:${mac.port})',
                                      style: textTheme.bodySmall?.copyWith(
                                        color: k.inkPrimary,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  FilledButton.tonal(
                                    onPressed: () =>
                                        widget.onConnectDiscoveredMac(mac),
                                    style: FilledButton.styleFrom(
                                      visualDensity: VisualDensity.compact,
                                    ),
                                    child: const Text('Conectar'),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: () => setState(
                        () => _manualUrlExpanded = !_manualUrlExpanded,
                      ),
                      icon: Icon(
                        _manualUrlExpanded
                            ? CupertinoIcons.chevron_up
                            : CupertinoIcons.chevron_down,
                        size: 14,
                      ),
                      label: const Text(
                        'Ingresar dirección manual',
                        style: TextStyle(fontSize: 12.5),
                      ),
                    ),
                  ),
                  if (_manualUrlExpanded) ...[
                    const SizedBox(height: 6),
                    TextField(
                      controller: widget.localUrlCtrl,
                      style: AppTheme.monoData(context, color: k.inkPrimary),
                      decoration: const InputDecoration(
                        labelText: 'Dirección local de Mac',
                        hintText: 'http://192.168.1.50:8765',
                      ),
                    ),
                    if (widget.bridgeTokenCtrl != null) ...[
                      const SizedBox(height: 10),
                      TextField(
                        controller: widget.bridgeTokenCtrl,
                        style: AppTheme.monoData(context, color: k.inkPrimary),
                        decoration: const InputDecoration(
                          labelText: 'Token puente Apple Pencil (opcional)',
                          hintText: 'Se llena automáticamente al escanear el QR',
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: FilledButton.tonal(
                        onPressed: widget.onSaveConnection,
                        child: const Text('Guardar y probar'),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),

        // Optional on-demand AI section (collapsed by default)
        KandlyGroupedList(
          children: [
            KandlyGroupedRow(
              onTap: () => setState(() => _aiExpanded = !_aiExpanded),
              leading: Icon(
                CupertinoIcons.sparkles,
                size: 20,
                color: k.accentInk,
              ),
              title: Text(
                'IA bajo demanda (Opcional)',
                style: textTheme.bodyLarge?.copyWith(fontSize: 15.5),
              ),
              subtitle: Text(
                widget.localOnlyNoAi
                    ? 'Modo 100% local (sin IA) activo · Gemini en pausa.'
                    : (widget.geminiKeyCtrl.text.trim().isNotEmpty
                          ? 'Gemini (${normalizeAllowedGeminiModel(widget.selectedGeminiModel)}) listo.'
                          : 'Opcional con Gemini. Tu escritura, diagramas y Vision ya funcionan sin claves.'),
                style: textTheme.bodySmall,
              ),
              trailing: Icon(
                _aiExpanded
                    ? CupertinoIcons.chevron_up
                    : CupertinoIcons.chevron_down,
                size: 16,
                color: k.inkMuted,
              ),
            ),
            if (_aiExpanded)
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 8, 18, 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Modo 100% local (sin IA)',
                                style: textTheme.bodyMedium?.copyWith(
                                  color: k.inkPrimary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Prueba manuscritos, diagramas, flashcards y LaTeX solo en tu dispositivo sin usar tu clave.',
                                style: textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        KandlySwitch(
                          value: widget.localOnlyNoAi,
                          onChanged: widget.onToggleLocalOnlyNoAi,
                          semanticLabel: 'Modo 100% local sin IA',
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Modelo Gemini',
                      style: textTheme.labelSmall?.copyWith(color: k.inkMuted),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final modelId in kAllowedGeminiModels)
                          ChoiceChip(
                            label: Text(
                              modelId,
                              style: const TextStyle(fontSize: 12),
                            ),
                            selected:
                                normalizeAllowedGeminiModel(
                                  widget.selectedGeminiModel,
                                ) ==
                                modelId,
                            onSelected: (_) =>
                                widget.onSelectGeminiModel(modelId),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: widget.geminiKeyCtrl,
                      obscureText: true,
                      style: AppTheme.monoData(context, color: k.inkPrimary),
                      decoration: const InputDecoration(
                        labelText: 'Clave API de Gemini (Keychain seguro)',
                        hintText: 'AIzaSy…',
                      ),
                    ),
                    const SizedBox(height: 12),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: FilledButton.tonal(
                        onPressed: widget.onSaveAiProvider,
                        child: const Text('Guardar clave'),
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
