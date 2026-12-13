import 'package:flutter/material.dart';

import '../theme/kandly_theme.dart';

class EditorialCard extends StatelessWidget {
  const EditorialCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(24),
    this.radius = 24,
    this.backgroundColor,
    this.borderColor,
    this.floatingShadow = false,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color? backgroundColor;
  final Color? borderColor;
  final bool floatingShadow;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    final box = Container(
      decoration: BoxDecoration(
        color: backgroundColor ?? k.surfaceRaised,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: borderColor ?? k.borderSubtle),
        boxShadow: floatingShadow ? k.elevationFloating : k.elevationCard,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius - 1),
        child: Material(
          color: Colors.transparent,
          child: onTap != null
              ? InkWell(
                  onTap: onTap,
                  borderRadius: BorderRadius.circular(radius - 1),
                  child: Padding(padding: padding, child: child),
                )
              : Padding(padding: padding, child: child),
        ),
      ),
    );
    return box;
  }
}
