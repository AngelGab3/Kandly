import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/kandly_theme.dart';
import '../../../core/widgets/kandly_surface_card.dart';

class ConfidenceStampBar extends StatelessWidget {
  const ConfidenceStampBar({
    super.key,
    required this.selectedConfidence,
    required this.onSelect,
    this.enabled = true,
  });

  final int? selectedConfidence;
  final ValueChanged<int> onSelect;
  final bool enabled;

  static const _options = <(int, String, String, String)>[
    (1, '1', 'Dudo', 'Intuición parcial'),
    (2, '2', 'Probable', 'Idea central'),
    (3, '3', 'Seguro', 'Puedo demostrarlo'),
  ];

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    final textTheme = Theme.of(context).textTheme;

    return KandlySurfaceCard(
      padding: const EdgeInsets.all(24),
      washiColor: k.accentSoft,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '¿Qué tan seguro estás?',
            style: textTheme.headlineMedium,
          ),
          const SizedBox(height: 6),
          Text(
            'Registra tu nivel de certeza antes de escribir o hablar. Esto ayuda a detectar puntos ciegos.',
            style: textTheme.bodyMedium?.copyWith(color: k.inkSecondary),
          ),
          const SizedBox(height: 20),
          LayoutBuilder(
            builder: (context, constraints) {
              final narrow = constraints.maxWidth < 400;
              if (narrow) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final (val, badge, label, sub) in _options) ...[
                      _ConfidenceOptionTile(
                        value: val,
                        badge: badge,
                        label: label,
                        subtitle: sub,
                        selected: selectedConfidence == val,
                        enabled: enabled,
                        compact: true,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          onSelect(val);
                        },
                      ),
                      if (val < 3) const SizedBox(height: 10),
                    ],
                  ],
                );
              }

              return IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < _options.length; i++) ...[
                      if (i > 0) const SizedBox(width: 10),
                      Expanded(
                        child: () {
                          final (val, badge, label, sub) = _options[i];
                          return _ConfidenceOptionTile(
                            value: val,
                            badge: badge,
                            label: label,
                            subtitle: sub,
                            selected: selectedConfidence == val,
                            enabled: enabled,
                            compact: false,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              onSelect(val);
                            },
                          );
                        }(),
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 14),
          Text(
            'Atajos de teclado: pulsa 1, 2 o 3.',
            style: textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _ConfidenceOptionTile extends StatelessWidget {
  const _ConfidenceOptionTile({
    required this.value,
    required this.badge,
    required this.label,
    required this.subtitle,
    required this.selected,
    required this.enabled,
    required this.compact,
    required this.onTap,
  });

  final int value;
  final String badge;
  final String label;
  final String subtitle;
  final bool selected;
  final bool enabled;
  final bool compact;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final textTheme = Theme.of(context).textTheme;

    final bg = selected ? k.accentSoft : k.surfaceRaised;
    final activeBorder = k.accentCta;
    final fg = k.inkPrimary;
    final subFg = k.inkSecondary;

    return Semantics(
      button: true,
      selected: selected,
      enabled: enabled,
      label: 'Confianza $badge: $label. $subtitle',
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: enabled ? onTap : null,
        child: AnimatedContainer(
          duration:
              reduceMotion ? Duration.zero : const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          constraints: BoxConstraints(minHeight: compact ? 62 : 102),
          margin: EdgeInsets.only(bottom: selected ? 1 : 3, top: selected ? 2 : 0),
          padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 12),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected ? activeBorder : k.borderSubtle,
              width: selected ? 2.0 : 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: selected
                    ? k.ctaDepth.withValues(alpha: k.isDark ? 0.55 : 0.35)
                    : k.surfaceSunken,
                offset: Offset(0, selected ? 1.5 : 3),
                blurRadius: 0,
              ),
            ],
          ),
          child: compact
              ? Row(
                  children: [
                    _NumberCircle(
                      badge: badge,
                      bg: selected ? activeBorder : k.surfaceSunken,
                      fg: selected ? k.onAccent : k.inkSecondary,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            label,
                            style: textTheme.titleSmall?.copyWith(color: fg),
                          ),
                          Text(
                            subtitle,
                            style: textTheme.labelSmall?.copyWith(color: subFg),
                          ),
                        ],
                      ),
                    ),
                  ],
                )
              : Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _NumberCircle(
                      badge: badge,
                      bg: selected ? activeBorder : k.surfaceSunken,
                      fg: selected ? k.onAccent : k.inkSecondary,
                    ),
                    const SizedBox(height: 9),
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleSmall?.copyWith(
                        color: fg,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: textTheme.labelSmall?.copyWith(color: subFg),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

class _NumberCircle extends StatelessWidget {
  const _NumberCircle({
    required this.badge,
    required this.bg,
    required this.fg,
  });

  final String badge;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 28,
      height: 28,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: bg,
        shape: BoxShape.circle,
      ),
      child: Text(
        badge,
        style: TextStyle(
          fontFamily: AppTheme.fontDisplay,
          fontSize: 13.5,
          fontWeight: FontWeight.w800,
          color: fg,
        ),
      ),
    );
  }
}
