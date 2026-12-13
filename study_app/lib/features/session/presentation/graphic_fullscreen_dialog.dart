import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/kandly_theme.dart';
import '../../../core/widgets/kandly_glass_bar.dart';

Future<void> showGraphicFullscreenDialog({
  required BuildContext context,
  required Widget graphicWidget,
  String? caption,
  String? engineLabel,
}) {
  final k = context.kandly;
  return showDialog<void>(
    context: context,
    builder: (ctx) => Dialog(
      backgroundColor: k.surfaceRaised,
      insetPadding: const EdgeInsets.all(20),
      shape: ContinuousRectangleBorder(
        borderRadius: BorderRadius.circular(32),
        side: BorderSide(color: k.borderSubtle),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          KandlyGlassBar(
            topBorder: false,
            bottomBorder: true,
            padding: const EdgeInsets.fromLTRB(20, 12, 12, 12),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    caption ?? 'Diagrama',
                    style: Theme.of(ctx).textTheme.titleLarge,
                  ),
                ),
                IconButton(
                  tooltip: 'Cerrar vista ampliada',
                  constraints: const BoxConstraints(
                    minWidth: 44,
                    minHeight: 44,
                  ),
                  icon: const Icon(CupertinoIcons.xmark, size: 18),
                  onPressed: () => Navigator.of(ctx).pop(),
                ),
              ],
            ),
          ),
          Expanded(
            child: InteractiveViewer(
              minScale: 0.6,
              maxScale: 6.0,
              boundaryMargin: const EdgeInsets.all(40),
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: graphicWidget,
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
