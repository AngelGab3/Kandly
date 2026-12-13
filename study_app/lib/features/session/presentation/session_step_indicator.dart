import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/kandly_theme.dart';
import 'session_step.dart';

class SessionTopBar extends StatelessWidget {
  const SessionTopBar({
    super.key,
    required this.currentIndex,
    required this.totalCount,
    required this.step,
    required this.isOffline,
    required this.onBack,
  });

  final int currentIndex;
  final int totalCount;
  final SessionStep step;
  final bool isOffline;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    final textTheme = Theme.of(context).textTheme;
    final hasCards = totalCount > 0;
    final progress = hasCards ? (currentIndex + 1) / totalCount : 0.0;

    return Container(
      decoration: BoxDecoration(
        color: k.surface,
        border: Border(bottom: BorderSide(color: k.borderSubtle)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              Semantics(
                button: true,
                label: 'Volver a Hoy',
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: onBack,
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 44),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          CupertinoIcons.chevron_back,
                          size: 18,
                          color: k.accentInk,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Hoy',
                          style: textTheme.bodyMedium?.copyWith(
                            color: k.accentInk,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              if (hasCards)
                Expanded(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 340),
                      child: Row(
                        children: [
                          Text(
                            '${currentIndex + 1} de $totalCount',
                            style: textTheme.bodyMedium?.copyWith(
                              color: k.inkPrimary,
                              fontWeight: FontWeight.w600,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(999),
                              child: LinearProgressIndicator(
                                value: progress.clamp(0.0, 1.0),
                                minHeight: 4,
                                backgroundColor: k.surfaceSunken,
                                valueColor: AlwaysStoppedAnimation(k.accent),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              else
                const Spacer(),
              const SizedBox(width: 12),
              if (hasCards)
                Flexible(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (isOffline) ...[
                        Container(
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(
                            color: k.warning,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                      ],
                      Flexible(
                        child: Text(
                          step.stepIndicatorLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodySmall?.copyWith(
                            color: k.inkMuted,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
