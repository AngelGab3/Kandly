import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/di/providers.dart';
import '../../core/theme/appearance_prefs.dart';
import '../../core/theme/kandly_theme.dart';
import '../../core/widgets/kandly_adaptive_scaffold.dart';
import '../../core/widgets/kandly_stationery_decor.dart';
import '../../core/widgets/kandly_surface_card.dart';
import '../../core/widgets/kandly_tactile_button.dart';
import 'welcome_notebook_seeder.dart';

class _GuideStep {
  const _GuideStep({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.bullets,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final List<String> bullets;
}

const _guideSteps = <_GuideStep>[
  _GuideStep(
    icon: CupertinoIcons.pencil_outline,
    title: '1. Escritura fluida a 120 Hz con Apple Pencil',
    subtitle:
        'Tu lápiz escribe, tus dedos navegan — sin desplazamientos accidentales.',
    bullets: [
      'El Apple Pencil NUNCA desplaza ni hace zoom sobre la hoja mientras escribes.',
      'Usa 1 dedo (en modo Solo Pencil) o 2 dedos para desplazar y hacer pinch-zoom suave.',
      'Activa o desactiva Auto-Formas con un toque en la barra superior (mantén quieto 650 ms para encajar rectas, círculos o ejes).',
    ],
  ),
  _GuideStep(
    icon: CupertinoIcons.lasso,
    title: '2. Lazo Libre rápido y acciones IA',
    subtitle:
        'Conserva exactamente la silueta libre que dibujes, sin encerrar en rectángulos.',
    bullets: [
      'Traza cualquier contorno libre alrededor de una ecuación o figura: la silueta exacta se conserva y se mueve contigo.',
      'Con un toque convierte trazos a LaTeX, audita hipótesis con el tutor socrático o destila flashcards ancladas al margen.',
    ],
  ),
  _GuideStep(
    icon: CupertinoIcons.doc_richtext,
    title: '3. Manuscrito ↔ Documento Editorial',
    subtitle:
        'Pasa de apuntes escritos a mano a un documento limpio con tipografía y LaTeX.',
    bullets: [
      'Alterna entre "Manuscrito" y "Documento" en la barra superior del editor sin perder nunca tus trazos originales.',
      'Edita el Markdown + LaTeX dentro de la app y expórtalo directamente a PDF, .md o .tex sin necesitar servidor.',
    ],
  ),
  _GuideStep(
    icon: CupertinoIcons.folder_fill,
    title: '4. Carpetas, Flashcards al Instante y Borrado Múltiple',
    subtitle:
        'Organiza por materia y decide exactamente qué carpetas generan tarjetas.',
    bullets: [
      'Crea carpetas personalizadas y activa o desactiva "Incluir en Flashcards" en cada una.',
      'Pulsa "Generar flashcards ahora" cuando quieras sin esperar el corte nocturno.',
      'Usa "Editar" tanto en Cuadernos como en Biblioteca para seleccionar varios elementos y borrarlos en lote.',
    ],
  ),
  _GuideStep(
    icon: CupertinoIcons.timer,
    title: '5. Pomodoro y 8 Temas estilo Papelería',
    subtitle:
        'Estudia en bloques enfocados y adapta tanto la interfaz como los gráficos.',
    bullets: [
      'Abre el Pomodoro desde la barra lateral izquierda del editor (muestra una píldora flotante discreta).',
      'Elige entre 8 temas pastel en Ajustes (4 pares claro/oscuro) y sincroniza la paleta de diagramas TikZ/Matplotlib.',
    ],
  ),
  _GuideStep(
    icon: CupertinoIcons.desktopcomputer,
    title: '6. Conexión con tu Mac y Antigravity CLI',
    subtitle:
        'Sincroniza en Wi-Fi local y usa la IA desde tu Mac sin configurar API keys en el iPad.',
    bullets: [
      'Importa archivos .cnote de CollaNote, .knote.json y PDFs 100% offline directo en el iPad.',
      'Ejecuta Conectar_Kandly_Mac en tu Mac y escanea el QR en Ajustes para sincronizar cuadernos y usar la IA vía Antigravity CLI (sin claves API).',
      'Si prefieres trabajar desconectado, activa "Modo 100% local (sin IA)" en Ajustes para usar solo Apple Vision y el motor local.',
    ],
  ),
];

/// Dedicated "Tutorial y Guía" section accessible from Sidebar, Settings, and `/tutorial`.
class TutorialScreen extends ConsumerWidget {
  const TutorialScreen({super.key});

  Future<void> _openWelcomeNotebook(BuildContext context, WidgetRef ref) async {
    final db = ref.read(appDatabaseProvider);
    final nb = await WelcomeNotebookSeeder.ensureWelcomeNotebook(db);
    if (context.mounted) {
      context.go('/notebooks/${nb.id}');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final k = context.kandly;
    final textTheme = Theme.of(context).textTheme;
    final compact = MediaQuery.sizeOf(context).width < 680;
    final hPad = compact ? 16.0 : 40.0;

    return KandlyAdaptiveScaffold(
      activeTab: KandlyNavTab.tutorial,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: ListView(
              padding: EdgeInsets.fromLTRB(hPad, compact ? 16 : 32, hPad, 48),
              children: [
                Text('Tutorial y Guía', style: textTheme.displayLarge),
                const SizedBox(height: 6),
                Text(
                  'Aprende a dominar Kandly Studio v2 en minutos y compártelo con tus amigos.',
                  style: textTheme.bodyMedium,
                ),
                const SizedBox(height: 18),

                // Interactive Quick-Start Hero Card
                KandlySurfaceCard(
                  elevated: true,
                  padding: const EdgeInsets.all(22),
                  backgroundColor: k.accentSoft.withValues(
                    alpha: k.isDark ? 0.55 : 0.65,
                  ),
                  borderColor: k.accent.withValues(alpha: 0.2),
                  washiColor: k.accentSoft,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          PastelIconBadge(
                            icon: CupertinoIcons.book_circle_fill,
                            backgroundColor: k.surfaceRaised,
                            iconColor: k.accentInk,
                            size: 46,
                            iconSize: 24,
                            radius: 15,
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Cuaderno Interactivo de Bienvenida',
                                  style: textTheme.titleLarge,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Incluye trazos de prueba, ecuaciones LaTeX y Documento Editorial listo para experimentar.',
                                  style: textTheme.bodySmall?.copyWith(
                                    color: k.inkSecondary,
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
                          KandlyTactileButton(
                            icon: CupertinoIcons.pencil,
                            label: 'Abrir Cuaderno de Bienvenida',
                            onPressed: () => _openWelcomeNotebook(context, ref),
                          ),
                          KandlyTactileButton.tonal(
                            icon: CupertinoIcons.play_circle,
                            label: 'Ver recorrido paso a paso',
                            onPressed: () => showOnboardingWalkthrough(context, ref),
                          ),
                          KandlyTactileButton.tonal(
                            icon: CupertinoIcons.qrcode_viewfinder,
                            label: 'Conectar con mi Mac',
                            onPressed: () => context.go('/settings'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 22),

                for (var i = 0; i < _guideSteps.length; i++) ...[
                  () {
                    final step = _guideSteps[i];
                    return KandlySurfaceCard(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              PastelIconBadge(
                                icon: step.icon,
                                backgroundColor: k.accentSoft,
                                iconColor: k.accentInk,
                                size: 40,
                                iconSize: 19,
                                radius: 13,
                              ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(step.title, style: textTheme.titleMedium),
                                  Text(step.subtitle, style: textTheme.bodySmall),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        for (final b in step.bullets)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Padding(
                                  padding: const EdgeInsets.only(top: 7, right: 8),
                                  child: Container(
                                    width: 5,
                                    height: 5,
                                    decoration: BoxDecoration(
                                      color: k.accent,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: Text(
                                    b,
                                    style: textTheme.bodyMedium?.copyWith(
                                      color: k.inkPrimary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  );
                  }(),
                  const SizedBox(height: 12),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Interactive skippable/reopenable onboarding walkthrough dialog.
Future<void> showOnboardingWalkthrough(BuildContext context, WidgetRef ref) {
  return showDialog<void>(
    context: context,
    builder: (ctx) => _OnboardingWalkthroughDialog(
      onOpenWelcomeNotebook: () async {
        Navigator.of(ctx).pop();
        await ref.read(onboardingCompletedProvider.notifier).setCompleted(true);
        final db = ref.read(appDatabaseProvider);
        final nb = await WelcomeNotebookSeeder.ensureWelcomeNotebook(db);
        if (context.mounted) {
          context.go('/notebooks/${nb.id}');
        }
      },
      onFinish: () async {
        await ref.read(onboardingCompletedProvider.notifier).setCompleted(true);
        if (ctx.mounted) Navigator.of(ctx).pop();
      },
    ),
  );
}

class _OnboardingWalkthroughDialog extends StatefulWidget {
  const _OnboardingWalkthroughDialog({
    required this.onOpenWelcomeNotebook,
    required this.onFinish,
  });

  final VoidCallback onOpenWelcomeNotebook;
  final VoidCallback onFinish;

  @override
  State<_OnboardingWalkthroughDialog> createState() =>
      _OnboardingWalkthroughDialogState();
}

class _OnboardingWalkthroughDialogState
    extends State<_OnboardingWalkthroughDialog> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    final textTheme = Theme.of(context).textTheme;
    final step = _guideSteps[_index];
    final isLast = _index == _guideSteps.length - 1;

    return Dialog(
      backgroundColor: k.surfaceRaised,
      shape: ContinuousRectangleBorder(
        borderRadius: BorderRadius.circular(32),
        side: BorderSide(color: k.borderSubtle),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: k.accentSoft,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(step.icon, color: k.accentInk, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Recorrido rápido (${_index + 1}/${_guideSteps.length})',
                      style: textTheme.labelMedium?.copyWith(color: k.accentInk),
                    ),
                  ),
                  TextButton(
                    onPressed: widget.onFinish,
                    child: const Text('Omitir'),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(step.title, style: textTheme.titleLarge),
              const SizedBox(height: 6),
              Text(step.subtitle, style: textTheme.bodyMedium),
              const SizedBox(height: 14),
              for (final b in step.bullets)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        CupertinoIcons.checkmark_circle_fill,
                        size: 16,
                        color: k.success,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          b,
                          style: textTheme.bodyMedium?.copyWith(
                            color: k.inkPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 18),
              Row(
                children: [
                  if (_index > 0)
                    OutlinedButton(
                      onPressed: () => setState(() => _index--),
                      child: const Text('Anterior'),
                    ),
                  const Spacer(),
                  if (isLast) ...[
                    OutlinedButton(
                      onPressed: widget.onFinish,
                      child: const Text('Listo'),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: widget.onOpenWelcomeNotebook,
                      child: const Text('Probar Cuaderno'),
                    ),
                  ] else
                    FilledButton(
                      onPressed: () => setState(() => _index++),
                      child: const Text('Siguiente'),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
