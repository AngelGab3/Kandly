import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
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
    final progress =
        hasCards ? ((currentIndex + 1) / totalCount).clamp(0.0, 1.0) : 0.0;

    return Container(
      decoration: BoxDecoration(
        color: k.surfaceRaised.withValues(alpha: k.isDark ? 0.92 : 0.94),
        border: Border(bottom: BorderSide(color: k.borderSubtle)),
        boxShadow: k.elevationSoft,
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            children: [
              Semantics(
                button: true,
                label: 'Volver a Hoy',
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: onBack,
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 40),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          CupertinoIcons.chevron_back,
                          size: 17,
                          color: k.accentInk,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Hoy',
                          style: TextStyle(
                            fontFamily: AppTheme.fontDisplay,
                            fontSize: 15,
                            color: k.accentInk,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              if (hasCards)
                Expanded(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 380),
                      child: Row(
                        children: [
                          Text(
                            '${currentIndex + 1} de $totalCount',
                            style: textTheme.labelMedium?.copyWith(
                              color: k.inkPrimary,
                              fontWeight: FontWeight.w700,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: LayoutBuilder(
                              builder: (context, constraints) {
                                final fillWidth =
                                    constraints.maxWidth * progress;
                                return Container(
                                  height: 10,
                                  decoration: BoxDecoration(
                                    color: k.surfaceSunken,
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(
                                      color: k.borderSubtle,
                                      width: 0.8,
                                    ),
                                  ),
                                  alignment: Alignment.centerLeft,
                                  child: AnimatedContainer(
                                    duration:
                                        const Duration(milliseconds: 240),
                                    curve: Curves.easeOutCubic,
                                    width: fillWidth.clamp(
                                      12.0,
                                      constraints.maxWidth,
                                    ),
                                    height: 10,
                                    decoration: BoxDecoration(
                                      color: k.accent,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Align(
                                      alignment: Alignment.topCenter,
                                      child: Container(
                                        margin: const EdgeInsets.symmetric(
                                          horizontal: 5,
                                          vertical: 2,
                                        ),
                                        height: 2,
                                        decoration: BoxDecoration(
                                          color: Colors.white
                                              .withValues(alpha: 0.35),
                                          borderRadius:
                                              BorderRadius.circular(999),
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              },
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
                            color: k.inkSecondary,
                            fontWeight: FontWeight.w600,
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
