import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '1. Calibración Metacognitiva',
              style: theme.textTheme.titleMedium?.copyWith(
                color: theme.colorScheme.secondary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Antes de responder, sella tu nivel de certeza:',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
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
                          HapticFeedback.mediumImpact();
                          onSelect(val);
                        },
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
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
    final theme = Theme.of(context);
    return Semantics(
      button: true,
      selected: selected,
      enabled: enabled,
      label: 'Confianza $badge: $label',
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: enabled ? onTap : null,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
          decoration: BoxDecoration(
            color: selected
                ? theme.colorScheme.primary
                : theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected ? theme.colorScheme.primary : theme.dividerColor,
              width: selected ? 1.8 : 1.0,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 24,
                height: 24,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: selected
                        ? theme.colorScheme.onPrimary
                        : theme.colorScheme.secondary,
                    width: 1.4,
                  ),
                ),
                child: Text(
                  badge,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                    color: selected
                        ? theme.colorScheme.onPrimary
                        : theme.colorScheme.secondary,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13.5,
                    color: selected
                        ? theme.colorScheme.onPrimary
                        : theme.colorScheme.onSurface,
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
