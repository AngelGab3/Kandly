import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/kandly_theme.dart';
import '../../../core/widgets/kandly_glass_bar.dart';
import '../domain/notebook_models.dart';

/// Editorial floating toolbar inspired by Apple PencilKit × Kandly HIG v3.
class EditorialFloatingToolbar extends StatelessWidget {
  const EditorialFloatingToolbar({
    super.key,
    required this.toolMode,
    required this.inkColor,
    required this.strokeWidth,
    required this.favoriteColors,
    required this.stylusOnly,
    required this.rulerVisible,
    required this.highlighterStraightLine,
    required this.eraserHighlighterOnly,
    required this.canUndo,
    required this.canRedo,
    required this.isRecordingAudio,
    required this.hasClipboard,
    required this.onSelectTool,
    required this.onSelectColor,
    required this.onSelectWidth,
    required this.onToggleStylusOnly,
    required this.onToggleRuler,
    required this.onRotateRuler,
    required this.onToggleHighlighterStraightLine,
    required this.onToggleEraserHighlighterOnly,
    required this.onUndo,
    required this.onRedo,
    required this.onToggleAudioRecord,
    required this.onPasteClipboard,
  });

  final CanvasToolMode toolMode;
  final Color inkColor;
  final double strokeWidth;
  final List<Color> favoriteColors;
  final bool stylusOnly;
  final bool rulerVisible;
  final bool highlighterStraightLine;
  final bool eraserHighlighterOnly;
  final bool canUndo;
  final bool canRedo;
  final bool isRecordingAudio;
  final bool hasClipboard;

  final ValueChanged<CanvasToolMode> onSelectTool;
  final ValueChanged<Color> onSelectColor;
  final ValueChanged<double> onSelectWidth;
  final VoidCallback onToggleStylusOnly;
  final VoidCallback onToggleRuler;
  final ValueChanged<double> onRotateRuler;
  final VoidCallback onToggleHighlighterStraightLine;
  final VoidCallback onToggleEraserHighlighterOnly;
  final VoidCallback onUndo;
  final VoidCallback onRedo;
  final VoidCallback onToggleAudioRecord;
  final VoidCallback onPasteClipboard;

  static const _widthPresets = <double>[1.6, 2.8, 4.8, 8.0];
  static const _extendedPalette = <Color>[
    Color(0xFF1A1816),
    Color(0xFF1B365D),
    Color(0xFFE65C00),
    Color(0xFF1F6B48),
    Color(0xFFB42318),
    Color(0xFF5E4FA2),
    Color(0xFFF2C94C),
    Color(0xFF2F80ED),
    Color(0xFF6D665E),
    Color(0xFFD6336C),
    Color(0xFF0E7490),
    Color(0xFF8A5A00),
  ];

  void _showColorPickerSheet(BuildContext context) {
    final k = context.kandly;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: k.surfaceRaised,
      shape: const ContinuousRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Paleta de tinta', style: Theme.of(ctx).textTheme.titleMedium),
            const SizedBox(height: 16),
            Wrap(
              spacing: 14,
              runSpacing: 14,
              children: [
                for (final c in _extendedPalette)
                  InkWell(
                    borderRadius: BorderRadius.circular(999),
                    onTap: () {
                      HapticFeedback.selectionClick();
                      onSelectColor(c);
                      Navigator.of(ctx).pop();
                    },
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: c,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: c.toARGB32() == inkColor.toARGB32()
                              ? k.accent
                              : k.borderStrong,
                          width: c.toARGB32() == inkColor.toARGB32() ? 3 : 1,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 18),
            OutlinedButton.icon(
              onPressed: () {
                Navigator.of(ctx).pop();
                onSelectTool(CanvasToolMode.eyedropper);
              },
              icon: const Icon(CupertinoIcons.eyedropper, size: 16),
              label: const Text('Cuentagotas sobre la hoja'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    final isEraser =
        toolMode == CanvasToolMode.eraserVector ||
        toolMode == CanvasToolMode.eraserPartial;
    final isLasso =
        toolMode == CanvasToolMode.lassoFreehand ||
        toolMode == CanvasToolMode.lassoRect;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Contextual sub-pill for Highlighter, Eraser, Lasso, or Ruler
        if (toolMode == CanvasToolMode.highlighter ||
            isEraser ||
            isLasso ||
            rulerVisible)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: KandlyGlassBar(
              borderRadius: BorderRadius.circular(999),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (toolMode == CanvasToolMode.highlighter)
                    _SubChip(
                      label: 'Trazo recto',
                      active: highlighterStraightLine,
                      onTap: onToggleHighlighterStraightLine,
                    ),
                  if (isEraser) ...[
                    _SubChip(
                      label: 'Vectorial',
                      active: toolMode == CanvasToolMode.eraserVector,
                      onTap: () => onSelectTool(CanvasToolMode.eraserVector),
                    ),
                    const SizedBox(width: 6),
                    _SubChip(
                      label: 'Parcial',
                      active: toolMode == CanvasToolMode.eraserPartial,
                      onTap: () => onSelectTool(CanvasToolMode.eraserPartial),
                    ),
                    const SizedBox(width: 6),
                    _SubChip(
                      label: 'Solo resaltador',
                      active: eraserHighlighterOnly,
                      onTap: onToggleEraserHighlighterOnly,
                    ),
                  ],
                  if (isLasso) ...[
                    _SubChip(
                      label: 'Mano alzada',
                      active: toolMode == CanvasToolMode.lassoFreehand,
                      onTap: () => onSelectTool(CanvasToolMode.lassoFreehand),
                    ),
                    const SizedBox(width: 6),
                    _SubChip(
                      label: 'Rectangular',
                      active: toolMode == CanvasToolMode.lassoRect,
                      onTap: () => onSelectTool(CanvasToolMode.lassoRect),
                    ),
                    if (hasClipboard) ...[
                      const SizedBox(width: 6),
                      _SubChip(
                        label: 'Pegar aquí',
                        active: false,
                        onTap: onPasteClipboard,
                      ),
                    ],
                  ],
                  if (rulerVisible) ...[
                    if (toolMode == CanvasToolMode.highlighter ||
                        isEraser ||
                        isLasso)
                      const SizedBox(width: 8),
                    _SubChip(
                      label: 'Regla -15°',
                      active: false,
                      onTap: () => onRotateRuler(-0.261799),
                    ),
                    const SizedBox(width: 6),
                    _SubChip(
                      label: 'Regla +15°',
                      active: false,
                      onTap: () => onRotateRuler(0.261799),
                    ),
                  ],
                ],
              ),
            ),
          ),

        // Main floating Apple PencilKit × Kandly HIG bar
        Container(
          constraints: const BoxConstraints(maxWidth: 960),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            boxShadow: k.elevationFloating,
          ),
          child: KandlyGlassBar(
            borderRadius: BorderRadius.circular(24),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Undo / Redo
                  _ToolIconBtn(
                    icon: CupertinoIcons.arrow_uturn_left,
                    tooltip: 'Deshacer',
                    enabled: canUndo,
                    onTap: onUndo,
                  ),
                  _ToolIconBtn(
                    icon: CupertinoIcons.arrow_uturn_right,
                    tooltip: 'Rehacer',
                    enabled: canRedo,
                    onTap: onRedo,
                  ),
                  _Divider(color: k.borderSubtle),

                  // 3 Pens + Highlighter
                  _ToolIconBtn(
                    icon: CupertinoIcons.pencil,
                    tooltip: 'Pluma estilográfica (presión)',
                    selected: toolMode == CanvasToolMode.fountainPen,
                    onTap: () => onSelectTool(CanvasToolMode.fountainPen),
                  ),
                  _ToolIconBtn(
                    icon: CupertinoIcons.pen,
                    tooltip: 'Bolígrafo técnico (constante)',
                    selected: toolMode == CanvasToolMode.technicalPen,
                    onTap: () => onSelectTool(CanvasToolMode.technicalPen),
                  ),
                  _ToolIconBtn(
                    icon: CupertinoIcons.paintbrush,
                    tooltip: 'Pincel / Marcador',
                    selected: toolMode == CanvasToolMode.brush,
                    onTap: () => onSelectTool(CanvasToolMode.brush),
                  ),
                  _ToolIconBtn(
                    icon: CupertinoIcons.scribble,
                    tooltip: 'Resaltador inteligente',
                    selected: toolMode == CanvasToolMode.highlighter,
                    onTap: () => onSelectTool(CanvasToolMode.highlighter),
                  ),

                  // Dual Eraser & Lasso
                  _ToolIconBtn(
                    icon: CupertinoIcons.clear_thick,
                    tooltip: 'Borrador dual',
                    selected: isEraser,
                    onTap: () => onSelectTool(
                      isEraser
                          ? CanvasToolMode.eraserPartial
                          : CanvasToolMode.eraserVector,
                    ),
                  ),
                  _ToolIconBtn(
                    icon: CupertinoIcons.lasso,
                    tooltip: 'Lazo / Lazo Cognitivo',
                    selected: isLasso,
                    onTap: () => onSelectTool(CanvasToolMode.lassoFreehand),
                  ),
                  _ToolIconBtn(
                    icon: CupertinoIcons.line_horizontal_3_decrease,
                    tooltip: 'Regla y transportador',
                    selected: rulerVisible,
                    onTap: onToggleRuler,
                  ),
                  _Divider(color: k.borderSubtle),

                  // Rich STEM insertions & Laser
                  _ToolIconBtn(
                    icon: CupertinoIcons.textformat,
                    tooltip: 'Caja de texto',
                    selected: toolMode == CanvasToolMode.textBox,
                    onTap: () => onSelectTool(CanvasToolMode.textBox),
                  ),
                  _ToolIconBtn(
                    icon: CupertinoIcons.function,
                    tooltip: 'Bloque LaTeX',
                    selected: toolMode == CanvasToolMode.latexBox,
                    onTap: () => onSelectTool(CanvasToolMode.latexBox),
                  ),
                  _ToolIconBtn(
                    icon: CupertinoIcons.photo,
                    tooltip: 'Insertar imagen',
                    selected: toolMode == CanvasToolMode.imageInsert,
                    onTap: () => onSelectTool(CanvasToolMode.imageInsert),
                  ),
                  _ToolIconBtn(
                    icon: CupertinoIcons.dot_radiowaves_left_right,
                    tooltip: 'Puntero láser (1.5 s)',
                    selected: toolMode == CanvasToolMode.laser,
                    onTap: () => onSelectTool(CanvasToolMode.laser),
                  ),
                  _Divider(color: k.borderSubtle),

                  // Quick thickness presets
                  for (final w in _widthPresets)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(999),
                        onTap: () {
                          HapticFeedback.selectionClick();
                          onSelectWidth(w);
                        },
                        child: Container(
                          width: 30,
                          height: 36,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: (strokeWidth - w).abs() < 0.4
                                ? k.accentSoft
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Container(
                            width: (w * 1.9 + 3).clamp(5.0, 16.0),
                            height: (w * 1.9 + 3).clamp(5.0, 16.0),
                            decoration: BoxDecoration(
                              color: (strokeWidth - w).abs() < 0.4
                                  ? k.accentInk
                                  : k.inkSecondary,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                      ),
                    ),
                  _Divider(color: k.borderSubtle),

                  // Favorite color dots + Full picker / Eyedropper
                  for (final c in favoriteColors)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(999),
                        onTap: () {
                          HapticFeedback.selectionClick();
                          onSelectColor(c);
                        },
                        child: Container(
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            color: c,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: c.toARGB32() == inkColor.toARGB32()
                                  ? k.accent
                                  : k.borderStrong,
                              width:
                                  c.toARGB32() == inkColor.toARGB32() ? 2.5 : 1,
                            ),
                          ),
                        ),
                      ),
                    ),
                  _ToolIconBtn(
                    icon: CupertinoIcons.eyedropper,
                    tooltip: 'Selector de color y cuentagotas',
                    selected: toolMode == CanvasToolMode.eyedropper,
                    onTap: () => _showColorPickerSheet(context),
                  ),
                  _Divider(color: k.borderSubtle),

                  // Lecture Audio Sync record toggle & Stylus-only palm rejection
                  _ToolIconBtn(
                    icon: isRecordingAudio
                        ? CupertinoIcons.stop_circle_fill
                        : CupertinoIcons.mic,
                    tooltip: isRecordingAudio
                        ? 'Detener grabación sincronizada'
                        : 'Grabar audio sincronizado con trazos',
                    selected: isRecordingAudio,
                    activeColor: isRecordingAudio ? k.danger : null,
                    onTap: onToggleAudioRecord,
                  ),
                  _ToolIconBtn(
                    icon: CupertinoIcons.hand_draw,
                    tooltip: stylusOnly
                        ? 'Solo Apple Pencil activo (rechazo de palma)'
                        : 'Dibujo con dedo y Pencil',
                    selected: stylusOnly,
                    onTap: onToggleStylusOnly,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ToolIconBtn extends StatelessWidget {
  const _ToolIconBtn({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.selected = false,
    this.enabled = true,
    this.activeColor,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final bool selected;
  final bool enabled;
  final Color? activeColor;

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    final fg = !enabled
        ? k.inkMuted.withValues(alpha: 0.45)
        : (selected ? (activeColor ?? k.accentInk) : k.inkSecondary);
    return Tooltip(
      message: tooltip,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: enabled
            ? () {
                HapticFeedback.selectionClick();
                onTap();
              }
            : null,
        child: Container(
          constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected
                ? (activeColor?.withValues(alpha: 0.14) ?? k.accentSoft)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, size: 19, color: fg),
        ),
      ),
    );
  }
}

class _SubChip extends StatelessWidget {
  const _SubChip({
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
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: active ? k.accentSoft : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: active ? k.accent.withValues(alpha: 0.5) : k.borderSubtle,
          ),
        ),
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: active ? k.accentInk : k.inkSecondary,
            fontWeight: active ? FontWeight.w600 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

class _Divider extends StatelessWidget {
  const _Divider({required this.color});
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 22,
      margin: const EdgeInsets.symmetric(horizontal: 6),
      color: color,
    );
  }
}
