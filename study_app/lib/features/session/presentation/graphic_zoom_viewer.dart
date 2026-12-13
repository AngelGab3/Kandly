import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/di/providers.dart';

bool isSvgPayload(Uint8List bytes) {
  final limit = bytes.length < 512 ? bytes.length : 512;
  final head = utf8.decode(bytes.sublist(0, limit), allowMalformed: true).trimLeft();
  return head.startsWith('<svg') ||
      (head.startsWith('<?xml') && head.contains('<svg'));
}

class GraphicZoomViewer extends ConsumerStatefulWidget {
  const GraphicZoomViewer({
    super.key,
    required this.graphicUrl,
    this.engineLabel,
    this.caption,
    this.maxHeight = 270,
  });

  final String graphicUrl;
  final String? engineLabel;
  final String? caption;
  final double maxHeight;

  @override
  ConsumerState<GraphicZoomViewer> createState() => _GraphicZoomViewerState();
}

class _GraphicZoomViewerState extends ConsumerState<GraphicZoomViewer> {
  late Future<Uint8List?> _futureBytes;

  @override
  void initState() {
    super.initState();
    _futureBytes = _load();
  }

  @override
  void didUpdateWidget(covariant GraphicZoomViewer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.graphicUrl != widget.graphicUrl) {
      _futureBytes = _load();
    }
  }

  Future<Uint8List?> _load() {
    return ref.read(backendRepositoryProvider).fetchGraphicBytes(widget.graphicUrl);
  }

  Widget _buildGraphicImage(Uint8List bytes) {
    if (isSvgPayload(bytes)) {
      return SvgPicture.memory(bytes, fit: BoxFit.contain);
    }
    return Image.memory(bytes, fit: BoxFit.contain);
  }

  void _openFullscreen(BuildContext context, Uint8List bytes) {
    final theme = Theme.of(context);
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: theme.colorScheme.surface,
        insetPadding: const EdgeInsets.all(20),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 12, 8, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.caption ?? 'Diagrama editorial',
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                  if (widget.engineLabel != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        widget.engineLabel!.toUpperCase(),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  IconButton(
                    tooltip: 'Cerrar vista ampliada',
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(ctx).pop(),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: InteractiveViewer(
                minScale: 0.6,
                maxScale: 6.0,
                boundaryMargin: const EdgeInsets.all(40),
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: _buildGraphicImage(bytes),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return FutureBuilder<Uint8List?>(
      future: _futureBytes,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Container(
            height: 140,
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: theme.colorScheme.primary.withValues(alpha: 0.25),
              ),
            ),
            child: const Center(
              child: SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2.2),
              ),
            ),
          );
        }

        final bytes = snapshot.data;
        if (bytes == null || bytes.isEmpty) {
          return Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: theme.dividerColor),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.image_not_supported_outlined,
                  size: 18,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Gráfico disponible cuando haya conexión o caché previo.',
                    style: theme.textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          );
        }

        return Semantics(
          label: widget.caption ?? 'Diagrama científico interactivo',
          child: Container(
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: theme.colorScheme.primary.withValues(alpha: 0.3),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 8, 4),
                  child: Row(
                    children: [
                      if (widget.caption != null)
                        Expanded(
                          child: Text(
                            widget.caption!,
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: theme.colorScheme.secondary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        )
                      else
                        const Spacer(),
                      if (widget.engineLabel != null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(5),
                          ),
                          child: Text(
                            widget.engineLabel!.toUpperCase(),
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: theme.colorScheme.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      const SizedBox(width: 4),
                      IconButton(
                        tooltip: 'Ampliar gráfico',
                        constraints: const BoxConstraints(
                          minWidth: 44,
                          minHeight: 44,
                        ),
                        icon: const Icon(Icons.zoom_out_map, size: 18),
                        onPressed: () => _openFullscreen(context, bytes),
                      ),
                    ],
                  ),
                ),
                ConstrainedBox(
                  constraints: BoxConstraints(maxHeight: widget.maxHeight),
                  child: ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      bottom: Radius.circular(13),
                    ),
                    child: InteractiveViewer(
                      minScale: 0.8,
                      maxScale: 5.0,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(10, 2, 10, 10),
                        child: _buildGraphicImage(bytes),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
