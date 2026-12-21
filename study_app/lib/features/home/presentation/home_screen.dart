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
import '../../../core/widgets/kandly_stationery_decor.dart';
import '../../../core/widgets/kandly_surface_card.dart';
import '../../tutorial/tutorial_screen.dart';
import '../../tutorial/welcome_notebook_seeder.dart';
import 'home_due_carousel.dart';
import 'home_hero_cta_card.dart';
import 'home_metrics_bar.dart';
import 'home_recent_notebooks_shelf.dart';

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
      ref.invalidate(homeRecentNotebooksProvider);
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
                final vPad = compact ? 16.0 : 28.0;

                Widget animateBlock(Widget w, int order) {
                  if (disableMotion) return w;
                  return w
                      .animate(delay: Duration(milliseconds: 36 * order))
                      .fadeIn(duration: 210.ms, curve: Curves.easeOutCubic)
                      .slideY(
                        begin: 0.025,
                        end: 0,
                        duration: 210.ms,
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
                      constraints: const BoxConstraints(maxWidth: 880),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          animateBlock(
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        formatLongSpanishDate(now),
                                        style: textTheme.bodySmall?.copyWith(
                                          color: k.inkSecondary,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        _cozyGreetingForHour(now.hour),
                                        style: textTheme.displayLarge,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    IconButton(
                                      tooltip: 'Actualizar',
                                      onPressed: refreshAll,
                                      style: IconButton.styleFrom(
                                        minimumSize: const Size(42, 42),
                                        backgroundColor: k.surfaceRaised,
                                        side: BorderSide(color: k.borderSubtle),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(14),
                                        ),
                                      ),
                                      icon: Icon(
                                        CupertinoIcons.refresh,
                                        size: 17,
                                        color: k.inkSecondary,
                                      ),
                                    ),
                                    const KandlyCompactHeaderActions(),
                                  ],
                                ),
                              ],
                            ),
                            0,
                          ),
                          const SizedBox(height: 18),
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
                          const SizedBox(height: 22),
                          animateBlock(
                            HomeHeroCtaCard(
                              nextCard: nextCard,
                              dueCount: metrics.dueCount,
                              backlogCount: metrics.backlogCount,
                            ),
                            2,
                          ),
                          const SizedBox(height: 26),
                          animateBlock(
                            const HomeRecentNotebooksShelf(),
                            3,
                          ),
                          if (dueCards.isNotEmpty) ...[
                            const SizedBox(height: 26),
                            animateBlock(
                              HomeDueCarousel(cards: dueCards),
                              4,
                            ),
                          ],
                          if (!onboardingDone) ...[
                            const SizedBox(height: 24),
                            animateBlock(
                              KandlySurfaceCard(
                                padding: const EdgeInsets.all(20),
                                backgroundColor: k.accentSoft.withValues(
                                  alpha: k.isDark ? 0.55 : 0.65,
                                ),
                                borderColor: k.accent.withValues(alpha: 0.2),
                                washiColor: k.accentSoft,
                                washiAlignment: Alignment.topLeft,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        PastelIconBadge(
                                          icon: CupertinoIcons.compass_fill,
                                          backgroundColor:
                                              k.surfaceRaised.withValues(
                                            alpha: k.isDark ? 0.55 : 0.92,
                                          ),
                                          iconColor: k.accentInk,
                                          size: 38,
                                          iconSize: 19,
                                          radius: 13,
                                        ),
                                        const SizedBox(width: 12),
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
                                            color: k.inkSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      'Explora el recorrido rápido o abre el Cuaderno de Bienvenida interactivo para probar Apple Pencil, Lazo y Documento Editorial.',
                                      style: textTheme.bodyMedium?.copyWith(
                                        color: k.inkPrimary.withValues(
                                          alpha: 0.82,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 14),
                                    Wrap(
                                      spacing: 10,
                                      runSpacing: 8,
                                      children: [
                                        FilledButton.tonalIcon(
                                          onPressed: () =>
                                              showOnboardingWalkthrough(
                                                context,
                                                ref,
                                              ),
                                          style: FilledButton.styleFrom(
                                            backgroundColor: k.surfaceRaised,
                                            foregroundColor: k.inkPrimary,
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
                              5,
                            ),
                          ],
                          const SizedBox(height: 12),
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
