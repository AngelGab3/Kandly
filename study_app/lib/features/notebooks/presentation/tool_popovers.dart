import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/appearance_prefs.dart';
import '../../../core/theme/kandly_theme.dart';
import '../../../core/widgets/kandly_anchored_popover.dart';
import '../../../core/widgets/kandly_icons.dart';
import '../domain/notebook_models.dart';

const List<Color> kPenPopoverPalette = <Color>[
  Color(0xFF1A1816),
  Color(0xFF1B365D),
  Color(0xFFE65C00),
  Color(0xFF1F6B48),
  Color(0xFF5E4FA2),
  Color(0xFF8C3B24),
  Color(0xFF0F766E),
  Color(0xFF2563EB),
  Color(0xFFBE123C),
  Color(0xFF334155),
  Color(0xFF4F46E5),
  Color(0xFF0284C7),
  Color(0xFF15803D),
  Color(0xFFB45309),
  Color(0xFFD97706),
  Color(0xFFDC2626),
  Color(0xFF9333EA),
  Color(0xFFDB2777),
  Color(0xFF0891B2),
  Color(0xFF6D665E),
  Color(0xFF9CA3AF),
  Color(0xFF60A5FA),
  Color(0xFF34D399),
  Color(0xFFFBBF24),
];

const List<Color> kHighlighterPopoverPalette = <Color>[
  Color(0xFFF2C94C),
  Color(0xFFFBBF24),
  Color(0xFFFB923C),
  Color(0xFFF472B6),
  Color(0xFFA78BFA),
  Color(0xFF60A5FA),
  Color(0xFF34D399),
  Color(0xFFA3E635),
];

/// 1. CollaNote-inspired Pen popover anchored BELOW the Pen icon.
/// Features 2 tabs: "Básicos" (brush styles, colors, width, opacity, favorites)
/// and "Configuración Avanzada" (Hold-to-Snap delay, Stabilizer, shared tools, writing sound).
Future<void> showPenToolPopover({
  required BuildContext context,
  required GlobalKey anchorKey,
  required CanvasToolMode currentPenTool,
  required Color currentColor,
  required double currentWidth,
  required double currentOpacity,
  required ValueChanged<CanvasToolMode> onSelectPenTool,
  required ValueChanged<Color> onSelectColor,
  required ValueChanged<double> onSelectWidth,
  required ValueChanged<double> onSelectOpacity,
  required VoidCallback onPickEyedropper,
  required VoidCallback onAddToFavorites,
}) {
  return showKandlyAnchoredPopover<void>(
    context: context,
    anchorKey: anchorKey,
    direction: PopoverDirection.below,
    maxWidth: 356,
    maxHeight: 500,
    arrowColor: currentColor,
    builder: (ctx) => _PenPopoverBody(
      initialPenTool: currentPenTool,
      initialColor: currentColor,
      initialWidth: currentWidth,
      initialOpacity: currentOpacity,
      onSelectPenTool: onSelectPenTool,
      onSelectColor: onSelectColor,
      onSelectWidth: onSelectWidth,
      onSelectOpacity: onSelectOpacity,
      onPickEyedropper: () {
        Navigator.of(ctx).pop();
        onPickEyedropper();
      },
      onAddToFavorites: onAddToFavorites,
    ),
  );
}

class _PenPopoverBody extends ConsumerStatefulWidget {
  const _PenPopoverBody({
    required this.initialPenTool,
    required this.initialColor,
    required this.initialWidth,
    required this.initialOpacity,
    required this.onSelectPenTool,
    required this.onSelectColor,
    required this.onSelectWidth,
    required this.onSelectOpacity,
    required this.onPickEyedropper,
    required this.onAddToFavorites,
  });

  final CanvasToolMode initialPenTool;
  final Color initialColor;
  final double initialWidth;
  final double initialOpacity;
  final ValueChanged<CanvasToolMode> onSelectPenTool;
  final ValueChanged<Color> onSelectColor;
  final ValueChanged<double> onSelectWidth;
  final ValueChanged<double> onSelectOpacity;
  final VoidCallback onPickEyedropper;
  final VoidCallback onAddToFavorites;

  @override
  ConsumerState<_PenPopoverBody> createState() => _PenPopoverBodyState();
}

class _PenPopoverBodyState extends ConsumerState<_PenPopoverBody> {
  int _tabIndex = 0; // 0 = Básicos, 1 = Configuración Avanzada
  late CanvasToolMode _penTool;
  late Color _color;
  late double _width;
  late double _opacity;

  @override
  void initState() {
    super.initState();
    _penTool = widget.initialPenTool;
    _color = widget.initialColor;
    _width = widget.initialWidth;
    _opacity = widget.initialOpacity;
  }

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    final textTheme = Theme.of(context).textTheme;
    final headerFg =
        _color.computeLuminance() > 0.55 ? const Color(0xFF1A1816) : Colors.white;

    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Colored CollaNote-style top strip with live stroke preview & "Hecho"
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            color: _color,
            child: Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 22,
                    child: CustomPaint(
                      painter: _MiniWavePreviewPainter(
                        color: headerFg.withValues(alpha: _opacity.clamp(0.25, 1.0)),
                        strokeWidth: _width.clamp(1.2, 8.0),
                        toolMode: _penTool,
                        coreColor: _color,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                GestureDetector(
                  onTap: () => Navigator.of(context).pop(),
                  child: Text(
                    'Hecho',
                    style: textTheme.labelLarge?.copyWith(
                      color: headerFg,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // 2-tab pill bar: Básicos | Configuración Avanzada
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
            child: Row(
              children: [
                Flexible(
                  flex: 2,
                  child: _PopoverTabPill(
                    label: 'Básicos',
                    selected: _tabIndex == 0,
                    onTap: () => setState(() => _tabIndex = 0),
                  ),
                ),
                const SizedBox(width: 6),
                Flexible(
                  flex: 3,
                  child: _PopoverTabPill(
                    label: 'Configuración Avanzada',
                    selected: _tabIndex == 1,
                    onTap: () => setState(() => _tabIndex = 1),
                  ),
                ),
              ],
            ),
          ),

          if (_tabIndex == 0)
            _buildBasicsTab(k, textTheme)
          else
            _buildAdvancedTab(k, textTheme),
        ],
      ),
    );
  }

  Widget _buildBasicsTab(KandlyTheme k, TextTheme textTheme) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 2, 12, 14),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Brush style selector cards (7 styles with live wave previews)
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final (mode, title) in const [
                (CanvasToolMode.fountainPen, 'Estilográfica'),
                (CanvasToolMode.technicalPen, 'Bolígrafo'),
                (CanvasToolMode.brush, 'Pincel'),
                (CanvasToolMode.pencil, 'Lápiz'),
                (CanvasToolMode.dottedPen, 'Punteado'),
                (CanvasToolMode.dashedPen, 'Guionado'),
                (CanvasToolMode.outlinePen, 'Contorno'),
              ])
                SizedBox(
                  width: 78,
                  child: GestureDetector(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _penTool = mode);
                      widget.onSelectPenTool(mode);
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 130),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: _penTool == mode
                            ? k.accentSoft
                            : k.surfaceSecondary,
                        borderRadius: BorderRadius.circular(11),
                        border: Border.all(
                          color: _penTool == mode ? k.accent : k.borderSubtle,
                          width: _penTool == mode ? 1.6 : 1.0,
                        ),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              if (mode == CanvasToolMode.fountainPen ||
                                  mode == CanvasToolMode.technicalPen ||
                                  mode == CanvasToolMode.brush ||
                                  mode == CanvasToolMode.pencil) ...[
                                KandlyGlyphIcon(
                                  glyph: switch (mode) {
                                    CanvasToolMode.technicalPen =>
                                      KandlyGlyph.technicalPen,
                                    CanvasToolMode.brush =>
                                      KandlyGlyph.brushPen,
                                    CanvasToolMode.pencil =>
                                      KandlyGlyph.graphitePencil,
                                    _ => KandlyGlyph.fountainPen,
                                  },
                                  size: 14,
                                  color: _penTool == mode
                                      ? k.accentInk
                                      : k.inkSecondary,
                                  accentColor: k.accent,
                                ),
                                const SizedBox(width: 3),
                              ],
                              Flexible(
                                child: SizedBox(
                                  height: 18,
                                  child: CustomPaint(
                                    size: const Size(42, 18),
                                    painter: _MiniWavePreviewPainter(
                                      color: _penTool == mode
                                          ? k.accentInk
                                          : k.inkPrimary,
                                      strokeWidth: mode == CanvasToolMode.brush
                                          ? 3.8
                                          : 2.2,
                                      toolMode: mode,
                                      coreColor: _penTool == mode
                                          ? k.accentSoft
                                          : k.surfaceSecondary,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.labelSmall?.copyWith(
                              fontSize: 10.5,
                              color: _penTool == mode
                                  ? k.accentInk
                                  : k.inkPrimary,
                              fontWeight: _penTool == mode
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),

          // Curated color grid + Eyedropper
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: k.surfaceSecondary,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: k.borderSubtle),
            ),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                GestureDetector(
                  onTap: widget.onPickEyedropper,
                  child: Tooltip(
                    message: 'Cuentagotas sobre la hoja',
                    child: Container(
                      width: 26,
                      height: 26,
                      decoration: BoxDecoration(
                        color: k.surfaceRaised,
                        shape: BoxShape.circle,
                        border: Border.all(color: k.borderStrong),
                      ),
                      child: Icon(
                        CupertinoIcons.eyedropper,
                        size: 13,
                        color: k.inkPrimary,
                      ),
                    ),
                  ),
                ),
                for (final c in kPenPopoverPalette)
                  GestureDetector(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _color = c);
                      widget.onSelectColor(c);
                    },
                    child: Container(
                      width: 26,
                      height: 26,
                      decoration: BoxDecoration(
                        color: c,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: _color.toARGB32() == c.toARGB32()
                              ? k.accent
                              : k.surfaceRaised,
                          width: _color.toARGB32() == c.toARGB32() ? 2.6 : 1.0,
                        ),
                      ),
                      child: _color.toARGB32() == c.toARGB32()
                          ? Icon(
                              CupertinoIcons.checkmark,
                              size: 12,
                              color: c.computeLuminance() > 0.55
                                  ? const Color(0xFF1A1816)
                                  : Colors.white,
                            )
                          : null,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // Width & Opacity sliders
          _LabeledSliderRow(
            label: 'Ancho',
            valueText: '${_width.toStringAsFixed(1)} pt',
            value: _width.clamp(0.8, 16.0),
            min: 0.8,
            max: 16.0,
            onChanged: (v) {
              setState(() => _width = v);
              widget.onSelectWidth(v);
            },
          ),
          _LabeledSliderRow(
            label: 'Opacidad',
            valueText: '${(_opacity * 100).round()}%',
            value: _opacity.clamp(0.2, 1.0),
            min: 0.2,
            max: 1.0,
            onChanged: (v) {
              setState(() => _opacity = v);
              widget.onSelectOpacity(v);
            },
          ),
          const SizedBox(height: 6),

          // Add to favorites pill button
          Center(
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 34),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              ),
              onPressed: () {
                HapticFeedback.selectionClick();
                widget.onAddToFavorites();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Color añadido a favoritos.')),
                );
              },
              icon: Icon(CupertinoIcons.star_fill, size: 14, color: k.accent),
              label: const Text('Añadir a favoritos', style: TextStyle(fontSize: 12.5)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAdvancedTab(KandlyTheme k, TextTheme textTheme) {
    final holdDuration = ref.watch(holdToSnapDurationProvider);
    final stabilizer = ref.watch(strokeStabilizerProvider);
    final sharedFavs = ref.watch(sharedFavoriteToolsProvider);
    final writingSound = ref.watch(writingSoundEnabledProvider);

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 4, 14, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Hold-to-Snap duration
          Row(
            children: [
              Icon(CupertinoIcons.skew, size: 17, color: k.accentInk),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Mantener para dibujar una forma',
                      style: textTheme.labelLarge?.copyWith(fontSize: 13),
                    ),
                    Text(
                      'Tiempo para mantener:',
                      style: textTheme.labelSmall?.copyWith(color: k.inkMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _SegmentedPillRow<HoldToSnapDuration>(
            selected: holdDuration,
            items: const [
              (HoldToSnapDuration.disabled, 'Desactivar'),
              (HoldToSnapDuration.short, 'Corto'),
              (HoldToSnapDuration.defaultDuration, 'Predet.'),
              (HoldToSnapDuration.long, 'Largo'),
            ],
            onSelected: (v) =>
                ref.read(holdToSnapDurationProvider.notifier).setDuration(v),
          ),
          const SizedBox(height: 14),

          // Stabilizer level
          Row(
            children: [
              Icon(CupertinoIcons.scribble, size: 17, color: k.accentInk),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Estabilizador',
                      style: textTheme.labelLarge?.copyWith(fontSize: 13),
                    ),
                    Text(
                      'Suaviza los movimientos de tu dedo y Apple Pencil.',
                      style: textTheme.labelSmall?.copyWith(color: k.inkMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _SegmentedPillRow<StrokeStabilizerLevel>(
            selected: stabilizer,
            items: const [
              (StrokeStabilizerLevel.basic, 'Básico'),
              (StrokeStabilizerLevel.smooth, 'Suave'),
              (StrokeStabilizerLevel.silky, 'Sedoso'),
              (StrokeStabilizerLevel.high, 'Alto'),
            ],
            onSelected: (v) =>
                ref.read(strokeStabilizerProvider.notifier).setLevel(v),
          ),
          const SizedBox(height: 14),
          Divider(height: 1, color: k.borderSubtle),
          const SizedBox(height: 8),

          // Shared favorite tools across all notes
          _ToggleRow(
            icon: CupertinoIcons.star_circle,
            title: 'Mejores herramientas para todas las Notas',
            subtitle: 'Usar las mismas herramientas favoritas en cada cuaderno',
            value: sharedFavs,
            onChanged: (v) =>
                ref.read(sharedFavoriteToolsProvider.notifier).setEnabled(v),
          ),
          const SizedBox(height: 8),

          // Writing sound simulation
          _ToggleRow(
            icon: CupertinoIcons.volume_up,
            title: 'Reproducir sonido de escritura',
            subtitle: 'Sonido táctil distinto por herramienta sobre papel',
            value: writingSound,
            onChanged: (v) =>
                ref.read(writingSoundEnabledProvider.notifier).setEnabled(v),
          ),
          if (writingSound) ...[
            const SizedBox(height: 8),
            const WritingSoundControls(compact: true),
          ],
        ],
      ),
    );
  }
}

/// 2. Independent Highlighter popover anchored BELOW the Highlighter icon.
Future<void> showHighlighterToolPopover({
  required BuildContext context,
  required GlobalKey anchorKey,
  required Color currentColor,
  required double currentWidth,
  required double currentOpacity,
  required bool straightLine,
  required ValueChanged<Color> onSelectColor,
  required ValueChanged<double> onSelectWidth,
  required ValueChanged<double> onSelectOpacity,
  required ValueChanged<bool> onToggleStraightLine,
}) {
  return showKandlyAnchoredPopover<void>(
    context: context,
    anchorKey: anchorKey,
    direction: PopoverDirection.below,
    maxWidth: 310,
    maxHeight: 360,
    builder: (ctx) {
      var col = currentColor;
      var w = currentWidth;
      var op = currentOpacity;
      var straight = straightLine;
      return StatefulBuilder(
        builder: (ctx, setPop) {
          final k = ctx.kandly;
          final textTheme = Theme.of(ctx).textTheme;
          return Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(CupertinoIcons.scribble, size: 16, color: k.accentInk),
                    const SizedBox(width: 6),
                    Text('Resaltador', style: textTheme.titleSmall),
                    const Spacer(),
                    GestureDetector(
                      onTap: () => Navigator.of(ctx).pop(),
                      child: Text(
                        'Hecho',
                        style: textTheme.labelMedium?.copyWith(
                          color: k.accentInk,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final c in kHighlighterPopoverPalette)
                      GestureDetector(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setPop(() => col = c);
                          onSelectColor(c);
                        },
                        child: Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: c.withValues(alpha: 0.78),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: col.toARGB32() == c.toARGB32()
                                  ? k.inkPrimary
                                  : k.borderSubtle,
                              width: col.toARGB32() == c.toARGB32() ? 2.4 : 1.0,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                _LabeledSliderRow(
                  label: 'Ancho',
                  valueText: '${w.toStringAsFixed(1)} pt',
                  value: w.clamp(2.0, 14.0),
                  min: 2.0,
                  max: 14.0,
                  onChanged: (v) {
                    setPop(() => w = v);
                    onSelectWidth(v);
                  },
                ),
                _LabeledSliderRow(
                  label: 'Opacidad',
                  valueText: '${(op * 100).round()}%',
                  value: op.clamp(0.25, 1.0),
                  min: 0.25,
                  max: 1.0,
                  onChanged: (v) {
                    setPop(() => op = v);
                    onSelectOpacity(v);
                  },
                ),
                const SizedBox(height: 4),
                _ToggleRow(
                  icon: CupertinoIcons.minus,
                  title: 'Trazo recto automático',
                  subtitle: 'Subraya fórmulas y renglones perfectamente rectos',
                  value: straight,
                  onChanged: (v) {
                    setPop(() => straight = v);
                    onToggleStraightLine(v);
                  },
                ),
              ],
            ),
          );
        },
      );
    },
  );
}

/// 3. Completely Independent Eraser popover anchored BELOW the Eraser icon.
Future<void> showEraserToolPopover({
  required BuildContext context,
  required GlobalKey anchorKey,
  required CanvasToolMode currentEraserMode,
  required bool highlighterOnly,
  required double eraserRadius,
  required ValueChanged<CanvasToolMode> onSelectEraserMode,
  required ValueChanged<bool> onToggleHighlighterOnly,
  required ValueChanged<double> onChangeRadius,
  required VoidCallback onClearPage,
}) {
  return showKandlyAnchoredPopover<void>(
    context: context,
    anchorKey: anchorKey,
    direction: PopoverDirection.below,
    maxWidth: 300,
    maxHeight: 340,
    builder: (ctx) {
      var mode = currentEraserMode == CanvasToolMode.eraserPartial
          ? CanvasToolMode.eraserPartial
          : CanvasToolMode.eraserVector;
      var hlOnly = highlighterOnly;
      var rad = eraserRadius;
      return StatefulBuilder(
        builder: (ctx, setPop) {
          final k = ctx.kandly;
          final textTheme = Theme.of(ctx).textTheme;
          return Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(CupertinoIcons.clear, size: 16, color: k.accentInk),
                    const SizedBox(width: 6),
                    Text('Borrador', style: textTheme.titleSmall),
                    const Spacer(),
                    GestureDetector(
                      onTap: () => Navigator.of(ctx).pop(),
                      child: Text(
                        'Hecho',
                        style: textTheme.labelMedium?.copyWith(
                          color: k.accentInk,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _SegmentedPillRow<CanvasToolMode>(
                  selected: mode,
                  items: const [
                    (CanvasToolMode.eraserVector, 'Por trazo'),
                    (CanvasToolMode.eraserPartial, 'Precisión parcial'),
                  ],
                  onSelected: (v) {
                    setPop(() => mode = v);
                    onSelectEraserMode(v);
                  },
                ),
                const SizedBox(height: 10),
                _LabeledSliderRow(
                  label: 'Tamaño',
                  valueText: '${rad.round()} pt',
                  value: rad.clamp(8.0, 42.0),
                  min: 8.0,
                  max: 42.0,
                  onChanged: (v) {
                    setPop(() => rad = v);
                    onChangeRadius(v);
                  },
                ),
                const SizedBox(height: 4),
                _ToggleRow(
                  icon: CupertinoIcons.scribble,
                  title: 'Borrar solo resaltador',
                  subtitle: 'Conserva la tinta intacta al limpiar subrayados',
                  value: hlOnly,
                  onChanged: (v) {
                    setPop(() => hlOnly = v);
                    onToggleHighlighterOnly(v);
                  },
                ),
                const SizedBox(height: 10),
                Divider(height: 1, color: k.borderSubtle),
                const SizedBox(height: 8),
                TextButton.icon(
                  style: TextButton.styleFrom(
                    foregroundColor: k.danger,
                    minimumSize: const Size(0, 36),
                  ),
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    onClearPage();
                  },
                  icon: const Icon(CupertinoIcons.trash, size: 15),
                  label: const Text('Limpiar trazos de esta página'),
                ),
              ],
            ),
          );
        },
      );
    },
  );
}

/// 4. Independent Lasso ("Lazo") popover anchored BELOW the Lasso icon.
Future<void> showLassoToolPopover({
  required BuildContext context,
  required GlobalKey anchorKey,
  required CanvasToolMode currentLassoMode,
  required bool hasClipboard,
  required ValueChanged<CanvasToolMode> onSelectLassoMode,
  required VoidCallback onPasteClipboard,
}) {
  return showKandlyAnchoredPopover<void>(
    context: context,
    anchorKey: anchorKey,
    direction: PopoverDirection.below,
    maxWidth: 276,
    maxHeight: 240,
    builder: (ctx) {
      var mode = currentLassoMode == CanvasToolMode.lassoRect
          ? CanvasToolMode.lassoRect
          : CanvasToolMode.lassoFreehand;
      return StatefulBuilder(
        builder: (ctx, setPop) {
          final k = ctx.kandly;
          final textTheme = Theme.of(ctx).textTheme;
          return Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(CupertinoIcons.lasso, size: 16, color: k.accentInk),
                    const SizedBox(width: 6),
                    Text('Lazo', style: textTheme.titleSmall),
                    const Spacer(),
                    GestureDetector(
                      onTap: () => Navigator.of(ctx).pop(),
                      child: Text(
                        'Hecho',
                        style: textTheme.labelMedium?.copyWith(
                          color: k.accentInk,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _SegmentedPillRow<CanvasToolMode>(
                  selected: mode,
                  items: const [
                    (CanvasToolMode.lassoFreehand, 'Mano alzada'),
                    (CanvasToolMode.lassoRect, 'Rectangular'),
                  ],
                  onSelected: (v) {
                    setPop(() => mode = v);
                    onSelectLassoMode(v);
                  },
                ),
                if (hasClipboard) ...[
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 36),
                    ),
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      onPasteClipboard();
                    },
                    icon: const Icon(CupertinoIcons.doc_on_clipboard, size: 15),
                    label: const Text('Pegar selección aquí'),
                  ),
                ],
              ],
            ),
          );
        },
      );
    },
  );
}

/// 5. Editorial Document conversion popover anchored to the RIGHT of the left rail.
/// Never auto-triggers conversion on tap — lets user pick mode & scope first!
Future<void> showDocumentConvertPopover({
  required BuildContext context,
  required GlobalKey anchorKey,
  required EditorialDocumentMode initialMode,
  required int pageCount,
  required bool hasExistingDoc,
  required ValueChanged<EditorialDocumentMode> onModeChanged,
  required void Function(EditorialDocumentMode mode) onConvertActivePage,
  required void Function(EditorialDocumentMode mode) onConvertFullNotebook,
  required VoidCallback onViewDocumentOnly,
}) {
  return showKandlyAnchoredPopover<void>(
    context: context,
    anchorKey: anchorKey,
    direction: PopoverDirection.right,
    maxWidth: 324,
    maxHeight: 520,
    builder: (ctx) {
      var mode = initialMode;
      return StatefulBuilder(
        builder: (ctx, setPop) {
          final k = ctx.kandly;
          final textTheme = Theme.of(ctx).textTheme;
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(CupertinoIcons.doc_richtext, size: 17, color: k.accentInk),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        'Documento Editorial',
                        style: textTheme.titleSmall?.copyWith(color: k.inkPrimary),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                for (final m in EditorialDocumentMode.values)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 7),
                    child: GestureDetector(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setPop(() => mode = m);
                        onModeChanged(m);
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 130),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: mode == m ? k.accentSoft : k.surfaceSecondary,
                          borderRadius: BorderRadius.circular(11),
                          border: Border.all(
                            color: mode == m ? k.accent : k.borderSubtle,
                            width: mode == m ? 1.5 : 1.0,
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              mode == m
                                  ? CupertinoIcons.checkmark_circle_fill
                                  : CupertinoIcons.circle,
                              size: 16,
                              color: mode == m ? k.accentInk : k.inkMuted,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    m.label,
                                    style: textTheme.labelLarge?.copyWith(
                                      fontSize: 13,
                                      color: mode == m
                                          ? k.accentInk
                                          : k.inkPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    m.description,
                                    style: textTheme.labelSmall?.copyWith(
                                      color: k.inkSecondary,
                                      height: 1.3,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                const SizedBox(height: 6),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 38),
                  ),
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    onConvertActivePage(mode);
                  },
                  icon: const Icon(CupertinoIcons.sparkles, size: 15),
                  label: const Text('Convertir esta página'),
                ),
                const SizedBox(height: 6),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 36),
                  ),
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    onConvertFullNotebook(mode);
                  },
                  icon: const Icon(CupertinoIcons.doc_on_doc, size: 15),
                  label: Text('Todo el cuaderno ($pageCount pág.)'),
                ),
                const SizedBox(height: 4),
                TextButton(
                  style: TextButton.styleFrom(minimumSize: const Size(0, 34)),
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    onViewDocumentOnly();
                  },
                  child: Text(
                    hasExistingDoc
                        ? 'Solo ver documento actual'
                        : 'Abrir vista Documento sin convertir',
                    style: const TextStyle(fontSize: 13),
                  ),
                ),
              ],
            ),
          );
        },
      );
    },
  );
}

/// 6. Flashcards popover anchored to the RIGHT of the left rail inside the Notebook Editor.
/// Never auto-generates on tap — lets user choose scope & count first!
Future<void> showFlashcardsEditorPopover({
  required BuildContext context,
  required GlobalKey anchorKey,
  required int activePageNumber,
  required int totalPages,
  required void Function({required bool currentPageOnly, required int maxCards})
      onGenerate,
}) {
  return showKandlyAnchoredPopover<void>(
    context: context,
    anchorKey: anchorKey,
    direction: PopoverDirection.right,
    maxWidth: 308,
    maxHeight: 380,
    builder: (ctx) {
      var currentPageOnly = true;
      var maxCards = 4;
      return StatefulBuilder(
        builder: (ctx, setPop) {
          final k = ctx.kandly;
          final textTheme = Theme.of(ctx).textTheme;
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(CupertinoIcons.bolt_fill, size: 16, color: k.accentInk),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Generar Flashcards',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleSmall?.copyWith(color: k.inkPrimary),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text('Alcance', style: textTheme.labelSmall),
                const SizedBox(height: 6),
                _SegmentedPillRow<bool>(
                  selected: currentPageOnly,
                  items: [
                    (true, 'Pág. $activePageNumber'),
                    (false, 'Cuaderno ($totalPages)'),
                  ],
                  onSelected: (v) => setPop(() => currentPageOnly = v),
                ),
                const SizedBox(height: 12),
                Text('Cantidad máxima de tarjetas', style: textTheme.labelSmall),
                const SizedBox(height: 6),
                _SegmentedPillRow<int>(
                  selected: maxCards,
                  items: const [
                    (2, '2'),
                    (4, '4'),
                    (6, '6'),
                    (8, '8'),
                  ],
                  onSelected: (v) => setPop(() => maxCards = v),
                ),
                const SizedBox(height: 14),
                FilledButton.icon(
                  style: FilledButton.styleFrom(minimumSize: const Size(0, 38)),
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    onGenerate(
                      currentPageOnly: currentPageOnly,
                      maxCards: maxCards,
                    );
                  },
                  icon: const Icon(CupertinoIcons.bolt_fill, size: 15),
                  label: const Text('Generar tarjetas'),
                ),
              ],
            ),
          );
        },
      );
    },
  );
}

/// 7. Flashcards popover anchored BELOW the Cuadernos header button (replaces auto-triggering pill!).
Future<void> showFlashcardsHomePopover({
  required BuildContext context,
  required GlobalKey anchorKey,
  required String? activeFolderName,
  required void Function({required bool currentFolderOnly, required int maxCards})
      onGenerate,
  required VoidCallback onEnterManualSelect,
}) {
  return showKandlyAnchoredPopover<void>(
    context: context,
    anchorKey: anchorKey,
    direction: PopoverDirection.below,
    maxWidth: 312,
    maxHeight: 350,
    builder: (ctx) {
      var folderOnly = activeFolderName != null;
      var maxCards = 4;
      return StatefulBuilder(
        builder: (ctx, setPop) {
          final k = ctx.kandly;
          final textTheme = Theme.of(ctx).textTheme;
          return Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(CupertinoIcons.bolt_fill, size: 16, color: k.accentInk),
                    const SizedBox(width: 6),
                    Text(
                      'Flashcards FSRS',
                      style: textTheme.titleSmall?.copyWith(color: k.inkPrimary),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Elige de qué cuadernos deseas destilar tarjetas de estudio.',
                  style: textTheme.labelSmall?.copyWith(color: k.inkSecondary),
                ),
                const SizedBox(height: 10),
                if (activeFolderName != null) ...[
                  _SegmentedPillRow<bool>(
                    selected: folderOnly,
                    items: [
                      (true, 'Esta carpeta'),
                      (false, 'Todos incluidos'),
                    ],
                    onSelected: (v) => setPop(() => folderOnly = v),
                  ),
                  const SizedBox(height: 10),
                ],
                Text('Tarjetas por cuaderno', style: textTheme.labelSmall),
                const SizedBox(height: 6),
                _SegmentedPillRow<int>(
                  selected: maxCards,
                  items: const [
                    (2, '2'),
                    (4, '4'),
                    (6, '6'),
                  ],
                  onSelected: (v) => setPop(() => maxCards = v),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  style: FilledButton.styleFrom(minimumSize: const Size(0, 38)),
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    onGenerate(
                      currentFolderOnly: folderOnly,
                      maxCards: maxCards,
                    );
                  },
                  icon: const Icon(CupertinoIcons.bolt_fill, size: 15),
                  label: Text(
                    folderOnly && activeFolderName != null
                        ? 'Generar de "$activeFolderName"'
                        : 'Generar ahora',
                  ),
                ),
                const SizedBox(height: 6),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(minimumSize: const Size(0, 36)),
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    onEnterManualSelect();
                  },
                  icon: const Icon(CupertinoIcons.checkmark_square, size: 15),
                  label: const Text('Elegir cuadernos manualmente'),
                ),
              ],
            ),
          );
        },
      );
    },
  );
}

class _PopoverTabPill extends StatelessWidget {
  const _PopoverTabPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? k.accentSoft : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? k.accent.withValues(alpha: 0.4) : Colors.transparent,
          ),
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
            color: selected ? k.accentInk : k.inkSecondary,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            fontSize: 12.5,
          ),
        ),
      ),
    );
  }
}

class _SegmentedPillRow<T> extends StatelessWidget {
  const _SegmentedPillRow({
    required this.selected,
    required this.items,
    required this.onSelected,
  });

  final T selected;
  final List<(T, String)> items;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: k.surfaceSunken,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: k.borderSubtle),
      ),
      child: Row(
        children: [
          for (final (val, label) in items)
            Expanded(
              child: GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  onSelected(val);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 130),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: selected == val
                        ? k.surfaceRaised
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(8),
                    boxShadow: selected == val
                        ? [
                            BoxShadow(
                              color: k.shadowTint,
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ]
                        : null,
                  ),
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      fontSize: 11.5,
                      color: selected == val ? k.accentInk : k.inkSecondary,
                      fontWeight:
                          selected == val ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _LabeledSliderRow extends StatelessWidget {
  const _LabeledSliderRow({
    required this.label,
    required this.valueText,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final String label;
  final String valueText;
  final double value;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    final textTheme = Theme.of(context).textTheme;
    return Row(
      children: [
        SizedBox(
          width: 66,
          child: Text(
            label,
            style: textTheme.labelMedium?.copyWith(color: k.inkSecondary),
          ),
        ),
        Expanded(
          child: SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 3,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
            ),
            child: Slider(
              value: value.clamp(min, max),
              min: min,
              max: max,
              onChanged: onChanged,
            ),
          ),
        ),
        SizedBox(
          width: 44,
          child: Text(
            valueText,
            textAlign: TextAlign.right,
            style: textTheme.labelSmall?.copyWith(
              color: k.inkPrimary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }
}

/// Shared Volume + Paper Texture selector for tool writing sounds.
class WritingSoundControls extends ConsumerWidget {
  const WritingSoundControls({super.key, this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final k = context.kandly;
    final textTheme = Theme.of(context).textTheme;
    final volume = ref.watch(writingSoundVolumeProvider);
    final texture = ref.watch(writingSoundTextureProvider);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text(
              'Volumen',
              style: textTheme.labelSmall?.copyWith(color: k.inkSecondary),
            ),
            Expanded(
              child: Slider(
                value: volume,
                min: 0.1,
                max: 1.0,
                divisions: 9,
                onChanged: (v) =>
                    ref.read(writingSoundVolumeProvider.notifier).setVolume(v),
              ),
            ),
            SizedBox(
              width: 34,
              child: Text(
                '${(volume * 100).round()}%',
                textAlign: TextAlign.right,
                style: textTheme.labelSmall?.copyWith(color: k.inkMuted),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Textura de papel',
          style: textTheme.labelSmall?.copyWith(color: k.inkSecondary),
        ),
        const SizedBox(height: 6),
        _SegmentedPillRow<PaperSoundTexture>(
          selected: texture,
          items: const [
            (PaperSoundTexture.smooth, 'Liso'),
            (PaperSoundTexture.cotton, 'Algodón'),
            (PaperSoundTexture.notebook, 'Cuaderno'),
          ],
          onSelected: (t) =>
              ref.read(writingSoundTextureProvider.notifier).setTexture(t),
        ),
      ],
    );
  }
}

class _ToggleRow extends StatelessWidget {
  const _ToggleRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    final textTheme = Theme.of(context).textTheme;
    return Row(
      children: [
        Icon(icon, size: 17, color: k.accentInk),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: textTheme.labelMedium?.copyWith(
                  color: k.inkPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                subtitle,
                style: textTheme.labelSmall?.copyWith(
                  color: k.inkMuted,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Transform.scale(
          scale: 0.82,
          child: Switch(value: value, onChanged: onChanged),
        ),
      ],
    );
  }
}

class _MiniWavePreviewPainter extends CustomPainter {
  const _MiniWavePreviewPainter({
    required this.color,
    required this.strokeWidth,
    this.toolMode = CanvasToolMode.fountainPen,
    this.coreColor = Colors.white,
  });

  final Color color;
  final double strokeWidth;
  final CanvasToolMode toolMode;
  final Color coreColor;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()..moveTo(4, size.height * 0.65);
    path.cubicTo(
      size.width * 0.25,
      size.height * 0.05,
      size.width * 0.55,
      size.height * 1.05,
      size.width - 4,
      size.height * 0.35,
    );

    if (toolMode == CanvasToolMode.dottedPen) {
      final dotPaint = Paint()
        ..color = color
        ..style = PaintingStyle.fill;
      for (final m in path.computeMetrics()) {
        for (double d = 0; d <= m.length; d += 6.0) {
          final t = m.getTangentForOffset(d);
          if (t != null) {
            canvas.drawCircle(t.position, (strokeWidth * 0.55).clamp(1.0, 3.0), dotPaint);
          }
        }
      }
      return;
    }

    if (toolMode == CanvasToolMode.dashedPen) {
      final p = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round;
      for (final m in path.computeMetrics()) {
        var d = 0.0;
        while (d < m.length) {
          final end = d + 6.5 < m.length ? d + 6.5 : m.length;
          canvas.drawPath(m.extractPath(d, end), p);
          d += 11.0;
        }
      }
      return;
    }

    if (toolMode == CanvasToolMode.outlinePen) {
      canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = (strokeWidth * 1.9).clamp(3.6, 8.5)
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawPath(
        path,
        Paint()
          ..color = coreColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = (strokeWidth * 0.95).clamp(1.6, 4.5)
          ..strokeCap = StrokeCap.round,
      );
      return;
    }

    final effColor = toolMode == CanvasToolMode.pencil
        ? color.withValues(alpha: 0.72)
        : color;
    canvas.drawPath(
      path,
      Paint()
        ..color = effColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _MiniWavePreviewPainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.strokeWidth != strokeWidth ||
      oldDelegate.toolMode != toolMode;
}
