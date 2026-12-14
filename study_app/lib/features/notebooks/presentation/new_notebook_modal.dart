import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/appearance_prefs.dart';
import '../../../core/theme/kandly_theme.dart';
import '../../../core/widgets/user_tag_dialog.dart';
import '../domain/notebook_models.dart';

class NewNotebookDraft {
  const NewNotebookDraft({
    required this.title,
    required this.subjectArea,
    required this.language,
    required this.coverColor,
    required this.coverStyle,
    required this.template,
    required this.orientation,
    this.folderId,
    this.folderName = '',
    this.includeInFlashcards = true,
  });

  final String title;
  final String subjectArea;
  final String language;
  final String coverColor;
  final NotebookCoverStyle coverStyle;
  final PaperTemplate template;
  final PageOrientation orientation;
  final String? folderId;
  final String folderName;
  final bool includeInFlashcards;
}

const List<String> kEditorialCoverPalette = [
  '#E07A5F',
  '#F2A679',
  '#81B29A',
  '#6B9AC4',
  '#9D8DF1',
  '#E5989B',
  '#E9C46A',
  '#4EA8DE',
  '#3D5A80',
  '#B56576',
  '#6D6875',
  '#52796F',
  '#D4A373',
  '#2563EB',
  '#E65C00',
  '#334155',
];

Color parseHexColor(String hex, {Color fallback = const Color(0xFFE65C00)}) {
  final clean = hex.replaceFirst('#', '').trim();
  if (clean.length == 6) {
    final v = int.tryParse('FF$clean', radix: 16);
    if (v != null) return Color(v);
  }
  if (clean.length == 8) {
    final v = int.tryParse(clean, radix: 16);
    if (v != null) return Color(v);
  }
  return fallback;
}

/// CollaNote-inspired visual New Notebook modal with Pencil-friendly title bar,
/// 16-color strip, `Papel | Plantillas | Portada` visual thumbnail picker, and `+ Crear` CTA.
Future<NewNotebookDraft?> showNewNotebookModal(
  BuildContext context, {
  required List<NotebookFolder> folders,
  String? initialFolderId,
  String initialSubject = '',
}) {
  return showDialog<NewNotebookDraft>(
    context: context,
    builder: (ctx) => _NewNotebookModalDialog(
      folders: folders,
      initialFolderId: initialFolderId,
      initialSubject: initialSubject,
    ),
  );
}

class _NewNotebookModalDialog extends ConsumerStatefulWidget {
  const _NewNotebookModalDialog({
    required this.folders,
    required this.initialFolderId,
    required this.initialSubject,
  });

  final List<NotebookFolder> folders;
  final String? initialFolderId;
  final String initialSubject;

  @override
  ConsumerState<_NewNotebookModalDialog> createState() =>
      _NewNotebookModalDialogState();
}

class _NewNotebookModalDialogState
    extends ConsumerState<_NewNotebookModalDialog> {
  late final TextEditingController _titleCtrl;
  int _activeTab = 0; // 0 = Papel, 1 = Plantillas, 2 = Portada
  late String _subject;
  String _language = 'es';
  String _coverColor = '#E07A5F';
  NotebookCoverStyle _coverStyle = NotebookCoverStyle.classic;
  PaperTemplate _template = PaperTemplate.dotGrid;
  PageOrientation _orientation = PageOrientation.portrait;
  String? _folderId;
  bool _includeInFlashcards = true;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    final stamp =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    _titleCtrl = TextEditingController(text: 'Nueva Nota $stamp');
    _subject = (widget.initialSubject == 'all' ||
            widget.initialSubject == 'interdisciplinary')
        ? ''
        : widget.initialSubject;
    _folderId = widget.initialFolderId;
    if (_folderId != null) {
      final f = widget.folders.where((e) => e.id == _folderId).firstOrNull;
      if (f != null) {
        _subject = f.subjectArea;
        _coverColor = f.coverColor;
      }
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    final title = _titleCtrl.text.trim();
    if (title.isEmpty) return;
    HapticFeedback.lightImpact();
    final folder = widget.folders.where((f) => f.id == _folderId).firstOrNull;
    Navigator.of(context).pop(
      NewNotebookDraft(
        title: title,
        subjectArea: _subject,
        language: _language,
        coverColor: _coverColor,
        coverStyle: _coverStyle,
        template: _template,
        orientation: _orientation,
        folderId: folder?.id,
        folderName: folder?.name ?? '',
        includeInFlashcards: _includeInFlashcards,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    final textTheme = Theme.of(context).textTheme;
    final selectedAccent = parseHexColor(_coverColor, fallback: k.accent);

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      backgroundColor: k.surfaceRaised,
      shape: ContinuousRectangleBorder(
        borderRadius: BorderRadius.circular(36),
        side: BorderSide(color: k.borderSubtle),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680, maxHeight: 620),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Pencil-friendly title input header
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: k.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: k.borderSubtle),
                ),
                child: Row(
                  children: [
                    Icon(
                      CupertinoIcons.pencil,
                      size: 18,
                      color: selectedAccent,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _titleCtrl,
                        style: textTheme.titleLarge,
                        decoration: const InputDecoration(
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          filled: false,
                          hintText: 'Escribe el título con Apple Pencil o teclado…',
                          contentPadding: EdgeInsets.symmetric(vertical: 8),
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Limpiar título',
                      onPressed: () => _titleCtrl.clear(),
                      icon: Icon(
                        CupertinoIcons.xmark_circle_fill,
                        size: 18,
                        color: k.inkMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // 16-color quick swatch strip (CollaNote-inspired)
              SizedBox(
                height: 36,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: kEditorialCoverPalette.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (_, idx) {
                    final hex = kEditorialCoverPalette[idx];
                    final col = parseHexColor(hex);
                    final sel = hex.toLowerCase() == _coverColor.toLowerCase();
                    return GestureDetector(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() => _coverColor = hex);
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 140),
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: col,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: sel ? k.inkPrimary : k.surfaceRaised,
                            width: sel ? 2.8 : 1.5,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 14),

              // 3-tab segmented switcher: Papel | Plantillas | Portada
              Center(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: k.surfaceSunken,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _ModalTabPill(
                          icon: CupertinoIcons.doc_text,
                          label: 'Papel',
                          selected: _activeTab == 0,
                          onTap: () => setState(() => _activeTab = 0),
                        ),
                        _ModalTabPill(
                          icon: CupertinoIcons.square_grid_2x2,
                          label: 'Plantillas',
                          selected: _activeTab == 1,
                          onTap: () => setState(() => _activeTab = 1),
                        ),
                        _ModalTabPill(
                          icon: CupertinoIcons.book,
                          label: 'Portada',
                          selected: _activeTab == 2,
                          onTap: () => setState(() => _activeTab = 2),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Tab body
              Expanded(
                child: SingleChildScrollView(
                  child: switch (_activeTab) {
                    0 => _buildPaperGrid(k, textTheme, selectedAccent),
                    1 => _buildPresetsAndOrgTab(k, textTheme),
                    _ => _buildCoverGalleryTab(k, textTheme, selectedAccent),
                  },
                ),
              ),

              const SizedBox(height: 14),
              Wrap(
                alignment: WrapAlignment.end,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 10,
                runSpacing: 8,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cancelar'),
                  ),
                  FilledButton.icon(
                    onPressed: _submit,
                    icon: const Icon(CupertinoIcons.add, size: 17),
                    label: const Text('Crear cuaderno'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPaperGrid(
    KandlyTheme k,
    TextTheme textTheme,
    Color selectedAccent,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          children: [
            ChoiceChip(
              label: const Text('Vertical (Carta 8.5×11")'),
              selected: _orientation == PageOrientation.portrait,
              onSelected: (_) =>
                  setState(() => _orientation = PageOrientation.portrait),
            ),
            ChoiceChip(
              label: const Text('Horizontal (11×8.5")'),
              selected: _orientation == PageOrientation.landscape,
              onSelected: (_) =>
                  setState(() => _orientation = PageOrientation.landscape),
            ),
          ],
        ),
        const SizedBox(height: 12),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: PaperTemplate.values.length,
          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 150,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 0.78,
          ),
          itemBuilder: (_, idx) {
            final tpl = PaperTemplate.values[idx];
            return GestureDetector(
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() => _template = tpl);
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 140),
                decoration: BoxDecoration(
                  color: k.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: _template == tpl ? selectedAccent : k.borderSubtle,
                    width: _template == tpl ? 2.2 : 1.0,
                  ),
                ),
                child: Column(
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(12),
                        ),
                        child: CustomPaint(
                          size: Size.infinite,
                          painter: _PaperThumbPainter(
                            template: tpl,
                            theme: k,
                            accent: selectedAccent,
                          ),
                        ),
                      ),
                    ),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: _template == tpl
                            ? selectedAccent.withValues(alpha: 0.14)
                            : k.surfaceSecondary,
                        borderRadius: const BorderRadius.vertical(
                          bottom: Radius.circular(12),
                        ),
                      ),
                      child: Text(
                        tpl.label,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.labelSmall?.copyWith(
                          color: _template == tpl
                              ? selectedAccent
                              : k.inkPrimary,
                          fontWeight: _template == tpl
                              ? FontWeight.w700
                              : FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildPresetsAndOrgTab(KandlyTheme k, TextTheme textTheme) {
    final userTags = ref.watch(userTagsProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Plantillas rápidas', style: textTheme.labelMedium),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ActionChip(
              avatar: const Icon(CupertinoIcons.book, size: 15),
              label: const Text('Apuntes Cornell'),
              onPressed: () => setState(() {
                _template = PaperTemplate.cornell;
                _orientation = PageOrientation.portrait;
              }),
            ),
            ActionChip(
              avatar: const Icon(CupertinoIcons.graph_square, size: 15),
              label: const Text('Gráficas / Ejes'),
              onPressed: () => setState(() {
                _template = PaperTemplate.axes;
              }),
            ),
            ActionChip(
              avatar: const Icon(CupertinoIcons.grid, size: 15),
              label: const Text('Cuadrícula fina'),
              onPressed: () => setState(() {
                _template = PaperTemplate.gridFine;
              }),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text('Carpeta', style: textTheme.labelMedium),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ChoiceChip(
              label: const Text('Sin carpeta'),
              selected: _folderId == null,
              onSelected: (_) => setState(() => _folderId = null),
            ),
            for (final f in widget.folders)
              ChoiceChip(
                label: Text(f.name),
                selected: _folderId == f.id,
                onSelected: (_) => setState(() {
                  _folderId = f.id;
                  if (f.subjectArea.isNotEmpty) {
                    _subject = f.subjectArea;
                  }
                }),
              ),
          ],
        ),
        const SizedBox(height: 14),
        Text('Etiqueta (opcional)', style: textTheme.labelMedium),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ChoiceChip(
              label: const Text('Sin etiqueta'),
              selected: _subject.trim().isEmpty,
              onSelected: (_) => setState(() => _subject = ''),
            ),
            for (final tag in userTags)
              ChoiceChip(
                avatar: Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: parseUserTagColor(tag.colorHex),
                    shape: BoxShape.circle,
                  ),
                ),
                label: Text(tag.name),
                selected: _subject == tag.id ||
                    _subject.toLowerCase() == tag.name.toLowerCase(),
                onSelected: (_) => setState(() => _subject = tag.id),
              ),
            ActionChip(
              avatar: const Icon(CupertinoIcons.add, size: 14),
              label: const Text('Nueva etiqueta'),
              onPressed: () async {
                final created = await showCreateUserTagDialog(context, ref);
                if (created != null && mounted) {
                  setState(() => _subject = created.id);
                }
              },
            ),
          ],
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 12,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          alignment: WrapAlignment.spaceBetween,
          children: [
            Wrap(
              spacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('Español'),
                  selected: _language == 'es',
                  onSelected: (_) => setState(() => _language = 'es'),
                ),
                ChoiceChip(
                  label: const Text('English'),
                  selected: _language == 'en',
                  onSelected: (_) => setState(() => _language = 'en'),
                ),
              ],
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    'Incluir en Flashcards',
                    style: textTheme.bodySmall,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 6),
                Switch(
                  value: _includeInFlashcards,
                  onChanged: (v) => setState(() => _includeInFlashcards = v),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildCoverGalleryTab(
    KandlyTheme k,
    TextTheme textTheme,
    Color selectedAccent,
  ) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: NotebookCoverStyle.values.length,
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 150,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 0.72,
      ),
      itemBuilder: (_, idx) {
        final style = NotebookCoverStyle.values[idx];
        return GestureDetector(
          onTap: () {
            HapticFeedback.selectionClick();
            setState(() => _coverStyle = style);
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: _coverStyle == style ? k.inkPrimary : k.borderSubtle,
                width: _coverStyle == style ? 2.4 : 1.0,
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Column(
                children: [
                  Expanded(
                    child: NotebookCoverArt(
                      color: selectedAccent,
                      style: style,
                      title: _titleCtrl.text.trim().isEmpty
                          ? 'Kandly'
                          : _titleCtrl.text.trim(),
                    ),
                  ),
                  Container(
                    width: double.infinity,
                    color: k.surfaceSecondary,
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: Text(
                      style.label,
                      textAlign: TextAlign.center,
                      style: textTheme.labelSmall?.copyWith(
                        fontWeight: _coverStyle == style
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ModalTabPill extends StatelessWidget {
  const _ModalTabPill({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? k.surfaceRaised : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 14,
              color: selected ? k.accentInk : k.inkSecondary,
            ),
            const SizedBox(width: 4),
            Text(
              label,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: selected ? k.inkPrimary : k.inkSecondary,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Atelier Editorial de Autor notebook cover artwork:
/// tactile stitched cloth spine, bound cream page edge, Fraunces bookplate title,
/// and optional live page-1 stroke miniature preview.
class NotebookCoverArt extends StatelessWidget {
  const NotebookCoverArt({
    super.key,
    required this.color,
    required this.style,
    required this.title,
    this.subjectLabel,
    this.previewStrokes = const [],
    this.previewPageWidth = kLetterPortraitWidth,
    this.previewPageHeight = kLetterPortraitHeight,
  });

  final Color color;
  final NotebookCoverStyle style;
  final String title;
  final String? subjectLabel;
  final List<InkStroke> previewStrokes;
  final double previewPageWidth;
  final double previewPageHeight;

  @override
  Widget build(BuildContext context) {
    final lightTint = Color.lerp(color, Colors.white, 0.18)!;
    final darkTint = Color.lerp(color, Colors.black, 0.28)!;
    final spineColor = Color.lerp(color, Colors.black, 0.34)!;
    final hasPreview = previewStrokes.isNotEmpty;

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: switch (style) {
            NotebookCoverStyle.minimal => [lightTint, color],
            NotebookCoverStyle.editorial => [darkTint, color],
            NotebookCoverStyle.geometric => [color, darkTint],
            NotebookCoverStyle.classic => [color, Color.lerp(color, darkTint, 0.35)!],
          },
        ),
      ),
      child: Stack(
        children: [
          // Tactile stitched cloth binding spine on left
          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            width: 15,
            child: CustomPaint(
              painter: _StitchedSpinePainter(spineColor: spineColor),
            ),
          ),

          // Subtle stacked cream paper-edge strips on right
          Positioned(
            right: 0,
            top: 4,
            bottom: 4,
            width: 4,
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFFF7F2E7).withValues(alpha: 0.78),
                border: Border(
                  left: BorderSide(
                    color: Colors.black.withValues(alpha: 0.14),
                    width: 0.6,
                  ),
                ),
              ),
            ),
          ),

          // Subtle geometric motifs for geometric style
          if (style == NotebookCoverStyle.geometric) ...[
            Positioned(
              right: -18,
              top: -18,
              child: Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.22),
                    width: 1.2,
                  ),
                ),
              ),
            ),
            Positioned(
              right: 14,
              bottom: 14,
              child: Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.2),
                    width: 1.0,
                  ),
                ),
              ),
            ),
          ],

          // Atelier bookplate title + live Page-1 stroke preview inset
          Positioned.fill(
            left: 22,
            right: 12,
            top: 12,
            bottom: 12,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Ivory linen bookplate with Fraunces title
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFDF9F1).withValues(alpha: 0.94),
                    borderRadius: BorderRadius.circular(5),
                    border: Border.all(
                      color: const Color(0xFF1A1816).withValues(alpha: 0.12),
                      width: 0.8,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.12),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (subjectLabel != null && subjectLabel!.isNotEmpty) ...[
                        Text(
                          subjectLabel!.toUpperCase(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: AppTheme.fontBody,
                            fontSize: 7.5,
                            letterSpacing: 0.9,
                            fontWeight: FontWeight.w700,
                            color: color.withValues(alpha: 0.85),
                          ),
                        ),
                        const SizedBox(height: 2),
                      ],
                      Text(
                        title,
                        maxLines: hasPreview ? 2 : 3,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: AppTheme.fontDisplay,
                          fontSize: 12,
                          height: 1.18,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF1A1816),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),

                // Live Page-1 miniature preview when notebook has strokes,
                // or subtle Atelier stationery emblem when blank
                Expanded(
                  child: hasPreview
                      ? Container(
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFFDF8).withValues(alpha: 0.92),
                            borderRadius: BorderRadius.circular(5),
                            border: Border.all(
                              color: Colors.black.withValues(alpha: 0.1),
                              width: 0.7,
                            ),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(4.5),
                            child: CustomPaint(
                              painter: _CoverMiniPagePainter(
                                strokes: previewStrokes,
                                pageWidth: previewPageWidth,
                                pageHeight: previewPageHeight,
                              ),
                            ),
                          ),
                        )
                      : Align(
                          alignment: Alignment.bottomRight,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              'KANDLY',
                              style: TextStyle(
                                fontFamily: AppTheme.fontDisplay,
                                fontSize: 8,
                                letterSpacing: 1.4,
                                color: Colors.white.withValues(alpha: 0.85),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StitchedSpinePainter extends CustomPainter {
  const _StitchedSpinePainter({required this.spineColor});

  final Color spineColor;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = spineColor);

    // Subtle recessed gutter highlight & shadow
    canvas.drawLine(
      Offset(size.width - 1.5, 0),
      Offset(size.width - 1.5, size.height),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.25)
        ..strokeWidth = 1.0,
    );
    canvas.drawLine(
      Offset(size.width - 0.5, 0),
      Offset(size.width - 0.5, size.height),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.18)
        ..strokeWidth = 0.8,
    );

    // Japanese saddle-stitch thread ticks along the spine
    final stitchPaint = Paint()
      ..color = const Color(0xFFFDF8EE).withValues(alpha: 0.42)
      ..strokeWidth = 1.0
      ..strokeCap = StrokeCap.round;
    const x = 7.0;
    for (double y = 10.0; y < size.height - 8.0; y += 11.0) {
      canvas.drawLine(Offset(x, y), Offset(x, y + 4.5), stitchPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _StitchedSpinePainter oldDelegate) =>
      oldDelegate.spineColor != spineColor;
}

class _CoverMiniPagePainter extends CustomPainter {
  const _CoverMiniPagePainter({
    required this.strokes,
    required this.pageWidth,
    required this.pageHeight,
  });

  final List<InkStroke> strokes;
  final double pageWidth;
  final double pageHeight;

  @override
  void paint(Canvas canvas, Size size) {
    if (strokes.isEmpty || pageWidth <= 0 || pageHeight <= 0) return;
    // Faint stationery dot hint
    final sx = size.width / pageWidth;
    final sy = size.height / pageHeight;
    final scale = sx < sy ? sx : sy;
    final ox = (size.width - pageWidth * scale) * 0.5;
    final oy = (size.height - pageHeight * scale) * 0.5;

    final maxStrokes = strokes.length > 160 ? 160 : strokes.length;
    for (var si = 0; si < maxStrokes; si++) {
      final s = strokes[si];
      if (s.points.length < 2) continue;
      final path = Path()
        ..moveTo(ox + s.points.first.x * scale, oy + s.points.first.y * scale);
      final step = s.points.length > 40 ? 2 : 1;
      for (var i = step; i < s.points.length; i += step) {
        path.lineTo(ox + s.points[i].x * scale, oy + s.points[i].y * scale);
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = s.color.withValues(alpha: s.isHighlighter ? 0.25 : 0.82)
          ..style = PaintingStyle.stroke
          ..strokeWidth = (s.baseWidth * scale).clamp(0.7, 3.0)
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CoverMiniPagePainter oldDelegate) =>
      !identical(oldDelegate.strokes, strokes);
}

class _PaperThumbPainter extends CustomPainter {
  const _PaperThumbPainter({
    required this.template,
    required this.theme,
    required this.accent,
  });

  final PaperTemplate template;
  final KandlyTheme theme;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = theme.surfaceRaised);
    final linePaint = Paint()
      ..color = theme.borderStrong.withValues(alpha: 0.35)
      ..strokeWidth = 0.7;

    switch (template) {
      case PaperTemplate.blank:
        return;
      case PaperTemplate.gridFine:
      case PaperTemplate.gridMedium:
        final step = template == PaperTemplate.gridFine ? 8.0 : 14.0;
        for (double x = step; x < size.width; x += step) {
          canvas.drawLine(Offset(x, 0), Offset(x, size.height), linePaint);
        }
        for (double y = step; y < size.height; y += step) {
          canvas.drawLine(Offset(0, y), Offset(size.width, y), linePaint);
        }
      case PaperTemplate.dotGrid:
        const step = 11.0;
        final dot = Paint()..color = theme.borderStrong.withValues(alpha: 0.55);
        for (double y = step; y < size.height; y += step) {
          for (double x = step; x < size.width; x += step) {
            canvas.drawCircle(Offset(x, y), 0.9, dot);
          }
        }
      case PaperTemplate.ruled:
        for (double y = 14; y < size.height - 6; y += 10) {
          canvas.drawLine(Offset(8, y), Offset(size.width - 8, y), linePaint);
        }
      case PaperTemplate.cornell:
        final rule = Paint()
          ..color = accent.withValues(alpha: 0.65)
          ..strokeWidth = 1.0;
        canvas.drawLine(Offset(0, 16), Offset(size.width, 16), rule);
        canvas.drawLine(
          Offset(size.width * 0.28, 16),
          Offset(size.width * 0.28, size.height - 18),
          rule,
        );
        canvas.drawLine(
          Offset(0, size.height - 18),
          Offset(size.width, size.height - 18),
          rule,
        );
      case PaperTemplate.axes:
        final axis = Paint()
          ..color = accent.withValues(alpha: 0.8)
          ..strokeWidth = 1.1;
        canvas.drawLine(
          Offset(8, size.height * 0.5),
          Offset(size.width - 8, size.height * 0.5),
          axis,
        );
        canvas.drawLine(
          Offset(size.width * 0.5, 8),
          Offset(size.width * 0.5, size.height - 8),
          axis,
        );
    }
  }

  @override
  bool shouldRepaint(covariant _PaperThumbPainter oldDelegate) =>
      oldDelegate.template != template || oldDelegate.accent != accent;
}
