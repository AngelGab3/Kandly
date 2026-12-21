import 'package:flutter/material.dart';

import '../theme/kandly_theme.dart';

class KandlySectionHeader extends StatelessWidget {
  const KandlySectionHeader({
    super.key,
    required this.title,
    this.actionLabel,
    this.onAction,
    this.dotColor,
  });

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Color? dotColor;

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
      child: Row(
        children: [
          if (dotColor != null) ...[
            Container(
              width: 9,
              height: 9,
              decoration: BoxDecoration(
                color: dotColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: Text(
              title,
              style: textTheme.titleMedium?.copyWith(
                color: k.inkPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          if (actionLabel != null && onAction != null)
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(
                minimumSize: const Size(44, 36),
                padding: const EdgeInsets.symmetric(horizontal: 10),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                actionLabel!,
                style: textTheme.labelMedium?.copyWith(
                  color: k.accentInk,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Soft rounded grouped container with warm shadow and delicate hairline dividers.
class KandlyGroupedList extends StatelessWidget {
  const KandlyGroupedList({
    super.key,
    required this.children,
    this.dividerIndent = 20,
    this.radius = 24,
  });

  final List<Widget> children;
  final double dividerIndent;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    final shape = ContinuousRectangleBorder(
      borderRadius: BorderRadius.circular(radius * 1.45),
      side: BorderSide(color: k.borderSubtle, width: 1.1),
    );

    final items = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      items.add(children[i]);
      if (i < children.length - 1) {
        items.add(
          Divider(
            height: 1,
            thickness: 1,
            indent: dividerIndent,
            endIndent: 12,
            color: k.borderSubtle,
          ),
        );
      }
    }

    return Container(
      decoration: ShapeDecoration(
        color: k.surfaceRaised,
        shape: shape,
        shadows: k.elevationSoft,
      ),
      child: Material(
        color: Colors.transparent,
        shape: shape,
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: items,
        ),
      ),
    );
  }
}

class KandlyGroupedRow extends StatelessWidget {
  const KandlyGroupedRow({
    super.key,
    required this.leading,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.padding = const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
  });

  final Widget? leading;
  final Widget title;
  final Widget? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final content = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 54),
      child: Padding(
        padding: padding,
        child: Row(
          children: [
            if (leading != null) ...[
              leading!,
              const SizedBox(width: 14),
            ],
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  title,
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    subtitle!,
                  ],
                ],
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: 12),
              trailing!,
            ],
          ],
        ),
      ),
    );

    if (onTap == null) return content;
    return InkWell(onTap: onTap, child: content);
  }
}
