import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/kandly_theme.dart';
import '../../../core/widgets/kandly_glass_bar.dart';

/// Floating HIG action menu over an active Lasso selection:
/// combines geometric transforms (duplicate, copy, scale, rotate, recolor, group, delete)
/// with the 4 Cognitive Lasso actions (LaTeX, TikZ/Matplotlib, Socratic Audit, Distill FSRS Card).
class CognitiveLassoMenu extends StatelessWidget {
  const CognitiveLassoMenu({
    super.key,
    required this.busy,
    required this.onConvertToLatex,
    required this.onEmbedGraphic,
    required this.onAuditProof,
    required this.onDistillCard,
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
  Widget build(BuildContext context) {
    final k = context.kandly;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      constraints: const BoxConstraints(maxWidth: 680),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: k.elevationFloating,
      ),
      child: KandlyGlassBar(
        borderRadius: BorderRadius.circular(20),
        padding: const EdgeInsets.all(10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(CupertinoIcons.sparkles, size: 15, color: k.accentInk),
                const SizedBox(width: 6),
                Text(
                  'Lazo Cognitivo',
                  style: textTheme.labelMedium?.copyWith(
                    color: k.accentInk,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (busy) ...[
                  const SizedBox(width: 10),
                  SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: k.accent,
                    ),
                  ),
                ],
                const Spacer(),
                InkWell(
                  onTap: onClearSelection,
                  child: Icon(
                    CupertinoIcons.xmark_circle_fill,
                    size: 18,
                    color: k.inkMuted,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                _CognitiveBtn(
                  icon: CupertinoIcons.function,
                  label: 'Convertir a LaTeX',
                  accent: true,
                  disabled: busy,
                  onTap: onConvertToLatex,
                ),
                _CognitiveBtn(
                  icon: CupertinoIcons.graph_square,
                  label: 'Gráfico TikZ / Mpl',
                  accent: true,
                  disabled: busy,
                  onTap: onEmbedGraphic,
                ),
                _CognitiveBtn(
                  icon: CupertinoIcons.checkmark_shield,
                  label: 'Auditar demostración',
                  accent: true,
                  disabled: busy,
                  onTap: onAuditProof,
                ),
                _CognitiveBtn(
                  icon: CupertinoIcons.bolt_fill,
                  label: 'Destilar tarjeta',
                  accent: true,
                  disabled: busy,
                  onTap: onDistillCard,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Divider(height: 1, color: k.borderSubtle),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                _CognitiveBtn(
                  icon: CupertinoIcons.doc_on_doc,
                  label: 'Duplicar',
                  onTap: onDuplicate,
                ),
                _CognitiveBtn(
                  icon: CupertinoIcons.scissors,
                  label: 'Copiar',
                  onTap: onCopy,
                ),
                _CognitiveBtn(
                  icon: CupertinoIcons.zoom_in,
                  label: 'Escalar +',
                  onTap: onScaleUp,
                ),
                _CognitiveBtn(
                  icon: CupertinoIcons.rotate_right,
                  label: 'Rotar 15°',
                  onTap: onRotateRight,
                ),
                _CognitiveBtn(
                  icon: CupertinoIcons.minus,
                  label: 'Grosor -',
                  onTap: () => onWidthDelta(-0.8),
                ),
                _CognitiveBtn(
                  icon: CupertinoIcons.plus,
                  label: 'Grosor +',
                  onTap: () => onWidthDelta(0.8),
                ),
                _CognitiveBtn(
                  icon: CupertinoIcons.rectangle_stack,
                  label: 'Agrupar',
                  onTap: onGroup,
                ),
                for (final col in [k.inkPrimary, k.secondary, k.accent, k.success])
                  InkWell(
                    borderRadius: BorderRadius.circular(999),
                    onTap: () {
                      HapticFeedback.selectionClick();
                      onRecolor(col);
                    },
                    child: Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        color: col,
                        shape: BoxShape.circle,
                        border: Border.all(color: k.borderStrong),
                      ),
                    ),
                  ),
                _CognitiveBtn(
                  icon: CupertinoIcons.trash,
                  label: 'Borrar',
                  danger: true,
                  onTap: onDelete,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CognitiveBtn extends StatelessWidget {
  const _CognitiveBtn({
    required this.icon,
    required this.label,
    required this.onTap,
    this.accent = false,
    this.danger = false,
    this.disabled = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool accent;
  final bool danger;
  final bool disabled;

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    final bg = danger
        ? k.dangerSoft
        : (accent ? k.accentSoft : k.surfaceRaised);
    final fg = danger ? k.danger : (accent ? k.accentInk : k.inkPrimary);

    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: disabled
          ? null
          : () {
              HapticFeedback.lightImpact();
              onTap();
            },
      child: Opacity(
        opacity: disabled ? 0.5 : 1.0,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: accent
                  ? k.accent.withValues(alpha: 0.32)
                  : (danger ? k.danger.withValues(alpha: 0.3) : k.borderSubtle),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 14, color: fg),
              const SizedBox(width: 5),
              Text(
                label,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: fg,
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
