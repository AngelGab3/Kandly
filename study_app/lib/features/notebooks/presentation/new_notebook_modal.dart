import 'dart:math' as math;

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
  '#F4C2CC', // Rosa rubor
  '#CFA0AE', // Malva empolvado
  '#F3B79F', // Durazno crema
  '#F4DCA2', // Vainilla mantequilla
  '#AED4BE', // Matcha salvia
  '#A7CBE8', // Cielo algodón
  '#C6B7EE', // Lavanda suave
  '#E5D2BE', // Lino cálido
  '#F7D7DF', // Pétalo claro
  '#A9D5D8', // Niebla agua
  '#DFAD7F', // Caramelo latte
  '#7A9CC6', // Azul denim
  '#E07A5F', // Terracota
  '#74A592', // Eucalipto
  '#9D85A8', // Ciruela suave
  '#545E6E', // Pizarra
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

/// Matte hardbound Etsy Student Digital Notebook cover artwork:
/// smooth tonal pastel cover, debossed left book spine, whisper-thin page edge,
/// 4 distinct cover layouts (Clásica, Cuadros, Broche, Minimal), and optional page-1 preview.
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
    final hasPreview = previewStrokes.isNotEmpty;
    final baseColor = switch (style) {
      NotebookCoverStyle.editorial => Color.lerp(color, const Color(0xFFFFFCFA), 0.72)!,
      _ => Color.lerp(color, const Color(0xFFFFF8F9), 0.08)!,
    };
    final checkerLight = Color.lerp(color, const Color(0xFFFFFCFA), 0.48)!;
    final accentDeep = Color.lerp(color, const Color(0xFF3E2E32), 0.36)!;
    final claspColor = Color.lerp(color, const Color(0xFF3E2E32), 0.14)!;

    return ClipRect(
      child: ColoredBox(
        color: baseColor,
      child: Stack(
        children: [
          // Wavy pastel checkerboard background for `Cuadros`
          if (style == NotebookCoverStyle.geometric)
            Positioned.fill(
              child: CustomPaint(
                painter: _WavyCheckerboardPainter(
                  primary: color,
                  secondary: checkerLight,
                ),
              ),
            ),

          // Hardbound left vertical spine with subtle debossed hinge crease
          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            width: 12,
            child: CustomPaint(
              painter: _HardboundSpinePainter(baseColor: baseColor),
            ),
          ),

          // Whisper-thin cream page edge on the right
          Positioned(
            right: 0,
            top: 2,
            bottom: 2,
            width: 3,
            child: ColoredBox(
              color: const Color(0xFFFFFDF9).withValues(alpha: 0.9),
            ),
          ),

          // Right-edge rounded clasp strap wrapping onto front cover for `Broche`
          if (style == NotebookCoverStyle.minimal)
            Positioned(
              right: 0,
              top: 0,
              bottom: 0,
              child: Align(
                alignment: Alignment.centerRight,
                child: Container(
                  width: 24,
                  height: 22,
                  decoration: BoxDecoration(
                    color: claspColor,
                    borderRadius: const BorderRadius.horizontal(
                      left: Radius.circular(11),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.12),
                        blurRadius: 4,
                        offset: const Offset(-1, 1.5),
                      ),
                    ],
                  ),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Container(
                      width: 5,
                      height: 5,
                      margin: const EdgeInsets.only(left: 7),
                      decoration: const BoxDecoration(
                        color: Color(0xFFFFF8D6),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ),
              ),
            ),

          // Clean white label plaque + optional Page-1 preview
          Positioned.fill(
            left: 19,
            right: style == NotebookCoverStyle.minimal ? 18 : 11,
            top: 14,
            bottom: 12,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!hasPreview) const Spacer(flex: 1),
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    if (style == NotebookCoverStyle.minimal)
                      CustomPaint(
                        painter: _ScallopedPlaquePainter(
                          borderColor: accentDeep.withValues(alpha: 0.16),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 10,
                          ),
                          child: _CoverPlaqueContent(
                            title: title,
                            subjectLabel: subjectLabel,
                            accentDeep: accentDeep,
                            showRule: false,
                            maxLines: hasPreview ? 2 : 3,
                            microLabel: null,
                          ),
                        ),
                      )
                    else
                      Container(
                        width: double.infinity,
                        padding: EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: style == NotebookCoverStyle.editorial ? 11 : 8,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.96),
                          borderRadius: BorderRadius.circular(
                            style == NotebookCoverStyle.classic ? 4 : 8,
                          ),
                          border: Border.all(
                            color: accentDeep.withValues(alpha: 0.14),
                            width: 0.9,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.05),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: _CoverPlaqueContent(
                          title: title,
                          subjectLabel: subjectLabel,
                          accentDeep: accentDeep,
                          showRule: style == NotebookCoverStyle.classic,
                          maxLines: hasPreview ? 2 : 3,
                          microLabel: style == NotebookCoverStyle.editorial
                              ? 'CUADERNO'
                              : (style == NotebookCoverStyle.geometric
                                  ? 'Notebook'
                                  : null),
                        ),
                      ),
                    if (style == NotebookCoverStyle.classic) ...[
                      const Positioned(
                        left: -7,
                        top: -7,
                        child: CustomPaint(
                          size: Size(14, 14),
                          painter: _SparkleMarkPainter(
                            color: Color(0xFFFDF0AD),
                          ),
                        ),
                      ),
                      Positioned(
                        right: -3,
                        bottom: -6,
                        child: Icon(
                          CupertinoIcons.heart_fill,
                          size: 10,
                          color: Color.lerp(color, const Color(0xFF9E5F6E), 0.35),
                        ),
                      ),
                    ],
                  ],
                ),
                if (hasPreview) ...[
                  const SizedBox(height: 8),
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFFDF9).withValues(alpha: 0.95),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: Colors.black.withValues(alpha: 0.07),
                          width: 0.8,
                        ),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(5),
                        child: CustomPaint(
                          painter: _CoverMiniPagePainter(
                            strokes: previewStrokes,
                            pageWidth: previewPageWidth,
                            pageHeight: previewPageHeight,
                          ),
                        ),
                      ),
                    ),
                  ),
                ] else
                  const Spacer(flex: 3),
              ],
            ),
          ),
        ],
      ),
    ),
    );
  }
}

class _CoverPlaqueContent extends StatelessWidget {
  const _CoverPlaqueContent({
    required this.title,
    required this.subjectLabel,
    required this.accentDeep,
    required this.showRule,
    required this.maxLines,
    required this.microLabel,
  });

  final String title;
  final String? subjectLabel;
  final Color accentDeep;
  final bool showRule;
  final int maxLines;
  final String? microLabel;

  @override
  Widget build(BuildContext context) {
    return Column(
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
              letterSpacing: 0.6,
              fontWeight: FontWeight.w700,
              color: accentDeep.withValues(alpha: 0.8),
            ),
          ),
          const SizedBox(height: 2),
        ],
        Text(
          title,
          maxLines: maxLines,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontFamily: AppTheme.fontDisplay,
            fontSize: 11.5,
            height: 1.18,
            fontWeight: FontWeight.w700,
            color: Color(0xFF2A2422),
          ),
        ),
        if (showRule) ...[
          const SizedBox(height: 5),
          Container(
            height: 0.9,
            color: accentDeep.withValues(alpha: 0.18),
          ),
        ],
        if (microLabel != null) ...[
          const SizedBox(height: 4),
          Text(
            microLabel!,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: AppTheme.fontBody,
              fontSize: 7.5,
              letterSpacing: 0.8,
              fontWeight: FontWeight.w600,
              color: accentDeep.withValues(alpha: 0.58),
            ),
          ),
        ],
      ],
    );
  }
}

class _HardboundSpinePainter extends CustomPainter {
  const _HardboundSpinePainter({required this.baseColor});

  final Color baseColor;

  @override
  void paint(Canvas canvas, Size size) {
    final spineTint = Color.lerp(baseColor, Colors.black, 0.05)!;
    canvas.drawRect(Offset.zero & size, Paint()..color = spineTint);

    // Subtle vertical debossed hinge crease
    canvas.drawLine(
      Offset(size.width - 1.5, 0),
      Offset(size.width - 1.5, size.height),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.12)
        ..strokeWidth = 1.0,
    );
    canvas.drawLine(
      Offset(size.width - 0.5, 0),
      Offset(size.width - 0.5, size.height),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.45)
        ..strokeWidth = 0.8,
    );
  }

  @override
  bool shouldRepaint(covariant _HardboundSpinePainter oldDelegate) =>
      oldDelegate.baseColor != baseColor;
}

class _WavyCheckerboardPainter extends CustomPainter {
  const _WavyCheckerboardPainter({
    required this.primary,
    required this.secondary,
  });

  final Color primary;
  final Color secondary;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, Paint()..color = secondary);
    const cols = 6;
    const rows = 8;
    final cw = size.width / cols;
    final ch = size.height / rows;
    final paint = Paint()..color = primary.withValues(alpha: 0.88);
    final linePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.35)
      ..strokeWidth = 0.6;

    double waveX(double x, double y) =>
        x + math.sin((y / size.height) * math.pi * 2.0) * 3.5;
    double waveY(double x, double y) =>
        y + math.cos((x / size.width) * math.pi * 2.0) * 2.5;

    for (var r = -1; r <= rows; r++) {
      for (var c = -1; c <= cols; c++) {
        if ((r + c).isEven) {
          final x0 = c * cw;
          final y0 = r * ch;
          final x1 = x0 + cw;
          final y1 = y0 + ch;
          final path = Path()
            ..moveTo(waveX(x0, y0), waveY(x0, y0))
            ..lineTo(waveX(x1, y0), waveY(x1, y0))
            ..lineTo(waveX(x1, y1), waveY(x1, y1))
            ..lineTo(waveX(x0, y1), waveY(x0, y1))
            ..close();
          canvas.drawPath(path, paint);
        }
      }
    }

    for (var c = 1; c < cols; c++) {
      final x = c * cw;
      final path = Path()..moveTo(waveX(x, 0), waveY(x, 0));
      for (double y = 8; y <= size.height; y += 8) {
        path.lineTo(waveX(x, y), waveY(x, y));
      }
      canvas.drawPath(path, linePaint..style = PaintingStyle.stroke);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _WavyCheckerboardPainter oldDelegate) =>
      oldDelegate.primary != primary || oldDelegate.secondary != secondary;
}

class _ScallopedPlaquePainter extends CustomPainter {
  const _ScallopedPlaquePainter({required this.borderColor});

  final Color borderColor;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(10),
    );
    canvas.drawRRect(rect, Paint()..color = Colors.white.withValues(alpha: 0.96));

    // Soft scalloped edge dots around perimeter
    final dotPaint = Paint()..color = Colors.white.withValues(alpha: 0.96);
    const r = 3.2;
    const step = 10.0;
    for (double x = 8; x < size.width - 6; x += step) {
      canvas.drawCircle(Offset(x, 0), r, dotPaint);
      canvas.drawCircle(Offset(x, size.height), r, dotPaint);
    }
    for (double y = 8; y < size.height - 6; y += step) {
      canvas.drawCircle(Offset(0, y), r, dotPaint);
      canvas.drawCircle(Offset(size.width, y), r, dotPaint);
    }

    canvas.drawRRect(
      rect.deflate(2.5),
      Paint()
        ..color = borderColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8,
    );
  }

  @override
  bool shouldRepaint(covariant _ScallopedPlaquePainter oldDelegate) =>
      oldDelegate.borderColor != borderColor;
}

class _SparkleMarkPainter extends CustomPainter {
  const _SparkleMarkPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final r = size.width / 2;
    final inner = r * 0.28;
    final path = Path()
      ..moveTo(cx, cy - r)
      ..quadraticBezierTo(cx + inner, cy - inner, cx + r, cy)
      ..quadraticBezierTo(cx + inner, cy + inner, cx, cy + r)
      ..quadraticBezierTo(cx - inner, cy + inner, cx - r, cy)
      ..quadraticBezierTo(cx - inner, cy - inner, cx, cy - r)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xFFD6B96D).withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.7,
    );
  }

  @override
  bool shouldRepaint(covariant _SparkleMarkPainter oldDelegate) =>
      oldDelegate.color != color;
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
