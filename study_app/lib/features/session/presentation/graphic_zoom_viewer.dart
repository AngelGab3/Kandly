import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/di/providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/kandly_theme.dart';
import 'graphic_fullscreen_dialog.dart';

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
    if (oldWidget.graphicUrl != widget.graphicUrl) _futureBytes = _load();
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

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    return FutureBuilder<Uint8List?>(
      future: _futureBytes,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Container(
            height: 140,
            decoration: BoxDecoration(
              color: k.surfaceSunken,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: k.borderSubtle),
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
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: k.surfaceSunken,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: k.borderSubtle),
            ),
            child: Row(
              children: [
                Icon(Icons.image_not_supported_outlined, size: 18, color: k.inkMuted),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Gráfico disponible cuando haya conexión o caché previo.',
                    style: Theme.of(context).textTheme.bodySmall,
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
              color: k.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: k.borderSubtle),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 8, 8, 4),
                  child: Row(
                    children: [
                      if (widget.caption != null)
                        Expanded(
                          child: Text(
                            widget.caption!.toUpperCase(),
                            style: AppTheme.microMeta(context, color: k.secondary),
                          ),
                        )
                      else
                        const Spacer(),
                      if (widget.engineLabel != null)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: k.surfaceSunken,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            widget.engineLabel!.toUpperCase(),
                            style: AppTheme.microMeta(context, color: k.accentInk),
                          ),
                        ),
                      const SizedBox(width: 4),
                      IconButton(
                        tooltip: 'Ampliar gráfico',
                        constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                        icon: Icon(Icons.zoom_out_map_rounded, size: 18, color: k.inkSecondary),
                        onPressed: () => showGraphicFullscreenDialog(
                          context: context,
                          graphicWidget: _buildGraphicImage(bytes),
                          caption: widget.caption,
                          engineLabel: widget.engineLabel,
                        ),
                      ),
                    ],
                  ),
                ),
                ConstrainedBox(
                  constraints: BoxConstraints(maxHeight: widget.maxHeight),
                  child: ClipRRect(
                    borderRadius: const BorderRadius.vertical(bottom: Radius.circular(19)),
                    child: InteractiveViewer(
                      minScale: 0.8,
                      maxScale: 5.0,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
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
