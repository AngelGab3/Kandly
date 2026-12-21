import 'package:flutter/material.dart';

import '../theme/kandly_theme.dart';
import 'kandly_stationery_decor.dart';

/// Plush stationery surface card with super-rounded continuous corners, soft
/// warm shadow, and an optional subtle washi tape accent strip.
class KandlySurfaceCard extends StatelessWidget {
  const KandlySurfaceCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(24),
    this.radius = 24,
    this.backgroundColor,
    this.borderColor,
    this.elevated = false,
    this.washiColor,
    this.washiAlignment = Alignment.topRight,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color? backgroundColor;
  final Color? borderColor;
  final bool elevated;
  final Color? washiColor;
  final Alignment washiAlignment;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    final shape = ContinuousRectangleBorder(
      borderRadius: BorderRadius.circular(radius * 1.45),
      side: BorderSide(color: borderColor ?? k.borderSubtle, width: 1.1),
    );

    final inner = Material(
      color: Colors.transparent,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: onTap != null
          ? InkWell(
              onTap: onTap,
              customBorder: shape,
              child: Padding(padding: padding, child: child),
            )
          : Padding(padding: padding, child: child),
    );

    final card = Container(
      decoration: ShapeDecoration(
        color: backgroundColor ?? k.surfaceRaised,
        shape: shape,
        shadows: elevated ? k.elevationCard : k.elevationSoft,
      ),
      child: inner,
    );

    if (washiColor == null) return card;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        card,
        Positioned(
          top: -7,
          right: washiAlignment == Alignment.topRight ? 26 : null,
          left: washiAlignment == Alignment.topLeft ? 26 : null,
          child: WashiTapeStrip(
            color: washiColor,
            width: 68,
            height: 17,
            angle: washiAlignment == Alignment.topRight ? 0.08 : -0.08,
          ),
        ),
      ],
    );
  }
}
