import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../theme/appearance_prefs.dart';
import '../theme/kandly_theme.dart';
import '../utils/discipline_labels.dart';

Color parseUserTagColor(String hex, {Color fallback = const Color(0xFFE07A5F)}) {
  final clean = hex.replaceFirst('#', '').trim();
  if (clean.length == 6) {
    final v = int.tryParse('FF$clean', radix: 16);
    if (v != null) return Color(v);
  }
  return fallback;
}

/// Resolves a stored `subjectArea` wire/id/name into a display label and dot color.
({String label, Color color}) resolveUserTagDisplay(
  String rawArea,
  List<UserTag> tags, {
  required KandlyTheme theme,
}) {
  final trimmed = rawArea.trim();
  if (trimmed.isEmpty ||
      trimmed.toLowerCase() == 'general' ||
      trimmed.toLowerCase() == 'interdisciplinary') {
    return (label: '', color: theme.accent);
  }
  final match = tags
      .where(
        (t) =>
            t.id == trimmed || t.name.toLowerCase() == trimmed.toLowerCase(),
      )
      .firstOrNull;
  if (match != null) {
    return (
      label: match.name,
      color: parseUserTagColor(match.colorHex, fallback: theme.accent),
    );
  }
  final label = humanSubjectLabel(trimmed);
  return (label: label, color: theme.subject.forArea(trimmed).dot);
}

/// Cozy dialog to create or edit a user-defined notebook/flashcard tag.
Future<UserTag?> showCreateUserTagDialog(
  BuildContext context,
  WidgetRef ref,
) {
  return showDialog<UserTag>(
    context: context,
    builder: (_) => const _CreateUserTagDialog(),
  );
}

class _CreateUserTagDialog extends ConsumerStatefulWidget {
  const _CreateUserTagDialog();

  @override
  ConsumerState<_CreateUserTagDialog> createState() =>
      _CreateUserTagDialogState();
}

class _CreateUserTagDialogState extends ConsumerState<_CreateUserTagDialog> {
  late final TextEditingController _nameCtrl;
  String _selectedHex = kCozyTagPalette.first;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving) return;
    final text = _nameCtrl.text.trim();
    if (text.isEmpty) return;
    setState(() => _saving = true);
    try {
      final tag = await ref
          .read(userTagsProvider.notifier)
          .addTag(name: text, colorHex: _selectedHex);
      if (mounted) Navigator.of(context).pop(tag);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    return AlertDialog(
      backgroundColor: k.surfaceRaised,
      shape: ContinuousRectangleBorder(
        borderRadius: BorderRadius.circular(28),
      ),
      title: Row(
        children: [
          Icon(CupertinoIcons.tag_fill, size: 18, color: k.accentInk),
          const SizedBox(width: 8),
          const Text('Nueva etiqueta'),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _nameCtrl,
            autofocus: true,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Nombre',
              hintText: 'Ej. Biología, Inglés, Examen 1…',
            ),
            onSubmitted: (_) => _submit(),
          ),
          const SizedBox(height: 14),
          Text('Color', style: Theme.of(context).textTheme.labelMedium),
          const SizedBox(height: 8),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final hex in kCozyTagPalette)
                GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _selectedHex = hex);
                  },
                  child: Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: parseUserTagColor(hex),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: _selectedHex == hex
                            ? k.inkPrimary
                            : Colors.transparent,
                        width: 2.4,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _saving ? null : _submit,
          child: const Text('Crear etiqueta'),
        ),
      ],
    );
  }
}
