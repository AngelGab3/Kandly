import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../theme/appearance_prefs.dart';
import '../theme/kandly_theme.dart';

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
  final clean = trimmed.replaceAll('_', ' ');
  final label = clean[0].toUpperCase() + clean.substring(1);
  return (label: label, color: theme.subject.forArea(trimmed).dot);
}

/// Cozy dialog to create or edit a user-defined notebook/flashcard tag.
Future<UserTag?> showCreateUserTagDialog(
  BuildContext context,
  WidgetRef ref,
) async {
  final k = context.kandly;
  final nameCtrl = TextEditingController();
  var selectedHex = kCozyTagPalette.first;

  final created = await showDialog<UserTag>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setDlg) => AlertDialog(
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
              controller: nameCtrl,
              autofocus: true,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Nombre',
                hintText: 'Ej. Biología, Inglés, Examen 1…',
              ),
              onSubmitted: (_) async {
                final text = nameCtrl.text.trim();
                if (text.isEmpty) return;
                final tag = await ref
                    .read(userTagsProvider.notifier)
                    .addTag(name: text, colorHex: selectedHex);
                if (ctx.mounted) Navigator.of(ctx).pop(tag);
              },
            ),
            const SizedBox(height: 14),
            Text('Color', style: Theme.of(ctx).textTheme.labelMedium),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final hex in kCozyTagPalette)
                  GestureDetector(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setDlg(() => selectedHex = hex);
                    },
                    child: Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: parseUserTagColor(hex),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: selectedHex == hex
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
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () async {
              final text = nameCtrl.text.trim();
              if (text.isEmpty) return;
              final tag = await ref
                  .read(userTagsProvider.notifier)
                  .addTag(name: text, colorHex: selectedHex);
              if (ctx.mounted) Navigator.of(ctx).pop(tag);
            },
            child: const Text('Crear etiqueta'),
          ),
        ],
      ),
    ),
  );
  nameCtrl.dispose();
  return created;
}
