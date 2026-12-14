import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/providers.dart';
import '../../../core/theme/appearance_prefs.dart';
import '../../../core/theme/kandly_theme.dart';
import '../../../core/utils/discipline_labels.dart';
import '../../../core/widgets/kandly_adaptive_scaffold.dart';
import '../../../core/widgets/kandly_surface_card.dart';
import '../../tutorial/tutorial_screen.dart';
import '../../tutorial/welcome_notebook_seeder.dart';
import 'home_due_carousel.dart';
import 'home_hero_cta_card.dart';
import 'home_metrics_bar.dart';

String _cozyGreetingForHour(int hour) {
  if (hour < 12) return '¡Buenos días!';
  if (hour < 19) return '¡Buenas tardes!';
  return '¡Buenas noches!';
}

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final metricsAsync = ref.watch(homeMetricsProvider);
    final dueAsync = ref.watch(dueCardsPreviewProvider);
    final onboardingDone = ref.watch(onboardingCompletedProvider);
    final k = context.kandly;
    final textTheme = Theme.of(context).textTheme;
    final disableMotion = MediaQuery.disableAnimationsOf(context);

    void refreshAll() {
      ref.invalidate(homeMetricsProvider);
      ref.invalidate(dueCardsPreviewProvider);
    }

    return KandlyAdaptiveScaffold(
      activeTab: KandlyNavTab.home,
      body: SafeArea(
        child: metricsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: KandlySurfaceCard(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'No se pudo cargar tu resumen local',
                        style: textTheme.titleLarge,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '$err',
                        style: textTheme.bodyMedium,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: refreshAll,
                        child: const Text('Reintentar'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          data: (metrics) {
            final dueResult = dueAsync.asData?.value;
            final dueCards = dueResult?.cards ?? const [];
            final nextCard = dueCards.isNotEmpty ? dueCards.first : null;
            final isOffline = dueResult?.isOffline ?? false;
            final pendingSync = dueResult?.pendingSyncCount ?? 0;
            final precisionPct = metrics.calibrationAccuracyC3 != null
                ? (metrics.calibrationAccuracyC3! * 100).round()
                : null;
            final now = DateTime.now();

            return LayoutBuilder(
              builder: (context, constraints) {
                final compact = constraints.maxWidth < 680;
                final hPad = compact ? 16.0 : 40.0;
                final vPad = compact ? 16.0 : 32.0;

                Widget animateBlock(Widget w, int order) {
                  if (disableMotion) return w;
                  return w
                      .animate(delay: Duration(milliseconds: 40 * order))
                      .fadeIn(duration: 220.ms, curve: Curves.easeOutCubic)
                      .slideY(
                        begin: 0.03,
                        end: 0,
                        duration: 220.ms,
                        curve: Curves.easeOutCubic,
                      );
                }

                return SingleChildScrollView(
                  padding: EdgeInsets.symmetric(
                    horizontal: hPad,
                    vertical: vPad,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 780),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          animateBlock(
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Container(
                                  width: 48,
                                  height: 48,
                                  padding: const EdgeInsets.all(5),
                                  decoration: BoxDecoration(
                                    color: k.surfaceRaised,
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: k.accent.withValues(alpha: 0.25),
                                    ),
                                    boxShadow: k.elevationCard,
                                  ),
                                  child: Image.asset(
                                    'assets/branding/kandly_logo.png',
                                    fit: BoxFit.contain,
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${_cozyGreetingForHour(now.hour)} · ${formatLongSpanishDate(now)}',
                                        style: textTheme.bodySmall?.copyWith(
                                          color: k.inkMuted,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        'Hoy',
                                        style: textTheme.displayLarge,
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Actualizar',
                                  onPressed: refreshAll,
                                  style: IconButton.styleFrom(
                                    minimumSize: const Size(44, 44),
                                    backgroundColor: k.surfaceRaised,
                                    side: BorderSide(color: k.borderSubtle),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                  ),
                                  icon: Icon(
                                    CupertinoIcons.refresh,
                                    size: 18,
                                    color: k.inkSecondary,
                                  ),
                                ),
                              ],
                            ),
                            0,
                          ),
                          const SizedBox(height: 20),
                          animateBlock(
                            HomeMetricsBar(
                              streakDays: metrics.streakDays,
                              precisionPct: precisionPct,
                              pendingHypercorrections:
                                  metrics.pendingHypercorrections,
                              isOffline: isOffline,
                              pendingSyncCount: pendingSync,
                            ),
                            1,
                          ),
                          const SizedBox(height: 20),
                          animateBlock(
                            HomeHeroCtaCard(
                              nextCard: nextCard,
                              dueCount: metrics.dueCount,
                              backlogCount: metrics.backlogCount,
                            ),
                            2,
                          ),
                          if (dueCards.isNotEmpty) ...[
                            const SizedBox(height: 22),
                            animateBlock(
                              HomeDueCarousel(cards: dueCards),
                              3,
                            ),
                          ],
                          if (!onboardingDone) ...[
                            const SizedBox(height: 20),
                            animateBlock(
                              KandlySurfaceCard(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Icon(
                                          CupertinoIcons.compass_fill,
                                          size: 20,
                                          color: k.accentInk,
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            '¿Nuevo en Kandly?',
                                            style: textTheme.titleMedium,
                                          ),
                                        ),
                                        IconButton(
                                          tooltip: 'Ocultar bienvenida',
                                          onPressed: () => ref
                                              .read(
                                                onboardingCompletedProvider
                                                    .notifier,
                                              )
                                              .setCompleted(true),
                                          icon: Icon(
                                            CupertinoIcons.xmark,
                                            size: 16,
                                            color: k.inkMuted,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Explora el recorrido rápido o abre el Cuaderno de Bienvenida interactivo para probar Apple Pencil, Lazo y Documento Editorial.',
                                      style: textTheme.bodySmall,
                                    ),
                                    const SizedBox(height: 12),
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 8,
                                      children: [
                                        FilledButton.tonalIcon(
                                          onPressed: () =>
                                              showOnboardingWalkthrough(
                                                context,
                                                ref,
                                              ),
                                          icon: const Icon(
                                            CupertinoIcons.play_circle,
                                            size: 15,
                                          ),
                                          label: const Text('Recorrido rápido'),
                                        ),
                                        OutlinedButton.icon(
                                          onPressed: () async {
                                            final db = ref.read(
                                              appDatabaseProvider,
                                            );
                                            final nb =
                                                await WelcomeNotebookSeeder
                                                    .ensureWelcomeNotebook(db);
                                            await ref
                                                .read(
                                                  onboardingCompletedProvider
                                                      .notifier,
                                                )
                                                .setCompleted(true);
                                            if (context.mounted) {
                                              context.go('/notebooks/${nb.id}');
                                            }
                                          },
                                          icon: const Icon(
                                            CupertinoIcons.book_fill,
                                            size: 15,
                                          ),
                                          label: const Text(
                                            'Cuaderno de Bienvenida',
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              4,
                            ),
                          ],
                          const SizedBox(height: 20),
                          animateBlock(
                            KandlySurfaceCard(
                              padding: const EdgeInsets.all(16),
                              child: Row(
                                children: [
                                  Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      color: k.accentSoft,
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: Icon(
                                      CupertinoIcons.doc_richtext,
                                      size: 20,
                                      color: k.accentInk,
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Tus apuntes y cuadernos',
                                          style: textTheme.titleSmall,
                                        ),
                                        Text(
                                          'Crea notas con Apple Pencil, organiza carpetas y convierte a LaTeX.',
                                          style: textTheme.bodySmall,
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  TextButton(
                                    onPressed: () => context.go('/notebooks'),
                                    child: const Text('Abrir'),
                                  ),
                                ],
                              ),
                            ),
                            5,
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
