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
  ValueChanged<Set<String>>? onDeletePages,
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
    builder: (ctx) => _PageThumbnailsSheetContent(
      notebook: notebook,
      activePageIndex: activePageIndex,
      onJumpToPage: onJumpToPage,
      onInsertBlankPage: onInsertBlankPage,
      onInsertPdfPages: onInsertPdfPages,
      onDuplicatePage: onDuplicatePage,
      onDeletePage: onDeletePage,
      onDeletePages: onDeletePages,
      onMovePage: onMovePage,
      onChangeTemplate: onChangeTemplate,
      onToggleOrientation: onToggleOrientation,
      onToggleBookmark: onToggleBookmark,
    ),
  );
}

class _PageThumbnailsSheetContent extends StatefulWidget {
  const _PageThumbnailsSheetContent({
    required this.notebook,
    required this.activePageIndex,
    required this.onJumpToPage,
    required this.onInsertBlankPage,
    required this.onInsertPdfPages,
    required this.onDuplicatePage,
    required this.onDeletePage,
    required this.onDeletePages,
    required this.onMovePage,
    required this.onChangeTemplate,
    required this.onToggleOrientation,
    required this.onToggleBookmark,
  });

  final StudioNotebook notebook;
  final int activePageIndex;
  final ValueChanged<int> onJumpToPage;
  final void Function(int afterIndex) onInsertBlankPage;
  final void Function(int afterIndex) onInsertPdfPages;
  final ValueChanged<int> onDuplicatePage;
  final ValueChanged<int> onDeletePage;
  final ValueChanged<Set<String>>? onDeletePages;
  final void Function(int oldIndex, int newIndex) onMovePage;
  final void Function(int index, PaperTemplate template) onChangeTemplate;
  final ValueChanged<int> onToggleOrientation;
  final ValueChanged<int> onToggleBookmark;

  @override
  State<_PageThumbnailsSheetContent> createState() =>
      _PageThumbnailsSheetContentState();
}

class _PageThumbnailsSheetContentState
    extends State<_PageThumbnailsSheetContent> {
  bool _selectMode = false;
  final Set<String> _selectedIds = <String>{};

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    final textTheme = Theme.of(context).textTheme;
    final notebook = widget.notebook;
    final canBatchDelete =
        widget.onDeletePages != null && notebook.pages.length > 1;
    final maxDeletable = notebook.pages.length - 1;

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
                if (canBatchDelete)
                  TextButton(
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      setState(() {
                        _selectMode = !_selectMode;
                        if (!_selectMode) _selectedIds.clear();
                      });
                    },
                    child: Text(
                      _selectMode ? 'Listo' : 'Editar',
                      style: textTheme.labelLarge?.copyWith(color: k.accentInk),
                    ),
                  ),
                if (!_selectMode)
                  FilledButton.icon(
                    onPressed: () {
                      Navigator.of(context).pop();
                      widget.onInsertBlankPage(notebook.pages.length - 1);
                    },
                    icon: const Icon(CupertinoIcons.add, size: 16),
                    label: const Text('Nueva hoja'),
                  ),
              ],
            ),
          ),
          if (_selectMode)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: k.accentSoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      '${_selectedIds.length} seleccionada(s)',
                      style: textTheme.labelLarge?.copyWith(color: k.accentInk),
                    ),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: k.danger,
                      ),
                      onPressed: _selectedIds.isEmpty
                          ? null
                          : () {
                              final chosen = Set<String>.from(_selectedIds);
                              Navigator.of(context).pop();
                              widget.onDeletePages!(chosen);
                            },
                      icon: const Icon(CupertinoIcons.trash, size: 15),
                      label: Text('Eliminar (${_selectedIds.length})'),
                    ),
                  ],
                ),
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
                final isActive = idx == widget.activePageIndex;
                final isSelected = _selectedIds.contains(page.id);
                return Container(
                  decoration: BoxDecoration(
                    color: k.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isSelected
                          ? k.danger
                          : (isActive ? k.accent : k.borderSubtle),
                      width: (isSelected || isActive) ? 2 : 1,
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
                            if (_selectMode) {
                              setState(() {
                                if (isSelected) {
                                  _selectedIds.remove(page.id);
                                } else if (_selectedIds.length < maxDeletable) {
                                  _selectedIds.add(page.id);
                                }
                              });
                              return;
                            }
                            Navigator.of(ctx).pop();
                            widget.onJumpToPage(idx);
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
                                    if (_selectMode)
                                      Icon(
                                        isSelected
                                            ? CupertinoIcons
                                                .checkmark_circle_fill
                                            : CupertinoIcons.circle,
                                        size: 20,
                                        color:
                                            isSelected ? k.danger : k.inkMuted,
                                      )
                                    else
                                      GestureDetector(
                                        onTap: () {
                                          HapticFeedback.selectionClick();
                                          Navigator.of(ctx).pop();
                                          widget.onToggleBookmark(idx);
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
                      if (!_selectMode) ...[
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
                                    widget.onMovePage(idx, idx - 1);
                                  },
                                )
                              else
                                const SizedBox(width: 28),
                              _MiniAction(
                                icon: CupertinoIcons.add_circled,
                                tooltip: 'Insertar hoja después',
                                onTap: () {
                                  Navigator.of(ctx).pop();
                                  widget.onInsertBlankPage(idx);
                                },
                              ),
                              _MiniAction(
                                icon: CupertinoIcons.doc_on_doc,
                                tooltip: 'Duplicar',
                                onTap: () {
                                  Navigator.of(ctx).pop();
                                  widget.onDuplicatePage(idx);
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
                                    widget.onToggleOrientation(idx);
                                  } else if (action == 'pdf') {
                                    widget.onInsertPdfPages(idx);
                                  } else if (action == 'delete') {
                                    widget.onDeletePage(idx);
                                  } else if (action.startsWith('tpl:')) {
                                    widget.onChangeTemplate(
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
                                    widget.onMovePage(idx, idx + 1);
                                  },
                                )
                              else
                                const SizedBox(width: 28),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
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
