import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../core/theme/kandly_theme.dart';
import '../../../core/widgets/editorial_card.dart';
import '../../../core/widgets/editorial_scaffold.dart';
import 'home_bento_panels.dart';
import 'home_editorial_header.dart';
import 'home_hero_concept_card.dart';
import 'home_kpi_strip.dart';
import 'home_subject_map_card.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final metricsAsync = ref.watch(homeMetricsProvider);
    final dueAsync = ref.watch(dueCardsPreviewProvider);
    final mode = ref.watch(themeModeProvider);
    final k = context.kandly;
    final disableMotion = MediaQuery.disableAnimationsOf(context);

    void refreshAll() {
      ref.invalidate(homeMetricsProvider);
      ref.invalidate(dueCardsPreviewProvider);
    }

    return EditorialScaffold(
      activeTab: KandlyNavTab.home,
      trailingAction: IconButton(
        tooltip: mode == ThemeMode.dark ? 'Cambiar a Papel Claro' : 'Cambiar a Tinta Oscura',
        icon: Icon(
          mode == ThemeMode.dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
          color: k.inkSecondary,
        ),
        onPressed: () {
          ref.read(themeModeProvider.notifier).setMode(
                mode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark,
              );
        },
      ),
      body: SafeArea(
        child: metricsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: EditorialCard(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('Sin conexión temporal con el índice local', style: Theme.of(context).textTheme.titleLarge),
                    const SizedBox(height: 8),
                    Text('$err', style: Theme.of(context).textTheme.bodyMedium),
                    const SizedBox(height: 16),
                    FilledButton(onPressed: refreshAll, child: const Text('Reintentar')),
                  ],
                ),
              ),
            ),
          ),
          data: (metrics) {
            final dueResult = dueAsync.asData?.value;
            final nextCard = (dueResult != null && dueResult.cards.isNotEmpty)
                ? dueResult.cards.first
                : null;
            final isOffline = dueResult?.isOffline ?? false;
            final pendingSync = dueResult?.pendingSyncCount ?? 0;
            final precisionPct = metrics.calibrationAccuracyC3 != null
                ? (metrics.calibrationAccuracyC3! * 100).round()
                : 0;

            return LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= 900;
                final compact = constraints.maxWidth < 680;
                final pad = compact ? 16.0 : 32.0;

                Widget animateBlock(Widget w, int order) {
                  if (disableMotion) return w;
                  return w
                      .animate(delay: Duration(milliseconds: 45 * order))
                      .fadeIn(duration: 240.ms, curve: Curves.easeOutCubic)
                      .slideY(begin: 0.04, end: 0, duration: 240.ms, curve: Curves.easeOutCubic);
                }

                return SingleChildScrollView(
                  padding: EdgeInsets.symmetric(horizontal: pad, vertical: compact ? 16 : 28),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1120),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          animateBlock(
                            HomeEditorialHeader(
                              dueCount: metrics.dueCount,
                              isOffline: isOffline,
                              isCompact: compact,
                              onRefresh: refreshAll,
                            ),
                            0,
                          ),
                          const SizedBox(height: 24),
                          animateBlock(
                            HomeKpiStrip(
                              dueCount: metrics.dueCount,
                              streakDays: metrics.streakDays,
                              precisionPct: precisionPct,
                              compact: compact,
                            ),
                            1,
                          ),
                          const SizedBox(height: 20),
                          if (wide)
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  flex: 6,
                                  child: animateBlock(
                                    HomeHeroConceptCard(
                                      nextCard: nextCard,
                                      dueCount: metrics.dueCount,
                                      backlogCount: metrics.backlogCount,
                                    ),
                                    2,
                                  ),
                                ),
                                const SizedBox(width: 20),
                                Expanded(
                                  flex: 4,
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: [
                                      animateBlock(
                                        HomeCalibrationCard(
                                          metrics: metrics,
                                          pendingSyncCount: pendingSync,
                                        ),
                                        3,
                                      ),
                                      const SizedBox(height: 20),
                                      animateBlock(
                                        HomeSubjectMapCard(
                                          breakdown: metrics.subjectBreakdown,
                                          activeTotal: metrics.activeTotal,
                                        ),
                                        4,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            )
                          else ...[
                            animateBlock(
                              HomeHeroConceptCard(
                                nextCard: nextCard,
                                dueCount: metrics.dueCount,
                                backlogCount: metrics.backlogCount,
                              ),
                              2,
                            ),
                            const SizedBox(height: 16),
                            animateBlock(
                              HomeCalibrationCard(
                                metrics: metrics,
                                pendingSyncCount: pendingSync,
                              ),
                              3,
                            ),
                            const SizedBox(height: 16),
                            animateBlock(
                              HomeSubjectMapCard(
                                breakdown: metrics.subjectBreakdown,
                                activeTotal: metrics.activeTotal,
                              ),
                              4,
                            ),
                          ],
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
