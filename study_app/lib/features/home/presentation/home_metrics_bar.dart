import 'package:flutter/material.dart';

import '../../../core/theme/kandly_theme.dart';

/// Discreet secondary metrics row displayed above the primary Hoy hero card.
class HomeMetricsBar extends StatelessWidget {
  const HomeMetricsBar({
    super.key,
    required this.streakDays,
    required this.precisionPct,
    required this.pendingHypercorrections,
    required this.isOffline,
    required this.pendingSyncCount,
  });

  final int streakDays;
  final int? precisionPct;
  final int pendingHypercorrections;
  final bool isOffline;
  final int pendingSyncCount;

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    final streakUnit = streakDays == 1 ? 'día' : 'días';

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: k.borderSubtle),
          bottom: BorderSide(color: k.borderSubtle),
        ),
      ),
      child: Wrap(
        spacing: 24,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          _MetricPair(
            value: '$streakDays $streakUnit',
            label: 'Racha',
          ),
          _MetricPair(
            value: precisionPct != null ? '$precisionPct %' : '—',
            label: 'Precisión',
          ),
          if (pendingHypercorrections > 0)
            _MetricPair(
              value: '$pendingHypercorrections',
              label: 'Revisión prioritaria',
              valueColor: k.accentInk,
            ),
          if (isOffline || pendingSyncCount > 0)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: k.warning,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  isOffline
                      ? 'Sin conexión'
                      : '$pendingSyncCount por sincronizar',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: k.warning,
                        fontWeight: FontWeight.w500,
                      ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _MetricPair extends StatelessWidget {
  const _MetricPair({
    required this.value,
    required this.label,
    this.valueColor,
  });

  final String value;
  final String label;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    final textTheme = Theme.of(context).textTheme;

    return Semantics(
      label: '$label: $value',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Text(
            value,
            style: textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
              fontFeatures: const [FontFeature.tabularFigures()],
              color: valueColor ?? k.inkPrimary,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: textTheme.bodySmall?.copyWith(color: k.inkSecondary),
          ),
        ],
      ),
    );
  }
}
