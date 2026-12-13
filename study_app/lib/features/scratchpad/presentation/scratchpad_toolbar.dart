import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/kandly_theme.dart';

class ScratchpadToolbar extends StatelessWidget {
  const ScratchpadToolbar({
    super.key,
    required this.palette,
    required this.selectedColorIndex,
    required this.canUndoOrClear,
    required this.onSelectColor,
    required this.onUndo,
    required this.onClear,
  });

  final List<Color> palette;
  final int selectedColorIndex;
  final bool canUndoOrClear;
  final ValueChanged<int> onSelectColor;
  final VoidCallback onUndo;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    return Row(
      children: [
        for (var i = 0; i < palette.length; i++)
          Semantics(
            button: true,
            selected: selectedColorIndex == i,
            label: 'Tinta ${i + 1}',
            child: InkWell(
              borderRadius: BorderRadius.circular(22),
              onTap: () => onSelectColor(i),
              child: SizedBox(
                width: 44,
                height: 44,
                child: Center(
                  child: Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      color: palette[i],
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: selectedColorIndex == i
                            ? k.accent
                            : Colors.transparent,
                        width: 2.5,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        const Spacer(),
        IconButton(
          tooltip: 'Deshacer trazo',
          constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
          icon: Icon(
            CupertinoIcons.arrow_uturn_left,
            size: 18,
            color: canUndoOrClear ? k.inkPrimary : k.inkMuted,
          ),
          onPressed: canUndoOrClear ? onUndo : null,
        ),
        IconButton(
          tooltip: 'Limpiar pizarrón',
          constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
          icon: Icon(
            CupertinoIcons.trash,
            size: 18,
            color: canUndoOrClear ? k.inkPrimary : k.inkMuted,
          ),
          onPressed: canUndoOrClear ? onClear : null,
        ),
      ],
    );
  }
}
