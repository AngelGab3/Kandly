import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/kandly_theme.dart';
import '../../../core/widgets/editorial_svg_accent.dart';

class HomeKpiStrip extends StatelessWidget {
  const HomeKpiStrip({
    super.key,
    required this.dueCount,
    required this.streakDays,
    required this.precisionPct,
    required this.compact,
  });

  final int dueCount;
  final int streakDays;
  final int precisionPct;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    return Container(
      decoration: BoxDecoration(
        color: k.surfaceTinted,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: k.borderSubtle),
      ),
      child: Stack(
        children: [
          if (!compact)
            Positioned(
              right: 14,
              top: 10,
              child: EditorialSvgAccent(
                assetPath: 'assets/illustrations/dot_matrix_4x4.svg',
                width: 34,
                height: 34,
                opacity: k.isDark ? 0.35 : 0.65,
              ),
            ),
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 16 : 28,
              vertical: compact ? 18 : 22,
            ),
            child: IntrinsicHeight(
              child: Row(
                children: [
                  Expanded(
                    child: _KpiMetricCell(
                      value: '$dueCount',
                      label: 'EN COLA FSRS',
                      highlight: dueCount > 0,
                      compact: compact,
                    ),
                  ),
                  VerticalDivider(width: 24, thickness: 1, color: k.borderSubtle),
                  Expanded(
                    child: _KpiMetricCell(
                      value: '$streakDays d',
                      label: 'RACHA ACTIVA',
                      highlight: false,
                      compact: compact,
                    ),
                  ),
                  VerticalDivider(width: 24, thickness: 1, color: k.borderSubtle),
                  Expanded(
                    child: _KpiMetricCell(
                      value: '$precisionPct%',
                      label: 'PRECISIÓN 7D',
                      highlight: false,
                      compact: compact,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _KpiMetricCell extends StatelessWidget {
  const _KpiMetricCell({
    required this.value,
    required this.label,
    required this.highlight,
    required this.compact,
  });

  final String value;
  final String label;
  final bool highlight;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    final valStyle = TextStyle(
      fontFamily: AppTheme.fontDisplay,
      fontSize: compact ? 26 : 34,
      fontWeight: FontWeight.w600,
      height: 1.08,
      fontFeatures: const [FontFeature.tabularFigures()],
      color: highlight ? k.accentInk : k.inkPrimary,
    );

    return Semantics(
      label: '$label: $value',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(value, style: valStyle),
          const SizedBox(height: 6),
          Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTheme.microMeta(context, color: k.inkSecondary),
          ),
        ],
      ),
    );
  }
}
