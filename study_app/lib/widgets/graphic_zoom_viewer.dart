import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../services/backend_service.dart';
import '../theme/editorial_theme.dart';

class GraphicZoomViewer extends StatefulWidget {
  const GraphicZoomViewer({
    super.key,
    required this.backend,
    required this.graphicUrl,
    this.engineLabel,
    this.caption,
    this.maxHeight = 270,
  });

  final StudyBackend backend;
  final String graphicUrl;
  final String? engineLabel;
  final String? caption;
  final double maxHeight;

  @override
  State<GraphicZoomViewer> createState() => _GraphicZoomViewerState();
}

class _GraphicZoomViewerState extends State<GraphicZoomViewer> {
  late Future<Uint8List?> _futureBytes;

  @override
  void initState() {
    super.initState();
    _futureBytes = widget.backend.fetchGraphicBytes(widget.graphicUrl);
  }

  @override
  void didUpdateWidget(covariant GraphicZoomViewer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.graphicUrl != widget.graphicUrl) {
      _futureBytes = widget.backend.fetchGraphicBytes(widget.graphicUrl);
    }
  }

  void _openFullscreen(BuildContext context, Uint8List bytes) {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: EditorialColors.creamBg,
        insetPadding: const EdgeInsets.all(20),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 8, 6),
              child: Row(
                children: [
                  Text(
                    widget.caption ?? 'Diagrama editorial',
                    style: const TextStyle(
                      fontFamily: 'Georgia',
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  ),
                  const Spacer(),
                  if (widget.engineLabel != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: EditorialColors.orangeBg,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        widget.engineLabel!.toUpperCase(),
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: EditorialColors.orangeAcc,
                        ),
                      ),
                    ),
                  IconButton(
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
                    child: Image.memory(bytes, fit: BoxFit.contain),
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
    return FutureBuilder<Uint8List?>(
      future: _futureBytes,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Container(
            height: 140,
            decoration: BoxDecoration(
              color: EditorialColors.creamBg,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: EditorialColors.orangeAcc.withValues(alpha: 0.28),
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
              color: EditorialColors.creamBg,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: EditorialColors.grayMuted.withValues(alpha: 0.3),
              ),
            ),
            child: const Row(
              children: [
                Icon(Icons.image_not_supported_outlined,
                    size: 18, color: EditorialColors.grayMuted),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Gráfico disponible cuando haya conexión con el servidor.',
                    style: TextStyle(
                      fontSize: 13,
                      color: EditorialColors.grayMuted,
                    ),
                  ),
                ),
              ],
            ),
          );
        }

        return Container(
          decoration: BoxDecoration(
            color: EditorialColors.creamBg,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: EditorialColors.orangeAcc.withValues(alpha: 0.35),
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
                      Text(
                        widget.caption!,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: EditorialColors.navyAcc,
                        ),
                      ),
                    const Spacer(),
                    if (widget.engineLabel != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: EditorialColors.orangeBg,
                          borderRadius: BorderRadius.circular(5),
                        ),
                        child: Text(
                          widget.engineLabel!.toUpperCase(),
                          style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: EditorialColors.orangeAcc,
                          ),
                        ),
                      ),
                    const SizedBox(width: 4),
                    IconButton(
                      tooltip: 'Ampliar gráfico',
                      visualDensity: VisualDensity.compact,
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
                    bottom: Radius.circular(9),
                  ),
                  child: InteractiveViewer(
                    minScale: 0.8,
                    maxScale: 5.0,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(10, 2, 10, 10),
                      child: Image.memory(bytes, fit: BoxFit.contain),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
