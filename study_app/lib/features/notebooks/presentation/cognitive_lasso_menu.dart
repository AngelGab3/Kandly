import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/kandly_theme.dart';
import '../../../core/widgets/kandly_glass_bar.dart';

/// Compact CollaNote-inspired contextual Lasso menu anchored directly above the active selection.
/// Default row: Cortar, Copiar, Duplicar, Color/Estilo, Borrar + expandable "IA ▾" drawer.
class CognitiveLassoMenu extends StatefulWidget {
  const CognitiveLassoMenu({
    super.key,
    required this.busy,
    required this.onConvertToLatex,
    required this.onEmbedGraphic,
    required this.onAuditProof,
    required this.onDistillCard,
    this.onRecognizeLocalText,
    this.onCut,
    required this.onDuplicate,
    required this.onCopy,
    required this.onScaleUp,
    required this.onRotateRight,
    required this.onWidthDelta,
    required this.onRecolor,
    required this.onGroup,
    required this.onDelete,
    required this.onClearSelection,
  });

  final bool busy;
  final VoidCallback onConvertToLatex;
  final VoidCallback onEmbedGraphic;
  final VoidCallback onAuditProof;
  final VoidCallback onDistillCard;
  final VoidCallback? onRecognizeLocalText;
  final VoidCallback? onCut;
  final VoidCallback onDuplicate;
  final VoidCallback onCopy;
  final VoidCallback onScaleUp;
  final VoidCallback onRotateRight;
  final ValueChanged<double> onWidthDelta;
  final ValueChanged<Color> onRecolor;
  final VoidCallback onGroup;
  final VoidCallback onDelete;
  final VoidCallback onClearSelection;

  @override
  State<CognitiveLassoMenu> createState() => _CognitiveLassoMenuState();
}

class _CognitiveLassoMenuState extends State<CognitiveLassoMenu> {
  bool _showAiRow = false;
  bool _showStyleRow = false;

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;

    return Container(
      constraints: const BoxConstraints(maxWidth: 560),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        boxShadow: k.elevationFloating,
      ),
      child: KandlyGlassBar(
        borderRadius: BorderRadius.circular(14),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Primary compact quick-action row (CollaNote-style)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (widget.onCut != null)
                    _QuickActionBtn(
                      icon: CupertinoIcons.scissors,
                      label: 'Cortar',
                      onTap: widget.onCut!,
                    ),
                  _QuickActionBtn(
                    icon: CupertinoIcons.doc_on_clipboard,
                    label: 'Copiar',
                    onTap: widget.onCopy,
                  ),
                  _QuickActionBtn(
                    icon: CupertinoIcons.doc_on_doc,
                    label: 'Duplicar',
                    onTap: widget.onDuplicate,
                  ),
                  _QuickActionBtn(
                    icon: CupertinoIcons.paintbrush,
                    label: 'Estilo',
                    active: _showStyleRow,
                    onTap: () => setState(() {
                      _showStyleRow = !_showStyleRow;
                      if (_showStyleRow) _showAiRow = false;
                    }),
                  ),
                  _QuickActionBtn(
                    icon: CupertinoIcons.trash,
                    label: 'Borrar',
                    danger: true,
                    onTap: widget.onDelete,
                  ),
                  Container(
                    width: 1,
                    height: 18,
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    color: k.borderSubtle,
                  ),
                  _QuickActionBtn(
                    icon: widget.busy
                        ? CupertinoIcons.hourglass
                        : CupertinoIcons.sparkles,
                    label: _showAiRow ? 'IA ▴' : 'IA ▾',
                    accent: true,
                    active: _showAiRow,
                    disabled: widget.busy,
                    onTap: () => setState(() {
                      _showAiRow = !_showAiRow;
                      if (_showAiRow) _showStyleRow = false;
                    }),
                  ),
                  const SizedBox(width: 2),
                  InkWell(
                    borderRadius: BorderRadius.circular(999),
                    onTap: widget.onClearSelection,
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Icon(
                        CupertinoIcons.xmark,
                        size: 14,
                        color: k.inkMuted,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Expandable AI actions row (LaTeX, Gráfico, Auditar, Flashcard + Local OCR)
            if (_showAiRow) ...[
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Divider(height: 1, color: k.borderSubtle),
              ),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _QuickActionBtn(
                      icon: CupertinoIcons.function,
                      label: 'LaTeX',
                      accent: true,
                      disabled: widget.busy,
                      onTap: widget.onConvertToLatex,
                    ),
                    _QuickActionBtn(
                      icon: CupertinoIcons.graph_square,
                      label: 'Gráfico',
                      accent: true,
                      disabled: widget.busy,
                      onTap: widget.onEmbedGraphic,
                    ),
                    _QuickActionBtn(
                      icon: CupertinoIcons.checkmark_shield,
                      label: 'Auditar',
                      accent: true,
                      disabled: widget.busy,
                      onTap: widget.onAuditProof,
                    ),
                    _QuickActionBtn(
                      icon: CupertinoIcons.bolt_fill,
                      label: 'Flashcard',
                      accent: true,
                      disabled: widget.busy,
                      onTap: widget.onDistillCard,
                    ),
                    if (widget.onRecognizeLocalText != null)
                      _QuickActionBtn(
                        icon: CupertinoIcons.doc_text_viewfinder,
                        label: 'Texto local',
                        disabled: widget.busy,
                        onTap: widget.onRecognizeLocalText!,
                      ),
                  ],
                ),
              ),
            ],

            // Expandable Color / Style & Geometry row
            if (_showStyleRow) ...[
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Divider(height: 1, color: k.borderSubtle),
              ),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final col in [
                      k.inkPrimary,
                      const Color(0xFF1B365D),
                      const Color(0xFFE65C00),
                      const Color(0xFF1F6B48),
                      const Color(0xFFBE123C),
                      const Color(0xFF2563EB),
                    ])
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: GestureDetector(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            widget.onRecolor(col);
                          },
                          child: Container(
                            width: 20,
                            height: 20,
                            decoration: BoxDecoration(
                              color: col,
                              shape: BoxShape.circle,
                              border: Border.all(color: k.borderStrong),
                            ),
                          ),
                        ),
                      ),
                    Container(
                      width: 1,
                      height: 18,
                      margin: const EdgeInsets.symmetric(horizontal: 5),
                      color: k.borderSubtle,
                    ),
                    _QuickActionBtn(
                      icon: CupertinoIcons.minus,
                      label: 'Grosor',
                      onTap: () => widget.onWidthDelta(-0.8),
                    ),
                    _QuickActionBtn(
                      icon: CupertinoIcons.plus,
                      label: 'Grosor',
                      onTap: () => widget.onWidthDelta(0.8),
                    ),
                    _QuickActionBtn(
                      icon: CupertinoIcons.zoom_in,
                      label: 'Escalar',
                      onTap: widget.onScaleUp,
                    ),
                    _QuickActionBtn(
                      icon: CupertinoIcons.rotate_right,
                      label: '15°',
                      onTap: widget.onRotateRight,
                    ),
                    _QuickActionBtn(
                      icon: CupertinoIcons.rectangle_stack,
                      label: 'Agrupar',
                      onTap: widget.onGroup,
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _QuickActionBtn extends StatelessWidget {
  const _QuickActionBtn({
    required this.icon,
    required this.label,
    required this.onTap,
    this.accent = false,
    this.active = false,
    this.danger = false,
    this.disabled = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool accent;
  final bool active;
  final bool danger;
  final bool disabled;

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    final bg = active
        ? k.accentSoft
        : (danger
            ? Colors.transparent
            : (accent ? k.accentSoft.withValues(alpha: 0.65) : Colors.transparent));
    final fg = danger
        ? k.danger
        : (accent || active ? k.accentInk : k.inkPrimary);

    return InkWell(
      borderRadius: BorderRadius.circular(9),
      onTap: disabled
          ? null
          : () {
              HapticFeedback.selectionClick();
              onTap();
            },
      child: Opacity(
        opacity: disabled ? 0.5 : 1.0,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 13.5, color: fg),
              const SizedBox(width: 4),
              Text(
                label,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: fg,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
