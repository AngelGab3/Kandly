import 'package:flutter/cupertino.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/kandly_theme.dart';
import '../../../core/widgets/kandly_stationery_decor.dart';

/// Cohesive bento metric cards on Hoy aligned to the active theme palette.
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

    final cards = <Widget>[
      _BentoMetricCard(
        icon: CupertinoIcons.calendar,
        value: '$streakDays $streakUnit',
        label: 'Constancia',
        badgeBg: k.accentSoft,
        iconColor: k.accentInk,
      ),
      _BentoMetricCard(
        icon: CupertinoIcons.checkmark_alt_circle,
        value: precisionPct != null ? '$precisionPct %' : '—',
        label: 'Precisión',
        badgeBg: k.successSoft,
        iconColor: k.success,
      ),
      if (pendingHypercorrections > 0)
        _BentoMetricCard(
          icon: CupertinoIcons.bookmark,
          value: '$pendingHypercorrections',
          label: 'Revisión prioritaria',
          badgeBg: k.accentSoft,
          iconColor: k.accentInk,
          valueColor: k.accentInk,
        ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final useRow = constraints.maxWidth >= 520 &&
                MediaQuery.textScalerOf(context).scale(1.0) <= 1.2;
            if (useRow) {
              return Row(
                children: [
                  for (var i = 0; i < cards.length; i++) ...[
                    if (i > 0) const SizedBox(width: 12),
                    Expanded(child: cards[i]),
                  ],
                ],
              );
            }
            return Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final card in cards)
                  ConstrainedBox(
                    constraints:
                        const BoxConstraints(minWidth: 150, maxWidth: 260),
                    child: card,
                  ),
              ],
            );
          },
        ),
        if (isOffline || pendingSyncCount > 0) ...[
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerLeft,
            child: KandlyPillBadge(
              icon: isOffline
                  ? CupertinoIcons.wifi_slash
                  : CupertinoIcons.arrow_2_circlepath,
              label: isOffline
                  ? 'Sin conexión · guardado local'
                  : '$pendingSyncCount por sincronizar',
              backgroundColor: k.warningSoft,
              foregroundColor: k.warning,
              borderColor: k.warning.withValues(alpha: 0.25),
            ),
          ),
        ],
      ],
    );
  }
}

class _BentoMetricCard extends StatelessWidget {
  const _BentoMetricCard({
    required this.icon,
    required this.value,
    required this.label,
    required this.badgeBg,
    required this.iconColor,
    this.valueColor,
  });

  final IconData icon;
  final String value;
  final String label;
  final Color badgeBg;
  final Color iconColor;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;

    return Semantics(
      label: '$label: $value',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
        decoration: BoxDecoration(
          color: k.surfaceRaised,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: k.borderSubtle, width: 1.1),
          boxShadow: k.elevationSoft,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            PastelIconBadge(
              icon: icon,
              backgroundColor: badgeBg,
              iconColor: iconColor,
              size: 38,
              iconSize: 18,
              radius: 13,
            ),
            const SizedBox(width: 12),
            Flexible(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: AppTheme.fontDisplay,
                      fontSize: 19,
                      height: 1.15,
                      fontWeight: FontWeight.w800,
                      fontFeatures: const [FontFeature.tabularFigures()],
                      color: valueColor ?? k.inkPrimary,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: AppTheme.fontBody,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                      color: k.inkSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
