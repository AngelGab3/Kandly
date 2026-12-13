import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/kandly_theme.dart';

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
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: k.borderSubtle),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 10, 10),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    caption ?? 'Diagrama editorial',
                    style: Theme.of(ctx).textTheme.titleLarge,
                  ),
                ),
                if (engineLabel != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: k.surfaceSunken,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      engineLabel.toUpperCase(),
                      style: AppTheme.microMeta(ctx, color: k.accentInk),
                    ),
                  ),
                const SizedBox(width: 6),
                IconButton(
                  tooltip: 'Cerrar vista ampliada',
                  constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.of(ctx).pop(),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: k.borderSubtle),
          Expanded(
            child: InteractiveViewer(
              minScale: 0.6,
              maxScale: 6.0,
              boundaryMargin: const EdgeInsets.all(40),
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(20),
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
