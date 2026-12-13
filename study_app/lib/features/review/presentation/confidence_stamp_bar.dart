import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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
          Container(
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              color: k.surfaceSunken,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: k.borderSubtle),
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final narrow = constraints.maxWidth < 380;
                if (narrow) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final (val, badge, label, sub) in _options) ...[
                        _ConfidenceOptionTile(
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
                        if (val < 3) const SizedBox(height: 6),
                      ],
                    ],
                  );
                }

                return IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final (val, badge, label, sub) in _options)
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 3),
                            child: _ConfidenceOptionTile(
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
                            ),
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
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
    required this.badge,
    required this.label,
    required this.subtitle,
    required this.selected,
    required this.enabled,
    required this.compact,
    required this.onTap,
  });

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
    final fg = selected ? k.onAccent : k.inkPrimary;
    final subFg = selected ? k.onAccent.withValues(alpha: 0.88) : k.inkMuted;

    return Semantics(
      button: true,
      selected: selected,
      enabled: enabled,
      label: 'Confianza $badge: $label. $subtitle',
      child: InkWell(
        borderRadius: BorderRadius.circular(13),
        onTap: enabled ? onTap : null,
        child: AnimatedContainer(
          duration:
              reduceMotion ? Duration.zero : const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          constraints: BoxConstraints(minHeight: compact ? 56 : 84),
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
          decoration: BoxDecoration(
            color: selected ? k.accentCta : Colors.transparent,
            borderRadius: BorderRadius.circular(13),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: k.shadowTint,
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: compact
              ? Row(
                  children: [
                    _NumberCircle(badge: badge, fg: fg),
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
                    _NumberCircle(badge: badge, fg: fg),
                    const SizedBox(height: 8),
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleSmall?.copyWith(color: fg),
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
  const _NumberCircle({required this.badge, required this.fg});

  final String badge;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 24,
      height: 24,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: fg, width: 1.5),
      ),
      child: Text(
        badge,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: fg,
        ),
      ),
    );
  }
}
