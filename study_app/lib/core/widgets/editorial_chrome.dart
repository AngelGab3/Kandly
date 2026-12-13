import 'package:flutter/material.dart';

import '../theme/kandly_theme.dart';

class KandlyMonogram extends StatelessWidget {
  const KandlyMonogram({super.key, this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    final size = compact ? 36.0 : 48.0;
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        padding: EdgeInsets.all(compact ? 3 : 4),
        decoration: BoxDecoration(
          color: k.isDark ? k.surfaceRaised : k.surfaceTinted.withValues(alpha: 0.65),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: k.borderSubtle),
        ),
        child: Image.asset(
          'assets/branding/kandly_logo.png',
          fit: BoxFit.contain,
        ),
      ),
    );
  }
}

class TopNavTabPill extends StatelessWidget {
  const TopNavTabPill({
    super.key,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: active ? k.surfaceTinted : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: active ? k.accentInk : k.inkSecondary,
                ),
          ),
        ),
      ),
    );
  }
}
