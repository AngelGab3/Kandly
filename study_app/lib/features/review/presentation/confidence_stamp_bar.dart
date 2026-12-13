import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/kandly_theme.dart';
import '../../../core/widgets/editorial_card.dart';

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

  static const _options = <(int, String, String)>[
    (1, '1', 'Dudo'),
    (2, '2', 'Probable'),
    (3, '3', 'Seguro'),
  ];

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    final textTheme = Theme.of(context).textTheme;
    return EditorialCard(
      radius: 22,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 4,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                '1. CALIBRACIÓN METACOGNITIVA',
                style: AppTheme.labelMeta(context, color: k.secondary),
              ),
              Text('Teclas 1 · 2 · 3', style: AppTheme.microMeta(context)),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Antes de responder, sella tu nivel de certeza:',
            style: textTheme.bodyMedium,
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              for (final (val, badge, label) in _options)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: _ConfidenceStampTile(
                      badge: badge,
                      label: label,
                      selected: selectedConfidence == val,
                      enabled: enabled,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        onSelect(val);
                      },
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ConfidenceStampTile extends StatelessWidget {
  const _ConfidenceStampTile({
    required this.badge,
    required this.label,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final String badge;
  final String label;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return Semantics(
      button: true,
      selected: selected,
      enabled: enabled,
      label: 'Confianza $badge: $label',
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: enabled ? onTap : null,
        child: AnimatedContainer(
          duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          constraints: const BoxConstraints(minHeight: 52),
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
          decoration: BoxDecoration(
            color: selected ? k.accentCta : k.surfaceSunken,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected ? k.accentCta : k.borderSubtle,
              width: selected ? 1.5 : 1.0,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (selected)
                Padding(
                  padding: const EdgeInsets.only(right: 5),
                  child: ExcludeSemantics(
                    child: SvgPicture.asset(
                      'assets/illustrations/hand_star_badge.svg',
                      width: 18,
                      height: 18,
                      colorFilter: ColorFilter.mode(k.onAccent, BlendMode.srcIn),
                    ),
                  ),
                )
              else
                Container(
                  width: 20,
                  height: 20,
                  margin: const EdgeInsets.only(right: 5),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: k.secondary, width: 1.3),
                  ),
                  child: Text(
                    badge,
                    style: AppTheme.microMeta(context, color: k.secondary),
                  ),
                ),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        fontSize: 13,
                        color: selected ? k.onAccent : k.inkPrimary,
                      ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
