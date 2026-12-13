import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../theme/app_theme.dart';
import '../theme/kandly_theme.dart';

class KandlyMonogram extends StatelessWidget {
  const KandlyMonogram({super.key, this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    final size = compact ? 32.0 : 40.0;
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: k.surfaceTinted,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: k.borderSubtle),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Text(
              'K',
              style: TextStyle(
                fontFamily: AppTheme.fontDisplay,
                fontSize: compact ? 18 : 22,
                fontWeight: FontWeight.w700,
                color: k.inkPrimary,
              ),
            ),
            Positioned(
              right: 3,
              top: 3,
              child: SvgPicture.asset(
                'assets/illustrations/starburst_4pt.svg',
                width: compact ? 8 : 10,
                height: compact ? 8 : 10,
              ),
            ),
          ],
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
