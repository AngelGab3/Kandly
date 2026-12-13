import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/kandly_theme.dart';
import '../../../core/widgets/editorial_card.dart';
import '../../session/domain/study_models.dart';

class HomeCalibrationCard extends StatelessWidget {
  const HomeCalibrationCard({
    super.key,
    required this.metrics,
    required this.pendingSyncCount,
  });

  final HomeMetrics metrics;
  final int pendingSyncCount;

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    final accC3 = metrics.calibrationAccuracyC3;
    final c3Text = accC3 == null ? 'Sin datos' : '${(accC3 * 100).round()}%';

    return EditorialCard(
      radius: 24,
      backgroundColor: k.sageSurface.withValues(alpha: k.isDark ? 0.8 : 0.65),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'CALIBRACIÓN METACOGNITIVA',
                  style: AppTheme.labelMeta(context, color: k.inkSecondary),
                ),
              ),
              const SizedBox(width: 8),
              Icon(Icons.psychology_alt_outlined, size: 18, color: k.secondary),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                c3Text,
                style: Theme.of(context).textTheme.displayLarge?.copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'acierto con Confianza Alta (n=${metrics.calibrationC3Total})',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Divider(color: k.borderSubtle),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              _CalibrationTag(
                label: 'Hipercorrecciones activas',
                value: '${metrics.pendingHypercorrections}',
                toneColor: metrics.pendingHypercorrections > 0 ? k.accentInk : k.inkPrimary,
              ),
              _CalibrationTag(
                label: 'Cola de sincronización',
                value: pendingSyncCount == 0 ? 'Al día' : '$pendingSyncCount pendientes',
                toneColor: pendingSyncCount > 0 ? k.warning : k.success,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CalibrationTag extends StatelessWidget {
  const _CalibrationTag({
    required this.label,
    required this.value,
    required this.toneColor,
  });

  final String label;
  final String value;
  final Color toneColor;

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: k.surfaceRaised,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: k.borderSubtle),
      ),
      child: Wrap(
        spacing: 4,
        runSpacing: 2,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text('$label:', style: Theme.of(context).textTheme.bodySmall),
          Text(
            value,
            style: AppTheme.labelMeta(context, color: toneColor).copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
