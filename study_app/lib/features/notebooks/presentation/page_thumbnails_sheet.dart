import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/kandly_theme.dart';
import '../domain/notebook_models.dart';

/// Thumbnail grid modal for managing US Letter pages:
/// jump to page, reorder, insert blank Letter page, insert PDF pages, duplicate,
/// delete, toggle portrait/landscape, change paper template, and bookmark.
Future<void> showPageThumbnailsSheet(
  BuildContext context, {
  required StudioNotebook notebook,
  required int activePageIndex,
  required ValueChanged<int> onJumpToPage,
  required void Function(int afterIndex) onInsertBlankPage,
  required void Function(int afterIndex) onInsertPdfPages,
  required ValueChanged<int> onDuplicatePage,
  required ValueChanged<int> onDeletePage,
  required void Function(int oldIndex, int newIndex) onMovePage,
  required void Function(int index, PaperTemplate template) onChangeTemplate,
  required ValueChanged<int> onToggleOrientation,
  required ValueChanged<int> onToggleBookmark,
}) {
  final k = context.kandly;
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: k.surfaceRaised,
    isScrollControlled: true,
    shape: const ContinuousRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
    ),
    builder: (ctx) {
      final textTheme = Theme.of(ctx).textTheme;
      return DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.82,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        builder: (_, scrollCtrl) => Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: k.borderStrong,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Páginas Tamaño Carta', style: textTheme.titleLarge),
                        Text(
                          '${notebook.pages.length} hojas · ${notebook.title}',
                          style: textTheme.bodySmall?.copyWith(
                            color: k.inkSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  FilledButton.icon(
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      onInsertBlankPage(notebook.pages.length - 1);
                    },
                    icon: const Icon(CupertinoIcons.add, size: 16),
                    label: const Text('Nueva hoja'),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: k.borderSubtle),
            Expanded(
              child: GridView.builder(
                controller: scrollCtrl,
                padding: const EdgeInsets.all(20),
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 220,
                  mainAxisSpacing: 16,
                  crossAxisSpacing: 16,
                  childAspectRatio: 0.72,
                ),
                itemCount: notebook.pages.length,
                itemBuilder: (ctx, idx) {
                  final page = notebook.pages[idx];
                  final isActive = idx == activePageIndex;
                  return Container(
                    decoration: BoxDecoration(
                      color: k.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isActive ? k.accent : k.borderSubtle,
                        width: isActive ? 2 : 1,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: InkWell(
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(13),
                            ),
                            onTap: () {
                              HapticFeedback.selectionClick();
                              Navigator.of(ctx).pop();
                              onJumpToPage(idx);
                            },
                            child: Padding(
                              padding: const EdgeInsets.all(10),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Text(
                                        'Pág. ${idx + 1}',
                                        style: textTheme.labelMedium?.copyWith(
                                          fontWeight: FontWeight.w600,
                                          color: isActive
                                              ? k.accentInk
                                              : k.inkPrimary,
                                        ),
                                      ),
                                      const Spacer(),
                                      GestureDetector(
                                        onTap: () {
                                          HapticFeedback.selectionClick();
                                          Navigator.of(ctx).pop();
                                          onToggleBookmark(idx);
                                        },
                                        child: Icon(
                                          page.isBookmarked
                                              ? CupertinoIcons.bookmark_fill
                                              : CupertinoIcons.bookmark,
                                          size: 16,
                                          color: page.isBookmarked
                                              ? k.accent
                                              : k.inkMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const Spacer(),
                                  Center(
                                    child: Column(
                                      children: [
                                        Icon(
                                          page.pdfAssetPath != null
                                              ? CupertinoIcons.doc_richtext
                                              : (page.orientation ==
                                                      PageOrientation.landscape
                                                  ? CupertinoIcons.rectangle
                                                  : CupertinoIcons.doc_text),
                                          size: 28,
                                          color: k.inkMuted,
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          page.template.label,
                                          style: textTheme.labelSmall?.copyWith(
                                            color: k.inkSecondary,
                                          ),
                                        ),
                                        Text(
                                          '${page.strokes.length} trazos · ${page.objects.length} obj.',
                                          style: textTheme.labelSmall?.copyWith(
                                            color: k.inkMuted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const Spacer(),
                                ],
                              ),
                            ),
                          ),
                        ),
                        Divider(height: 1, color: k.borderSubtle),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 2,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              if (idx > 0)
                                _MiniAction(
                                  icon: CupertinoIcons.chevron_left,
                                  tooltip: 'Mover antes',
                                  onTap: () {
                                    Navigator.of(ctx).pop();
                                    onMovePage(idx, idx - 1);
                                  },
                                )
                              else
                                const SizedBox(width: 28),
                              _MiniAction(
                                icon: CupertinoIcons.add_circled,
                                tooltip: 'Insertar hoja después',
                                onTap: () {
                                  Navigator.of(ctx).pop();
                                  onInsertBlankPage(idx);
                                },
                              ),
                              _MiniAction(
                                icon: CupertinoIcons.doc_on_doc,
                                tooltip: 'Duplicar',
                                onTap: () {
                                  Navigator.of(ctx).pop();
                                  onDuplicatePage(idx);
                                },
                              ),
                              PopupMenuButton<String>(
                                tooltip: 'Más opciones',
                                icon: Icon(
                                  CupertinoIcons.ellipsis,
                                  size: 16,
                                  color: k.inkSecondary,
                                ),
                                onSelected: (action) {
                                  Navigator.of(ctx).pop();
                                  if (action == 'orient') {
                                    onToggleOrientation(idx);
                                  } else if (action == 'pdf') {
                                    onInsertPdfPages(idx);
                                  } else if (action == 'delete') {
                                    onDeletePage(idx);
                                  } else if (action.startsWith('tpl:')) {
                                    onChangeTemplate(
                                      idx,
                                      PaperTemplate.fromWire(
                                        action.substring(4),
                                      ),
                                    );
                                  }
                                },
                                itemBuilder: (_) => [
                                  PopupMenuItem(
                                    value: 'orient',
                                    child: Text(
                                      page.orientation ==
                                              PageOrientation.portrait
                                          ? 'Cambiar a horizontal'
                                          : 'Cambiar a vertical',
                                    ),
                                  ),
                                  const PopupMenuItem(
                                    value: 'pdf',
                                    child: Text('Intercalar PDF después'),
                                  ),
                                  const PopupMenuDivider(),
                                  for (final tpl in PaperTemplate.values)
                                    PopupMenuItem(
                                      value: 'tpl:${tpl.wire}',
                                      child: Text('Papel: ${tpl.label}'),
                                    ),
                                  if (notebook.pages.length > 1) ...[
                                    const PopupMenuDivider(),
                                    const PopupMenuItem(
                                      value: 'delete',
                                      child: Text('Eliminar página'),
                                    ),
                                  ],
                                ],
                              ),
                              if (idx < notebook.pages.length - 1)
                                _MiniAction(
                                  icon: CupertinoIcons.chevron_right,
                                  tooltip: 'Mover después',
                                  onTap: () {
                                    Navigator.of(ctx).pop();
                                    onMovePage(idx, idx + 1);
                                  },
                                )
                              else
                                const SizedBox(width: 28),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      );
    },
  );
}

class _MiniAction extends StatelessWidget {
  const _MiniAction({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    return Tooltip(
      message: tooltip,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Icon(icon, size: 15, color: k.inkSecondary),
        ),
      ),
    );
  }
}
