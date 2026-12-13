import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/kandly_theme.dart';
import '../../../core/widgets/editorial_svg_accent.dart';

class HomeEditorialHeader extends StatelessWidget {
  const HomeEditorialHeader({
    super.key,
    required this.dueCount,
    required this.isOffline,
    required this.isCompact,
    required this.onRefresh,
  });

  final int dueCount;
  final bool isOffline;
  final bool isCompact;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    final textTheme = Theme.of(context).textTheme;
    final headlineStyle = isCompact
        ? textTheme.displayLarge
        : AppTheme.displayHero(context);

    final now = DateTime.now();
    const months = [
      'ENE', 'FEB', 'MAR', 'ABR', 'MAY', 'JUN',
      'JUL', 'AGO', 'SEP', 'OCT', 'NOV', 'DIC',
    ];
    final dateStamp =
        '${now.day.toString().padLeft(2, '0')} ${months[now.month - 1]} ${now.year}  ·  FSRS R=0.90';

    return Stack(
      clipBehavior: Clip.none,
      children: [
        if (!isCompact)
          Positioned(
            right: -12,
            top: -28,
            child: EditorialSvgAccent(
              assetPath: 'assets/illustrations/organic_blob_peach.svg',
              width: 190,
              height: 190,
              opacity: k.isDark ? 0.14 : 0.72,
            ),
          ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(dateStamp, style: AppTheme.labelMeta(context)),
                const SizedBox(width: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: isOffline ? k.warningSoft : k.successSoft,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    isOffline ? 'OFFLINE' : 'SINCRONIZADO',
                    style: AppTheme.microMeta(
                      context,
                      color: isOffline ? k.warning : k.success,
                    ),
                  ),
                ),
                const Spacer(),
                IconButton(
                  tooltip: 'Actualizar métricas y cola FSRS',
                  onPressed: onRefresh,
                  icon: Icon(Icons.refresh_rounded, color: k.inkSecondary),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text.rich(
              TextSpan(
                style: headlineStyle,
                children: [
                  const TextSpan(text: 'Consolidación\n'),
                  TextSpan(
                    text: dueCount > 0 ? 'en curso' : 'al día',
                    style: TextStyle(
                      color: k.accentInk,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              dueCount > 0
                  ? 'Sesión neurocognitiva intercalada: recuerdo activo, calibración y síntesis formal.'
                  : 'Tu memoria espaciada no presenta conceptos vencidos en este corte.',
              style: textTheme.bodyLarge?.copyWith(color: k.inkSecondary),
            ),
          ],
        ),
      ],
    );
  }
}
