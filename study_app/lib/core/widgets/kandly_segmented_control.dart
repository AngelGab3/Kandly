import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_theme.dart';
import '../theme/kandly_theme.dart';

class KandlySegmentItem<T> {
  const KandlySegmentItem({
    required this.value,
    required this.label,
    this.icon,
  });

  final T value;
  final String label;
  final IconData? icon;
}

/// Plush rounded segmented control with >= 44 pt touch targets and
/// respect for reduce-motion.
class KandlySegmentedControl<T> extends StatelessWidget {
  const KandlySegmentedControl({
    super.key,
    required this.items,
    required this.selected,
    required this.onSelected,
    this.useAccentThumb = false,
  });

  final List<KandlySegmentItem<T>> items;
  final T selected;
  final ValueChanged<T> onSelected;
  final bool useAccentThumb;

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    final disableMotion = MediaQuery.disableAnimationsOf(context);

    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: k.surfaceSunken,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: k.borderSubtle),
      ),
      child: Row(
        children: [
          for (final item in items)
            Expanded(
              child: _SegmentButton(
                label: item.label,
                icon: item.icon,
                isSelected: item.value == selected,
                useAccentThumb: useAccentThumb,
                disableMotion: disableMotion,
                onTap: () {
                  if (item.value != selected) {
                    HapticFeedback.selectionClick();
                    onSelected(item.value);
                  }
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _SegmentButton extends StatelessWidget {
  const _SegmentButton({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.useAccentThumb,
    required this.disableMotion,
    required this.onTap,
  });

  final String label;
  final IconData? icon;
  final bool isSelected;
  final bool useAccentThumb;
  final bool disableMotion;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    final activeBg = useAccentThumb ? k.accentCta : k.surfaceRaised;
    final activeFg = useAccentThumb ? k.onAccent : k.inkPrimary;
    final fg = isSelected ? activeFg : k.inkSecondary;

    return Semantics(
      button: true,
      selected: isSelected,
      label: label,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: AnimatedContainer(
          duration:
              disableMotion ? Duration.zero : const Duration(milliseconds: 190),
          curve: Curves.easeOutCubic,
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: isSelected ? activeBg : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
            border: isSelected
                ? Border.all(
                    color: useAccentThumb ? k.ctaDepth : k.borderSubtle,
                    width: 1.0,
                  )
                : null,
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: k.shadowTint,
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 16, color: fg),
                const SizedBox(width: 6),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: AppTheme.fontDisplay,
                    fontSize: 14.5,
                    color: fg,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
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
