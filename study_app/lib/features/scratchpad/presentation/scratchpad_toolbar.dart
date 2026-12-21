import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/kandly_theme.dart';
import '../../../core/widgets/kandly_icons.dart';
import 'scratch_models.dart';

class ScratchpadToolbar extends StatelessWidget {
  const ScratchpadToolbar({
    super.key,
    required this.activeTool,
    required this.palette,
    required this.selectedColorIndex,
    required this.selectedWidthIndex,
    required this.paperPattern,
    required this.expanded,
    required this.canUndo,
    required this.canRedo,
    required this.canClear,
    required this.onSelectTool,
    required this.onSelectColor,
    required this.onSelectWidth,
    required this.onCyclePaperPattern,
    required this.onToggleExpanded,
    required this.onUndo,
    required this.onRedo,
    required this.onClear,
  });

  final ScratchTool activeTool;
  final List<Color> palette;
  final int selectedColorIndex;
  final int selectedWidthIndex;
  final ScratchPaperPattern paperPattern;
  final bool expanded;
  final bool canUndo;
  final bool canRedo;
  final bool canClear;
  final ValueChanged<ScratchTool> onSelectTool;
  final ValueChanged<int> onSelectColor;
  final ValueChanged<int> onSelectWidth;
  final VoidCallback onCyclePaperPattern;
  final VoidCallback onToggleExpanded;
  final VoidCallback onUndo;
  final VoidCallback onRedo;
  final VoidCallback onClear;

  String _patternLabel(ScratchPaperPattern pattern) => switch (pattern) {
    ScratchPaperPattern.grid => 'Papel: Cuadrícula',
    ScratchPaperPattern.dots => 'Papel: Puntos',
    ScratchPaperPattern.ruled => 'Papel: Rayado',
    ScratchPaperPattern.blank => 'Papel: Liso',
  };

  IconData _patternIcon(ScratchPaperPattern pattern) => switch (pattern) {
    ScratchPaperPattern.grid => CupertinoIcons.grid,
    ScratchPaperPattern.dots => CupertinoIcons.circle_grid_3x3,
    ScratchPaperPattern.ruled => CupertinoIcons.line_horizontal_3,
    ScratchPaperPattern.blank => CupertinoIcons.rectangle,
  };

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    const widthLabels = ['Fino', 'Medio', 'Grueso'];
    const widthDotSizes = [5.0, 8.0, 12.0];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _ToolButton(
            glyph: KandlyGlyph.fountainPen,
            tooltip: 'Pluma',
            selected: activeTool == ScratchTool.pen,
            onTap: () => onSelectTool(ScratchTool.pen),
          ),
          const SizedBox(width: 4),
          _ToolButton(
            glyph: KandlyGlyph.highlighter,
            tooltip: 'Resaltador',
            selected: activeTool == ScratchTool.highlighter,
            onTap: () => onSelectTool(ScratchTool.highlighter),
          ),
          const SizedBox(width: 4),
          _ToolButton(
            glyph: KandlyGlyph.eraser,
            tooltip: 'Borrador',
            selected: activeTool == ScratchTool.eraser,
            onTap: () => onSelectTool(ScratchTool.eraser),
          ),
          _ToolbarDivider(color: k.borderSubtle),
          for (var i = 0; i < palette.length; i++)
            Semantics(
              button: true,
              selected:
                  activeTool != ScratchTool.eraser && selectedColorIndex == i,
              label: 'Tinta ${i + 1}',
              child: Tooltip(
                message: 'Tinta ${i + 1}',
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () => onSelectColor(i),
                  child: SizedBox(
                    width: 36,
                    height: 44,
                    child: Center(
                      child: AnimatedOpacity(
                        duration: const Duration(milliseconds: 120),
                        opacity: activeTool == ScratchTool.eraser ? 0.45 : 1.0,
                        child: Container(
                          width: 20,
                          height: 20,
                          decoration: BoxDecoration(
                            color: palette[i],
                            shape: BoxShape.circle,
                            border: Border.all(
                              color:
                                  activeTool != ScratchTool.eraser &&
                                      selectedColorIndex == i
                                  ? k.accent
                                  : Colors.transparent,
                              width: 2.4,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          _ToolbarDivider(color: k.borderSubtle),
          for (var w = 0; w < widthDotSizes.length; w++)
            Tooltip(
              message: activeTool == ScratchTool.eraser
                  ? 'Radio borrador: ${widthLabels[w]}'
                  : 'Grosor: ${widthLabels[w]}',
              child: Semantics(
                button: true,
                selected: selectedWidthIndex == w,
                label: 'Grosor ${widthLabels[w]}',
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () => onSelectWidth(w),
                  child: Container(
                    width: 32,
                    height: 36,
                    margin: const EdgeInsets.symmetric(horizontal: 1),
                    decoration: BoxDecoration(
                      color: selectedWidthIndex == w
                          ? k.accentSoft
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: selectedWidthIndex == w
                            ? k.accent.withValues(alpha: 0.45)
                            : Colors.transparent,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Container(
                      width: widthDotSizes[w],
                      height: widthDotSizes[w],
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: selectedWidthIndex == w
                            ? k.accentInk
                            : k.inkSecondary,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          _ToolbarDivider(color: k.borderSubtle),
          IconButton(
            tooltip: _patternLabel(paperPattern),
            constraints: const BoxConstraints(minWidth: 40, minHeight: 44),
            icon: Icon(
              _patternIcon(paperPattern),
              size: 18,
              color: k.inkPrimary,
            ),
            onPressed: onCyclePaperPattern,
          ),
          IconButton(
            tooltip: expanded ? 'Reducir pizarrón' : 'Ampliar pizarrón',
            constraints: const BoxConstraints(minWidth: 40, minHeight: 44),
            icon: Icon(
              expanded
                  ? CupertinoIcons.arrow_down_right_arrow_up_left
                  : CupertinoIcons.arrow_up_left_arrow_down_right,
              size: 17,
              color: expanded ? k.accentInk : k.inkPrimary,
            ),
            onPressed: onToggleExpanded,
          ),
          IconButton(
            tooltip: 'Deshacer trazo',
            constraints: const BoxConstraints(minWidth: 40, minHeight: 44),
            icon: Icon(
              CupertinoIcons.arrow_uturn_left,
              size: 18,
              color: canUndo ? k.inkPrimary : k.inkMuted,
            ),
            onPressed: canUndo ? onUndo : null,
          ),
          IconButton(
            tooltip: 'Rehacer trazo',
            constraints: const BoxConstraints(minWidth: 40, minHeight: 44),
            icon: Icon(
              CupertinoIcons.arrow_uturn_right,
              size: 18,
              color: canRedo ? k.inkPrimary : k.inkMuted,
            ),
            onPressed: canRedo ? onRedo : null,
          ),
          IconButton(
            tooltip: 'Limpiar pizarrón',
            constraints: const BoxConstraints(minWidth: 40, minHeight: 44),
            icon: Icon(
              CupertinoIcons.trash,
              size: 18,
              color: canClear ? k.danger : k.inkMuted,
            ),
            onPressed: canClear ? onClear : null,
          ),
        ],
      ),
    );
  }
}

class _ToolButton extends StatelessWidget {
  const _ToolButton({
    required this.glyph,
    required this.tooltip,
    required this.selected,
    required this.onTap,
  });

  final KandlyGlyph glyph;
  final String tooltip;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        selected: selected,
        label: tooltip,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: selected ? k.accentSoft : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: selected ? k.accent : Colors.transparent,
                width: 1.4,
              ),
            ),
            alignment: Alignment.center,
            child: KandlyGlyphIcon(
              glyph: glyph,
              size: 20,
              color: selected ? k.accentInk : k.inkSecondary,
              accentColor: k.accent,
              filled: selected,
            ),
          ),
        ),
      ),
    );
  }
}

class _ToolbarDivider extends StatelessWidget {
  const _ToolbarDivider({required this.color});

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
