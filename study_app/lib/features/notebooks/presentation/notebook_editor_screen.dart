import 'dart:async';
import 'dart:convert';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/providers.dart';
import '../../../core/platform/device_input_defaults.dart';
import '../../../core/platform/file_picker_helper.dart';
import '../../../core/theme/kandly_theme.dart';
import '../../../core/widgets/kandly_glass_bar.dart';
import '../../../core/widgets/subject_dot.dart';
import '../data/lecture_audio_player.dart';
import '../data/notebook_repository.dart';
import '../domain/command_stack.dart';
import '../domain/geometry_engine.dart';
import '../domain/notebook_models.dart';
import 'cognitive_lasso_menu.dart';
import 'editorial_floating_toolbar.dart';
import 'page_canvas_view.dart';
import 'page_thumbnails_sheet.dart';
import 'time_machine_sheet.dart';

/// Computes the exact vertical scroll offset for [targetIndex] summing each preceding
/// page's actual US Letter height (portrait 1056 pt or landscape 816 pt) plus [separatorHeight].
double computePageScrollOffset(
  List<NotebookPage> pages,
  int targetIndex, {
  double separatorHeight = 24.0,
}) {
  if (pages.isEmpty || targetIndex <= 0) return 0.0;
  final end = targetIndex.clamp(0, pages.length);
  var offset = 0.0;
  for (var i = 0; i < end; i++) {
    offset += pages[i].height + separatorHeight;
  }
  return offset;
}

/// Full Kandly Studio US Letter Notebook Editor:
/// - Continuous vertical scroll of US Letter pages inside smooth 2-finger pinch-zoom/pan
/// - Strict Apple Pencil palm rejection (stylusOnly)
/// - Full floating editorial toolbar + Cognitive Lasso + Lecture Audio Sync + Git Time Machine
class NotebookEditorScreen extends ConsumerStatefulWidget {
  const NotebookEditorScreen({
    super.key,
    required this.notebookId,
    this.initialPageIndex,
    this.focusBbox,
  });

  final String notebookId;
  final int? initialPageIndex;
  final AnchorBBox? focusBbox;

  @override
  ConsumerState<NotebookEditorScreen> createState() =>
      _NotebookEditorScreenState();
}

class _NotebookEditorScreenState extends ConsumerState<NotebookEditorScreen> {
  final _scrollController = ScrollController();
  final _transformController = TransformationController();
  final Map<String, GlobalKey<PageCanvasViewState>> _pageKeys = {};
  final Map<String, PageCommandStack> _commandStacks = {};
  final Map<String, Uint8List> _pdfPageCache = {};

  StudioNotebook? _notebook;
  List<PageAnchorMarker> _anchors = const [];
  bool _loading = true;
  bool _cognitiveBusy = false;

  int _activePageIndex = 0;
  AnchorBBox? _highlightBbox;

  // Tool & Ink state
  CanvasToolMode _toolMode = CanvasToolMode.fountainPen;
  Color _inkColor = const Color(0xFF1A1816);
  double _strokeWidth = 2.8;
  final List<Color> _favoriteColors = [
    const Color(0xFF1A1816),
    const Color(0xFF1B365D),
    const Color(0xFFE65C00),
    const Color(0xFF1F6B48),
    const Color(0xFFF2C94C),
  ];
  bool _stylusOnly = false;
  bool _didInitDeviceDefault = false;
  bool _highlighterStraightLine = false;
  bool _eraserHighlighterOnly = false;
  RulerOverlayState _ruler = const RulerOverlayState();

  // Lasso selection & clipboard
  String? _selectionPageId;
  Set<String> _selectedStrokeIds = const {};
  Set<String> _selectedObjectIds = const {};
  Rect? _selectionBbox;
  List<InkStroke> _clipboardStrokes = const [];
  List<CanvasObject> _clipboardObjects = const [];

  // Lecture Audio Sync state
  late final LectureAudioPlayer _audioPlayer;
  StreamSubscription<int>? _audioPosSub;
  bool _isRecordingAudio = false;
  Timer? _recordTicker;
  int _recordingElapsedMs = 0;
  int? _audioPlaybackMs;
  bool _isAudioPlaying = false;
  bool _hasLoadedAudio = false;
  String? _loadedAudioPageId;

  int _idSeq = 0;
  String _uid(String prefix) =>
      '${prefix}_${DateTime.now().microsecondsSinceEpoch}_${_idSeq++}';

  @override
  void initState() {
    super.initState();
    _highlightBbox = widget.focusBbox;
    _audioPlayer = LectureAudioPlayer.create();
    _audioPosSub = _audioPlayer.positionMsStream.listen((ms) {
      if (mounted) {
        setState(() {
          _audioPlaybackMs = ms;
          _isAudioPlaying = _audioPlayer.isPlaying;
        });
      }
    });
    _scrollController.addListener(_onScrollChanged);
    _loadNotebook();
  }

  void _onScrollChanged() {
    final nb = _notebook;
    if (nb == null || nb.pages.isEmpty || !_scrollController.hasClients) return;
    final offset = _scrollController.offset;
    var acc = 18.0;
    var resolved = 0;
    for (var i = 0; i < nb.pages.length; i++) {
      final h = nb.pages[i].height + 24.0;
      if (offset + 220.0 < acc + h) {
        resolved = i;
        break;
      }
      acc += h;
      resolved = i;
    }
    if (resolved != _activePageIndex && mounted) {
      setState(() => _activePageIndex = resolved);
      final nextPage = nb.pages[resolved];
      if (_pageHasSavedAudio(nextPage)) {
        _ensureAudioLoadedForPage(nextPage);
      }
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_didInitDeviceDefault) {
      _didInitDeviceDefault = true;
      _stylusOnly = shouldDefaultToPencil(context);
    }
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScrollChanged);
    _recordTicker?.cancel();
    _audioPosSub?.cancel();
    _audioPlayer.dispose();
    _scrollController.dispose();
    _transformController.dispose();
    super.dispose();
  }

  Future<void> _loadNotebook() async {
    setState(() => _loading = true);
    final repo = ref.read(notebookRepositoryProvider);
    final doc = await repo.loadNotebook(widget.notebookId);
    final anchors = await repo.fetchNotebookAnchors(widget.notebookId);
    if (!mounted) return;
    setState(() {
      _notebook = doc;
      _anchors = anchors;
      _loading = false;
      if (doc != null && doc.pages.isNotEmpty) {
        _activePageIndex = (widget.initialPageIndex ?? 0).clamp(
          0,
          doc.pages.length - 1,
        );
      }
    });
    if (doc != null) {
      _preloadPdfBackgrounds(doc);
      if (doc.pages.isNotEmpty) {
        final active = doc.pages[_activePageIndex.clamp(0, doc.pages.length - 1)];
        if (_pageHasSavedAudio(active)) {
          _ensureAudioLoadedForPage(active);
        }
      }
      if (widget.initialPageIndex != null && widget.initialPageIndex! > 0) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _jumpToPage(_activePageIndex);
        });
      }
    }
  }

  Future<void> _preloadPdfBackgrounds(StudioNotebook doc) async {
    final repo = ref.read(notebookRepositoryProvider);
    for (final p in doc.pages) {
      if (p.pdfAssetPath != null &&
          p.pdfPageIndex != null &&
          !_pdfPageCache.containsKey(p.id)) {
        final bytes = await repo.fetchPdfPageBackgroundForPage(p);
        if (bytes != null && mounted) {
          setState(() => _pdfPageCache[p.id] = bytes);
        }
      }
    }
  }

  GlobalKey<PageCanvasViewState> _keyForPage(String pageId) =>
      _pageKeys.putIfAbsent(pageId, () => GlobalKey<PageCanvasViewState>());

  PageCommandStack _stackForPage(String pageId) =>
      _commandStacks.putIfAbsent(pageId, PageCommandStack.new);

  NotebookPage? get _activePage {
    final nb = _notebook;
    if (nb == null || nb.pages.isEmpty) return null;
    final idx = _activePageIndex.clamp(0, nb.pages.length - 1);
    return nb.pages[idx];
  }

  void _jumpToPage(int index) {
    final nb = _notebook;
    if (nb == null || nb.pages.isEmpty) return;
    final clamped = index.clamp(0, nb.pages.length - 1);
    setState(() => _activePageIndex = clamped);
    final targetPage = nb.pages[clamped];
    if (_pageHasSavedAudio(targetPage)) {
      _ensureAudioLoadedForPage(targetPage);
    }
    if (_scrollController.hasClients) {
      final offset = computePageScrollOffset(nb.pages, clamped);
      _scrollController.animateTo(
        offset.clamp(0.0, _scrollController.position.maxScrollExtent),
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    }
  }

  Future<void> _commitPageCommand(
    NotebookPage page,
    PageEditCommand cmd, {
    bool createSnapshot = false,
  }) async {
    final nb = _notebook;
    if (nb == null) return;
    final stack = _stackForPage(page.id);
    final outcome = stack.execute(page, cmd);
    final updatedPages = [
      for (final p in nb.pages) p.id == page.id ? outcome.page : p,
    ];
    final updatedNb = nb.copyWith(pages: updatedPages);
    setState(() {
      _notebook = updatedNb;
      _activePageIndex = page.pageIndex;
    });
    await ref
        .read(notebookRepositoryProvider)
        .savePageAndEnqueueOps(
          notebook: updatedNb,
          updatedPage: outcome.page,
          ops: outcome.ops,
          createSnapshot: createSnapshot,
        );
  }

  Future<void> _handleUndo() async {
    final page = _activePage;
    final nb = _notebook;
    if (page == null || nb == null) return;
    final res = _stackForPage(page.id).undo(page);
    if (res == null) return;
    final updatedNb = nb.copyWith(
      pages: [for (final p in nb.pages) p.id == page.id ? res.page : p],
    );
    setState(() => _notebook = updatedNb);
    await ref
        .read(notebookRepositoryProvider)
        .savePageAndEnqueueOps(
          notebook: updatedNb,
          updatedPage: res.page,
          ops: res.ops,
        );
  }

  Future<void> _handleRedo() async {
    final page = _activePage;
    final nb = _notebook;
    if (page == null || nb == null) return;
    final res = _stackForPage(page.id).redo(page);
    if (res == null) return;
    final updatedNb = nb.copyWith(
      pages: [for (final p in nb.pages) p.id == page.id ? res.page : p],
    );
    setState(() => _notebook = updatedNb);
    await ref
        .read(notebookRepositoryProvider)
        .savePageAndEnqueueOps(
          notebook: updatedNb,
          updatedPage: res.page,
          ops: res.ops,
        );
  }

  // ---------------- Page Management (Insert, PDF, Duplicate, Reorder, Delete) ----------------

  Future<void> _insertBlankPage(int afterIndex) async {
    final nb = _notebook;
    if (nb == null) return;
    final insertIdx = (afterIndex + 1).clamp(0, nb.pages.length);
    final newPage = NotebookPage(
      id: generateStudioUuid(),
      notebookId: nb.id,
      pageIndex: insertIdx,
      orientation: PageOrientation.portrait,
      template: nb.defaultTemplate,
      updatedAt: DateTime.now().toUtc().toIso8601String(),
    );
    final nextPages = [...nb.pages];
    nextPages.insert(insertIdx, newPage);
    final reindexed = [
      for (var i = 0; i < nextPages.length; i++)
        nextPages[i].copyWith(pageIndex: i),
    ];
    final updatedNb = nb.copyWith(
      pages: reindexed,
      pageCount: reindexed.length,
    );
    setState(() {
      _notebook = updatedNb;
      _activePageIndex = insertIdx;
    });
    await ref
        .read(notebookRepositoryProvider)
        .saveWholeNotebookAndEnqueueOps(
          notebook: updatedNb,
          ops: [
            NotebookOp(
              clientOpId: _uid('op_pins'),
              notebookId: nb.id,
              pageId: newPage.id,
              opType: 'page_insert',
              payload: {
                'page_id': newPage.id,
                'page_index': insertIdx,
                'orientation': newPage.orientation.wire,
                'template': newPage.template.wire,
              },
            ),
          ],
        );
    _jumpToPage(insertIdx);
  }

  Future<void> _insertPdfPagesAfter(int afterIndex) async {
    final nb = _notebook;
    if (nb == null) return;
    final picked = await pickFileBytes(extensions: ['.pdf']);
    if (picked == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Selecciona un archivo PDF para intercalarlo aquí.'),
          ),
        );
      }
      return;
    }
    try {
      final updated = await ref
          .read(notebookRepositoryProvider)
          .importPdf(
            bytes: picked.bytes,
            filename: picked.name,
            subjectArea: nb.subjectArea,
            targetNotebookId: nb.id,
            insertAfterPageIndex: afterIndex,
          );
      if (mounted) {
        setState(() => _notebook = updated);
        _preloadPdfBackgrounds(updated);
      }
    } catch (err) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al insertar PDF: $err')),
        );
      }
    }
  }

  Future<void> _duplicatePage(int index) async {
    final nb = _notebook;
    if (nb == null || index < 0 || index >= nb.pages.length) return;
    final src = nb.pages[index];
    final dupId = generateStudioUuid();
    final dupPage = src.copyWith(
      id: dupId,
      pageIndex: index + 1,
      strokes: [for (final s in src.strokes) s.copyWith(id: _uid('st'))],
      objects: [
        for (final o in src.objects)
          o.copyWith(id: generateStudioUuid(), pageId: dupId),
      ],
    );
    final nextPages = [...nb.pages]..insert(index + 1, dupPage);
    final reindexed = [
      for (var i = 0; i < nextPages.length; i++)
        nextPages[i].copyWith(pageIndex: i),
    ];
    final updatedNb = nb.copyWith(
      pages: reindexed,
      pageCount: reindexed.length,
    );
    final cachedPdf = _pdfPageCache[src.id];
    setState(() {
      if (cachedPdf != null) {
        _pdfPageCache[dupId] = cachedPdf;
      }
      _notebook = updatedNb;
    });
    await ref
        .read(notebookRepositoryProvider)
        .saveWholeNotebookAndEnqueueOps(
          notebook: updatedNb,
          ops: [
            NotebookOp(
              clientOpId: _uid('op_pdup'),
              notebookId: nb.id,
              pageId: dupId,
              opType: 'page_insert',
              payload: {
                'page_id': dupId,
                'page_index': index + 1,
                'orientation': dupPage.orientation.wire,
                'template': dupPage.template.wire,
                if (dupPage.pdfAssetPath != null)
                  'pdf_asset_path': dupPage.pdfAssetPath,
                if (dupPage.pdfPageIndex != null)
                  'pdf_page_index': dupPage.pdfPageIndex,
                'strokes': dupPage.strokes.map((s) => s.toJson()).toList(),
                'objects': dupPage.objects.map((o) => o.toJson()).toList(),
              },
            ),
          ],
        );
  }

  Future<void> _deletePage(int index) async {
    final nb = _notebook;
    if (nb == null || nb.pages.length <= 1) return;
    final target = nb.pages[index];
    final remaining = nb.pages.where((p) => p.id != target.id).toList();
    final reindexed = [
      for (var i = 0; i < remaining.length; i++)
        remaining[i].copyWith(pageIndex: i),
    ];
    final updatedNb = nb.copyWith(
      pages: reindexed,
      pageCount: reindexed.length,
    );
    setState(() {
      _pdfPageCache.remove(target.id);
      _notebook = updatedNb;
      _activePageIndex = _activePageIndex.clamp(0, reindexed.length - 1);
    });
    await ref
        .read(notebookRepositoryProvider)
        .saveWholeNotebookAndEnqueueOps(
          notebook: updatedNb,
          createSnapshot: true,
          ops: [
            NotebookOp(
              clientOpId: _uid('op_pdel'),
              notebookId: nb.id,
              pageId: target.id,
              opType: 'page_delete',
              payload: {'page_id': target.id},
            ),
          ],
        );
  }

  Future<void> _movePage(int oldIndex, int newIndex) async {
    final nb = _notebook;
    if (nb == null || newIndex < 0 || newIndex >= nb.pages.length) return;
    final pages = [...nb.pages];
    final moved = pages.removeAt(oldIndex);
    pages.insert(newIndex, moved);
    final reindexed = [
      for (var i = 0; i < pages.length; i++) pages[i].copyWith(pageIndex: i),
    ];
    final updatedNb = nb.copyWith(pages: reindexed);
    setState(() {
      _notebook = updatedNb;
      _activePageIndex = newIndex;
    });
    await ref
        .read(notebookRepositoryProvider)
        .saveWholeNotebookAndEnqueueOps(
          notebook: updatedNb,
          ops: [
            NotebookOp(
              clientOpId: _uid('op_preord'),
              notebookId: nb.id,
              opType: 'page_reorder',
              payload: {'page_ids': reindexed.map((p) => p.id).toList()},
            ),
          ],
        );
  }

  Future<void> _updatePageMeta(
    int index, {
    PaperTemplate? template,
    PageOrientation? orientation,
    bool? isBookmarked,
  }) async {
    final nb = _notebook;
    if (nb == null || index < 0 || index >= nb.pages.length) return;
    final p = nb.pages[index];
    final updated = p.copyWith(
      template: template ?? p.template,
      orientation: orientation ?? p.orientation,
      isBookmarked: isBookmarked ?? p.isBookmarked,
    );
    final updatedNb = nb.copyWith(
      pages: [for (var i = 0; i < nb.pages.length; i++) i == index ? updated : nb.pages[i]],
    );
    setState(() => _notebook = updatedNb);
    await ref
        .read(notebookRepositoryProvider)
        .savePageAndEnqueueOps(
          notebook: updatedNb,
          updatedPage: updated,
          ops: [
            NotebookOp(
              clientOpId: _uid('op_pmeta'),
              notebookId: nb.id,
              pageId: p.id,
              opType: 'page_meta',
              payload: {
                'template': updated.template.wire,
                'orientation': updated.orientation.wire,
                'is_bookmarked': updated.isBookmarked,
              },
            ),
          ],
        );
  }

  // ---------------- In-Situ Text, LaTeX, and Image Objects ----------------

  Future<void> _createObjectAt(
    NotebookPage page,
    Offset pos,
    CanvasObjectType type,
  ) async {
    final nb = _notebook;
    if (nb == null) return;

    if (type == CanvasObjectType.image) {
      final source = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Insertar imagen'),
          content: const Text(
            'Elige una imagen desde tus archivos o pega una captura del portapapeles.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancelar'),
            ),
            OutlinedButton.icon(
              onPressed: () => Navigator.of(ctx).pop('clipboard'),
              icon: const Icon(CupertinoIcons.doc_on_clipboard, size: 16),
              label: const Text('Pegar del portapapeles'),
            ),
            FilledButton.icon(
              onPressed: () => Navigator.of(ctx).pop('file'),
              icon: const Icon(CupertinoIcons.folder, size: 16),
              label: const Text('Desde archivo'),
            ),
          ],
        ),
      );
      if (source == null || !mounted) return;
      final picked = source == 'clipboard'
          ? await pasteClipboardImageBytes()
          : await pickFileBytes(
              extensions: ['.png', '.jpg', '.jpeg', '.webp'],
            );
      if (picked == null) {
        if (mounted && source == 'clipboard') {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('No hay ninguna imagen en el portapapeles.'),
            ),
          );
        }
        return;
      }
      final obj = CanvasObject(
        id: generateStudioUuid(),
        pageId: page.id,
        objectType: CanvasObjectType.image,
        x: pos.dx.clamp(16.0, page.width - 220),
        y: pos.dy.clamp(16.0, page.height - 180),
        width: 240,
        height: 170,
        data: {'image_base64': base64Encode(picked.bytes), 'crop_inset': 0.0},
      );
      await _commitPageCommand(
        page,
        PageCommands.upsertObject(
          notebookId: nb.id,
          pageId: page.id,
          nextObject: obj,
        ),
      );
      setState(() => _toolMode = CanvasToolMode.fountainPen);
      return;
    }

    final ctrl = TextEditingController();
    final isLatex = type == CanvasObjectType.latex;
    final submitted = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isLatex ? 'Insertar ecuación LaTeX' : 'Caja de texto'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          maxLines: isLatex ? 2 : 4,
          decoration: InputDecoration(
            hintText: isLatex
                ? r'\int_{\partial \Omega} \omega = \int_\Omega d\omega'
                : 'Definición: … / Teorema: …',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(ctrl.text.trim()),
            child: const Text('Insertar'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (submitted == null || submitted.isEmpty) return;

    final obj = CanvasObject(
      id: generateStudioUuid(),
      pageId: page.id,
      objectType: type,
      x: pos.dx.clamp(16.0, page.width - 280),
      y: pos.dy.clamp(16.0, page.height - 90),
      width: isLatex ? 300 : 280,
      height: isLatex ? 64 : 84,
      data: isLatex ? {'latex': submitted} : {'text': submitted},
    );
    await _commitPageCommand(
      page,
      PageCommands.upsertObject(
        notebookId: nb.id,
        pageId: page.id,
        nextObject: obj,
      ),
    );
    setState(() => _toolMode = CanvasToolMode.fountainPen);
  }

  // ---------------- Lasso Transform & Cognitive Lasso Actions ----------------

  NotebookPage? get _selectionPage {
    final nb = _notebook;
    if (nb == null || _selectionPageId == null) return null;
    return nb.pages.where((p) => p.id == _selectionPageId).firstOrNull;
  }

  void _clearSelection() {
    setState(() {
      _selectionPageId = null;
      _selectedStrokeIds = const {};
      _selectedObjectIds = const {};
      _selectionBbox = null;
    });
  }

  Future<void> _editCanvasObject(NotebookPage page, CanvasObject obj) async {
    final nb = _notebook;
    if (nb == null) return;

    if (obj.objectType == CanvasObjectType.image) {
      var cropInset = (obj.data['crop_inset'] as num?)?.toDouble() ?? 0.0;
      var rotationDeg = obj.rotation * 180.0 / 3.1415926535;
      final saved = await showDialog<bool>(
        context: context,
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, setDlg) => AlertDialog(
            title: const Text('Recortar y rotar imagen'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Margen de recorte: ${cropInset.round()} pt'),
                Slider(
                  value: cropInset.clamp(0.0, 48.0),
                  min: 0.0,
                  max: 48.0,
                  onChanged: (v) => setDlg(() => cropInset = v),
                ),
                const SizedBox(height: 8),
                Text('Rotación: ${rotationDeg.round()}°'),
                Slider(
                  value: rotationDeg.clamp(-180.0, 180.0),
                  min: -180.0,
                  max: 180.0,
                  divisions: 24,
                  onChanged: (v) => setDlg(() => rotationDeg = v),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: const Text('Cancelar'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(ctx).pop(true),
                child: const Text('Aplicar'),
              ),
            ],
          ),
        ),
      );
      if (saved != true || !mounted) return;
      final next = obj.copyWith(
        rotation: rotationDeg * 3.1415926535 / 180.0,
        data: {...obj.data, 'crop_inset': cropInset},
      );
      await _commitPageCommand(
        page,
        PageCommands.upsertObject(
          notebookId: nb.id,
          pageId: page.id,
          nextObject: next,
          previousObject: obj,
        ),
      );
      return;
    }

    if (obj.objectType != CanvasObjectType.text &&
        obj.objectType != CanvasObjectType.latex) {
      return;
    }

    final isLatex = obj.objectType == CanvasObjectType.latex;
    final initial =
        (isLatex ? obj.data['latex'] : obj.data['text'])?.toString() ?? '';
    final ctrl = TextEditingController(text: initial);
    final updated = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isLatex ? 'Editar ecuación LaTeX' : 'Editar texto'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          maxLines: isLatex ? 3 : 5,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(ctrl.text.trim()),
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (updated == null || updated.isEmpty || updated == initial || !mounted) {
      return;
    }
    final next = obj.copyWith(
      data: {...obj.data, if (isLatex) 'latex': updated else 'text': updated},
    );
    await _commitPageCommand(
      page,
      PageCommands.upsertObject(
        notebookId: nb.id,
        pageId: page.id,
        nextObject: next,
        previousObject: obj,
      ),
    );
  }

  Future<void> _transformSelectedStrokes({
    Offset delta = Offset.zero,
    double scale = 1.0,
    double rotation = 0.0,
  }) async {
    final nb = _notebook;
    final page = _selectionPage;
    if (nb == null || page == null) return;
    final selectedStrokes =
        page.strokes.where((s) => _selectedStrokeIds.contains(s.id)).toList();
    final selectedObjects =
        page.objects.where((o) => _selectedObjectIds.contains(o.id)).toList();
    if (selectedStrokes.isEmpty && selectedObjects.isEmpty) return;

    final pivot = _selectionBbox?.center;
    final movedStrokes = transformStrokes(
      selectedStrokes,
      delta: delta,
      scale: scale,
      rotationRadians: rotation,
      pivot: pivot,
    );
    final movedObjects = transformCanvasObjects(
      selectedObjects,
      delta: delta,
      scale: scale,
      rotationRadians: rotation,
      pivot: pivot,
      maxPageWidth: page.width,
      maxPageHeight: page.height,
    );

    final cmds = <PageEditCommand>[
      if (selectedStrokes.isNotEmpty)
        PageCommands.replaceStrokes(
          notebookId: nb.id,
          pageId: page.id,
          removed: selectedStrokes,
          added: movedStrokes,
          description: 'Transformar trazos',
        ),
      for (var i = 0; i < selectedObjects.length; i++)
        PageCommands.upsertObject(
          notebookId: nb.id,
          pageId: page.id,
          nextObject: movedObjects[i],
          previousObject: selectedObjects[i],
        ),
    ];

    await _commitPageCommand(
      page,
      cmds.length == 1
          ? cmds.first
          : PageCommands.batch(
              description: 'Transformar selección',
              commands: cmds,
            ),
    );

    Rect? nextBox;
    for (final s in movedStrokes) {
      nextBox = nextBox == null ? s.bounds : nextBox.expandToInclude(s.bounds);
    }
    for (final o in movedObjects) {
      nextBox = nextBox == null ? o.rect : nextBox.expandToInclude(o.rect);
    }
    if (nextBox != null && mounted) {
      setState(() => _selectionBbox = nextBox);
    }
  }

  Future<void> _changeSelectedStrokeWidth(double deltaWidth) async {
    final nb = _notebook;
    final page = _selectionPage;
    if (nb == null || page == null) return;
    final selected =
        page.strokes.where((s) => _selectedStrokeIds.contains(s.id)).toList();
    if (selected.isEmpty) return;
    final updated = [
      for (final s in selected)
        s.copyWith(baseWidth: (s.baseWidth + deltaWidth).clamp(0.8, 36.0)),
    ];
    await _commitPageCommand(
      page,
      PageCommands.replaceStrokes(
        notebookId: nb.id,
        pageId: page.id,
        removed: selected,
        added: updated,
        description: 'Cambiar grosor de selección',
      ),
    );
  }

  Future<void> _recolorSelected(Color color) async {
    final nb = _notebook;
    final page = _selectionPage;
    if (nb == null || page == null) return;
    final selected =
        page.strokes.where((s) => _selectedStrokeIds.contains(s.id)).toList();
    if (selected.isEmpty) return;
    final updated = [
      for (final s in selected) s.copyWith(colorArgb: color.toARGB32()),
    ];
    await _commitPageCommand(
      page,
      PageCommands.replaceStrokes(
        notebookId: nb.id,
        pageId: page.id,
        removed: selected,
        added: updated,
        description: 'Recolorear selección',
      ),
    );
  }

  Future<void> _duplicateSelected() async {
    final nb = _notebook;
    final page = _selectionPage;
    if (nb == null || page == null) return;
    final selectedStrokes =
        page.strokes.where((s) => _selectedStrokeIds.contains(s.id)).toList();
    final selectedObjects =
        page.objects.where((o) => _selectedObjectIds.contains(o.id)).toList();
    if (selectedStrokes.isEmpty && selectedObjects.isEmpty) return;

    final copiesStrokes = transformStrokes(
      selectedStrokes,
      delta: const Offset(28, 28),
    ).map((s) => s.copyWith(id: _uid('dup'))).toList();
    final copiesObjects = [
      for (final o in selectedObjects)
        o.copyWith(
          id: generateStudioUuid(),
          x: (o.x + 28).clamp(0.0, page.width - 40),
          y: (o.y + 28).clamp(0.0, page.height - 40),
        ),
    ];

    final cmds = <PageEditCommand>[
      if (copiesStrokes.isNotEmpty)
        PageCommands.replaceStrokes(
          notebookId: nb.id,
          pageId: page.id,
          removed: const [],
          added: copiesStrokes,
          description: 'Duplicar trazos',
        ),
      for (final o in copiesObjects)
        PageCommands.upsertObject(
          notebookId: nb.id,
          pageId: page.id,
          nextObject: o,
        ),
    ];
    await _commitPageCommand(
      page,
      cmds.length == 1
          ? cmds.first
          : PageCommands.batch(
              description: 'Duplicar selección',
              commands: cmds,
            ),
    );

    Rect? nextBox;
    for (final s in copiesStrokes) {
      nextBox = nextBox == null ? s.bounds : nextBox.expandToInclude(s.bounds);
    }
    for (final o in copiesObjects) {
      nextBox = nextBox == null ? o.rect : nextBox.expandToInclude(o.rect);
    }
    setState(() {
      _selectedStrokeIds = copiesStrokes.map((c) => c.id).toSet();
      _selectedObjectIds = copiesObjects.map((o) => o.id).toSet();
      _selectionBbox = nextBox;
    });
  }

  void _copySelectedToClipboard() {
    final page = _selectionPage;
    if (page == null) return;
    setState(() {
      _clipboardStrokes = page.strokes
          .where((s) => _selectedStrokeIds.contains(s.id))
          .toList();
      _clipboardObjects = page.objects
          .where((o) => _selectedObjectIds.contains(o.id))
          .toList();
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Selección copiada. Cambia de página y pulsa Pegar.'),
      ),
    );
  }

  Future<void> _pasteClipboardOnActivePage() async {
    final nb = _notebook;
    final page = _activePage;
    if (nb == null || page == null) return;
    final cmds = <PageEditCommand>[];
    if (_clipboardStrokes.isNotEmpty) {
      final pasted = transformStrokes(
        _clipboardStrokes,
        delta: const Offset(24, 24),
      ).map((s) => s.copyWith(id: _uid('pst'))).toList();
      cmds.add(
        PageCommands.replaceStrokes(
          notebookId: nb.id,
          pageId: page.id,
          removed: const [],
          added: pasted,
          description: 'Pegar trazos',
        ),
      );
    }
    for (final ob in _clipboardObjects) {
      cmds.add(
        PageCommands.upsertObject(
          notebookId: nb.id,
          pageId: page.id,
          nextObject: ob.copyWith(
            id: generateStudioUuid(),
            pageId: page.id,
            x: (ob.x + 20).clamp(0.0, (page.width - ob.width).clamp(0.0, page.width)),
            y: (ob.y + 20).clamp(0.0, (page.height - ob.height).clamp(0.0, page.height)),
          ),
        ),
      );
    }
    if (cmds.isEmpty) return;
    await _commitPageCommand(
      page,
      cmds.length == 1
          ? cmds.first
          : PageCommands.batch(
              description: 'Pegar selección',
              commands: cmds,
            ),
    );
  }

  Future<void> _groupSelected() async {
    final nb = _notebook;
    final page = _selectionPage;
    if (nb == null || page == null) return;
    final selected =
        page.strokes.where((s) => _selectedStrokeIds.contains(s.id)).toList();
    if (selected.isEmpty) return;
    final gid = _uid('grp');
    final grouped = [for (final s in selected) s.copyWith(groupId: gid)];
    await _commitPageCommand(
      page,
      PageCommands.replaceStrokes(
        notebookId: nb.id,
        pageId: page.id,
        removed: selected,
        added: grouped,
        description: 'Agrupar trazos',
      ),
    );
  }

  Future<void> _deleteSelected() async {
    final nb = _notebook;
    final page = _selectionPage;
    if (nb == null || page == null) return;
    final selectedStrokes =
        page.strokes.where((s) => _selectedStrokeIds.contains(s.id)).toList();
    final selectedObjects =
        page.objects.where((o) => _selectedObjectIds.contains(o.id)).toList();
    final cmds = <PageEditCommand>[
      if (selectedStrokes.isNotEmpty)
        PageCommands.replaceStrokes(
          notebookId: nb.id,
          pageId: page.id,
          removed: selectedStrokes,
          added: const [],
          description: 'Eliminar trazos',
        ),
      for (final ob in selectedObjects)
        PageCommands.deleteObject(
          notebookId: nb.id,
          pageId: page.id,
          object: ob,
        ),
    ];
    if (cmds.isNotEmpty) {
      await _commitPageCommand(
        page,
        cmds.length == 1
            ? cmds.first
            : PageCommands.batch(
                description: 'Eliminar selección',
                commands: cmds,
              ),
      );
    }
    _clearSelection();
  }

  Future<Uint8List?> _rasterizeCurrentLasso() async {
    final page = _selectionPage;
    final box = _selectionBbox;
    if (page == null || box == null || box.isEmpty) return null;
    final state = _keyForPage(page.id).currentState;
    if (state == null) return null;
    return state.captureRegionPng(box, theme: context.kandly);
  }

  Future<void> _cognitiveConvertToLatex() async {
    final nb = _notebook;
    final page = _selectionPage;
    final box = _selectionBbox;
    if (nb == null || page == null || box == null) return;

    setState(() => _cognitiveBusy = true);
    try {
      final png = await _rasterizeCurrentLasso();
      if (png == null) return;
      final res = await ref
          .read(backendRepositoryProvider)
          .recognizePencil(pngBytes: png, contextHint: nb.title);
      if (res.latex.isEmpty) return;

      final capturedStrokes = page.strokes
          .where((s) => _selectedStrokeIds.contains(s.id))
          .toList();
      final latexObj = CanvasObject(
        id: generateStudioUuid(),
        pageId: page.id,
        objectType: CanvasObjectType.latex,
        x: box.left.clamp(16.0, page.width - 300),
        y: (box.bottom + 10).clamp(16.0, page.height - 80),
        width: box.width.clamp(180.0, 420.0),
        height: 64.0,
        data: {'latex': res.latex, 'confidence': res.confidence},
      );
      await _commitPageCommand(
        page,
        PageCommands.upsertObject(
          notebookId: nb.id,
          pageId: page.id,
          nextObject: latexObj,
        ),
      );
      _clearSelection();
      if (mounted && capturedStrokes.isNotEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Bloque LaTeX añadido junto al manuscrito.'),
            action: SnackBarAction(
              label: 'Sustituir trazos',
              onPressed: () {
                final curPage = _notebook?.pages
                    .where((p) => p.id == page.id)
                    .firstOrNull;
                if (curPage == null) return;
                _commitPageCommand(
                  curPage,
                  PageCommands.replaceStrokes(
                    notebookId: nb.id,
                    pageId: curPage.id,
                    removed: capturedStrokes,
                    added: const [],
                    description: 'Sustituir manuscrito por LaTeX',
                  ),
                );
              },
            ),
          ),
        );
      }
    } catch (err) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error convirtiendo a LaTeX: $err')),
        );
      }
    } finally {
      if (mounted) setState(() => _cognitiveBusy = false);
    }
  }

  Future<void> _cognitiveEmbedGraphic() async {
    final nb = _notebook;
    final page = _selectionPage;
    final box = _selectionBbox;
    if (nb == null || page == null || box == null) return;

    final promptCtrl = TextEditingController();
    var engine = 'tikz';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: const Text('Incrustar gráfico editorial'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: promptCtrl,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'Ecuación o descripción del diagrama',
                  hintText: 'Ej. Retrato de fase del péndulo simple',
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  ChoiceChip(
                    label: const Text('TikZ / LaTeX'),
                    selected: engine == 'tikz',
                    onSelected: (_) => setDlg(() => engine = 'tikz'),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: const Text('Matplotlib'),
                    selected: engine == 'matplotlib',
                    onSelected: (_) => setDlg(() => engine = 'matplotlib'),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Compilar SVG'),
            ),
          ],
        ),
      ),
    );
    final promptText = promptCtrl.text.trim();
    promptCtrl.dispose();
    if (confirmed != true || promptText.isEmpty || !mounted) return;

    final themeMode = context.kandly.isDark ? 'ink' : 'paper';
    setState(() => _cognitiveBusy = true);
    try {
      final res = await ref
          .read(notebookRepositoryProvider)
          .compileGraphicForLasso(
            notebookId: nb.id,
            pageId: page.id,
            promptOrLatex: promptText,
            engine: engine,
            themeMode: themeMode,
            language: nb.language,
          );
      if (!res.ok || res.svgContent.isEmpty) {
        throw StateError(res.error ?? 'SVG vacío');
      }
      final svgObj = CanvasObject(
        id: generateStudioUuid(),
        pageId: page.id,
        objectType: CanvasObjectType.svgGraphic,
        x: box.left.clamp(24.0, page.width - 340),
        y: (box.bottom + 12).clamp(24.0, page.height - 240),
        width: 320,
        height: 220,
        data: {
          'svg_content': res.svgContent,
          'engine': res.engine,
          'filename': 'diagram_${DateTime.now().millisecondsSinceEpoch}.svg',
        },
      );
      await _commitPageCommand(
        page,
        PageCommands.upsertObject(
          notebookId: nb.id,
          pageId: page.id,
          nextObject: svgObj,
        ),
      );
      _clearSelection();
    } catch (err) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error generando gráfico: $err')),
        );
      }
    } finally {
      if (mounted) setState(() => _cognitiveBusy = false);
    }
  }

  Future<void> _cognitiveAuditProof() async {
    final nb = _notebook;
    final page = _selectionPage;
    final box = _selectionBbox;
    if (nb == null || page == null || box == null) return;

    setState(() => _cognitiveBusy = true);
    try {
      final png = await _rasterizeCurrentLasso();
      if (png == null) return;
      final res = await ref
          .read(notebookRepositoryProvider)
          .auditProofSelection(
            notebookId: nb.id,
            pageId: page.id,
            bbox: AnchorBBox.fromRect(box),
            pngBytes: png,
            language: nb.language,
          );

      // Pin non-intrusive marginal Socratic note in the outer right margin
      final noteObj = CanvasObject(
        id: generateStudioUuid(),
        pageId: page.id,
        objectType: CanvasObjectType.socraticNote,
        x: (page.width - 252).clamp(24.0, page.width - 252),
        y: box.top.clamp(24.0, page.height - 170),
        width: 236,
        height: 152,
        data: {
          'verdict': res.verdict,
          'marginal_note': res.marginalNote,
          'socratic_question': res.socraticQuestion,
          'missing_hypotheses': res.missingHypotheses,
        },
      );
      await _commitPageCommand(
        page,
        PageCommands.upsertObject(
          notebookId: nb.id,
          pageId: page.id,
          nextObject: noteObj,
        ),
      );
      _clearSelection();
    } catch (err) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error auditando demostración: $err')),
        );
      }
    } finally {
      if (mounted) setState(() => _cognitiveBusy = false);
    }
  }

  Future<void> _cognitiveDistillCard() async {
    final nb = _notebook;
    final page = _selectionPage;
    final box = _selectionBbox;
    if (nb == null || page == null || box == null) return;

    setState(() => _cognitiveBusy = true);
    try {
      final png = await _rasterizeCurrentLasso();
      if (png == null) return;
      final res = await ref
          .read(notebookRepositoryProvider)
          .distillCardsFromLasso(
            notebookId: nb.id,
            pageId: page.id,
            pageIndex: page.pageIndex,
            bbox: AnchorBBox.fromRect(box),
            pngBytes: png,
            subjectArea: nb.subjectArea,
            language: nb.language,
          );
      final freshAnchors = await ref
          .read(notebookRepositoryProvider)
          .fetchNotebookAnchors(nb.id);
      if (!mounted) return;
      setState(() => _anchors = freshAnchors);
      _clearSelection();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Destilado "${res.conceptTitle}" (${res.cardIds.length} tarjeta FSRS anclada al margen).',
          ),
        ),
      );
    } catch (err) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error destilando tarjeta: $err')),
        );
      }
    } finally {
      if (mounted) setState(() => _cognitiveBusy = false);
    }
  }

  // ---------------- Lecture Audio Sync ----------------

  bool _pageHasSavedAudio(NotebookPage? page) =>
      page != null &&
      (page.audioDurationMs > 0 ||
          (page.audioAssetPath != null && page.audioAssetPath!.isNotEmpty));

  Future<bool> _ensureAudioLoadedForPage(NotebookPage page) async {
    if (_loadedAudioPageId == page.id && _hasLoadedAudio) {
      return true;
    }
    if (!_pageHasSavedAudio(page)) return false;

    final fetched = await ref
        .read(notebookRepositoryProvider)
        .fetchPageAudio(page.notebookId, page.id);
    if (fetched == null || !mounted) return false;

    await _audioPlayer.loadBytes(
      fetched.bytes,
      fetched.mimeType,
      durationMsHint: page.audioDurationMs > 0 ? page.audioDurationMs : null,
    );
    if (!mounted) return false;
    setState(() {
      _loadedAudioPageId = page.id;
      _hasLoadedAudio = true;
      _audioPlaybackMs = 0;
      _isAudioPlaying = false;
    });
    return true;
  }

  Future<void> _toggleAudioRecord() async {
    final recorder = ref.read(voiceRecorderProvider);
    final nb = _notebook;
    final page = _activePage;
    if (nb == null || page == null) return;

    if (!_isRecordingAudio) {
      try {
        await recorder.start();
        HapticFeedback.mediumImpact();
        _recordingElapsedMs = 0;
        _recordTicker?.cancel();
        _recordTicker = Timer.periodic(const Duration(milliseconds: 100), (_) {
          if (mounted) setState(() => _recordingElapsedMs += 100);
        });
        setState(() => _isRecordingAudio = true);
      } catch (err) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('No se pudo iniciar grabación: $err')),
          );
        }
      }
      return;
    }

    _recordTicker?.cancel();
    final duration = _recordingElapsedMs;
    setState(() => _isRecordingAudio = false);
    final recorded = await recorder.stop();
    if (recorded == null) return;

    await _audioPlayer.loadBytes(
      recorded.bytes,
      recorded.mimeType,
      durationMsHint: duration,
    );
    final updatedPage = page.copyWith(audioDurationMs: duration);
    final updatedNb = nb.copyWith(
      pages: [for (final p in nb.pages) p.id == page.id ? updatedPage : p],
    );
    setState(() {
      _notebook = updatedNb;
      _loadedAudioPageId = page.id;
      _hasLoadedAudio = true;
      _audioPlaybackMs = 0;
    });
    await ref
        .read(notebookRepositoryProvider)
        .uploadPageAudio(
          notebookId: nb.id,
          pageId: page.id,
          bytes: recorded.bytes,
          mimeType: recorded.mimeType,
          durationMs: duration,
        );
  }

  Future<void> _seekAudioTo(NotebookPage page, int ms) async {
    final ready = await _ensureAudioLoadedForPage(page);
    if (!ready) return;
    await _audioPlayer.seek(ms);
    if (!_audioPlayer.isPlaying) {
      await _audioPlayer.play();
    }
    if (mounted) {
      setState(() {
        _audioPlaybackMs = ms;
        _isAudioPlaying = _audioPlayer.isPlaying;
      });
    }
  }

  void _showAnchorPreview(PageAnchorMarker anc) {
    final k = context.kandly;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: k.surfaceRaised,
      shape: const ContinuousRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 18, 24, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  anc.hasHypercorrection
                      ? CupertinoIcons.exclamationmark_triangle_fill
                      : CupertinoIcons.bolt_fill,
                  color: anc.hasHypercorrection ? k.danger : k.accentInk,
                  size: 18,
                ),
                const SizedBox(width: 8),
                Text(
                  anc.hasHypercorrection
                      ? 'Revisión prioritaria'
                      : 'Concepto anclado · Dominio ${(anc.retrievability * 100).round()}%',
                  style: Theme.of(ctx).textTheme.labelMedium?.copyWith(
                    color: anc.hasHypercorrection ? k.danger : k.accentInk,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(anc.title, style: Theme.of(ctx).textTheme.titleLarge),
            const SizedBox(height: 6),
            Text(
              '${anc.reps} repasos · Página ${anc.pageIndex + 1}',
              style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                color: k.inkSecondary,
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                if (anc.anchorBbox != null) ...[
                  OutlinedButton(
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      setState(() => _highlightBbox = anc.anchorBbox);
                    },
                    child: const Text('Resaltar trazos'),
                  ),
                  const SizedBox(width: 10),
                ],
                FilledButton.icon(
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    context.go('/session', extra: anc.cardId);
                  },
                  icon: const Icon(CupertinoIcons.play_fill, size: 15),
                  label: const Text('Repasar ahora'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _formatMs(int ms) {
    final secs = (ms / 1000).floor();
    final m = secs ~/ 60;
    final s = secs % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    final textTheme = Theme.of(context).textTheme;
    final nb = _notebook;
    final activePage = _activePage;
    final activeStack = activePage != null ? _stackForPage(activePage.id) : null;

    return Scaffold(
      backgroundColor: k.surfaceSunken,
      body: SafeArea(
        child: _loading
            ? Center(child: CircularProgressIndicator(color: k.accent))
            : nb == null
            ? Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('Cuaderno no encontrado', style: textTheme.titleLarge),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: () => context.go('/notebooks'),
                      child: const Text('Volver a Cuadernos'),
                    ),
                  ],
                ),
              )
            : Stack(
                children: [
                  // MAIN SCROLLABLE US LETTER STACK INSIDE 2-FINGER PINCH-ZOOM VIEWER
                  Positioned.fill(
                    top: 56,
                    child: InteractiveViewer(
                      transformationController: _transformController,
                      minScale: 0.45,
                      maxScale: 3.5,
                      panEnabled: _stylusOnly,
                      scaleEnabled: true,
                      boundaryMargin: const EdgeInsets.all(120),
                      child: ListView.separated(
                        controller: _scrollController,
                        padding: const EdgeInsets.fromLTRB(24, 18, 24, 140),
                        itemCount: nb.pages.length + 1,
                        separatorBuilder: (_, _) => const SizedBox(height: 24),
                        itemBuilder: (context, idx) {
                          if (idx == nb.pages.length) {
                            return Center(
                              child: OutlinedButton.icon(
                                onPressed: () =>
                                    _insertBlankPage(nb.pages.length - 1),
                                icon: const Icon(CupertinoIcons.add, size: 16),
                                label: const Text(
                                  'Añadir hoja Tamaño Carta',
                                ),
                              ),
                            );
                          }
                          final page = nb.pages[idx];
                          final pageAnchors = _anchors
                              .where(
                                (a) =>
                                    a.pageId == page.id ||
                                    a.pageIndex == page.pageIndex,
                              )
                              .toList();
                          return Center(
                            child: PageCanvasView(
                              key: _keyForPage(page.id),
                              page: page,
                              toolMode: _toolMode,
                              inkColor: _inkColor,
                              strokeWidth: _strokeWidth,
                              stylusOnly: _stylusOnly,
                              highlighterStraightLine: _highlighterStraightLine,
                              eraserHighlighterOnly: _eraserHighlighterOnly,
                              ruler: idx == _activePageIndex
                                  ? _ruler
                                  : const RulerOverlayState(),
                              anchors: pageAnchors,
                              isRecordingAudio:
                                  _isRecordingAudio && idx == _activePageIndex,
                              recordingElapsedMs: _recordingElapsedMs,
                              audioPlaybackMs:
                                  _loadedAudioPageId == page.id
                                      ? _audioPlaybackMs
                                      : null,
                              isAudioPlaying:
                                  _isAudioPlaying &&
                                  _loadedAudioPageId == page.id,
                              pdfBackgroundBytes: _pdfPageCache[page.id],
                              highlightBbox:
                                  idx == _activePageIndex
                                      ? _highlightBbox
                                      : null,
                              selectedStrokeIds: _selectionPageId == page.id
                                  ? _selectedStrokeIds
                                  : const {},
                              selectedObjectIds: _selectionPageId == page.id
                                  ? _selectedObjectIds
                                  : const {},
                              selectionBbox: _selectionPageId == page.id
                                  ? _selectionBbox
                                  : null,
                              onStrokeCommitted: (stroke) {
                                _commitPageCommand(
                                  page,
                                  PageCommands.addStroke(
                                    nb.id,
                                    page.id,
                                    stroke,
                                  ),
                                );
                              },
                              onAutoShapeCommitted: (strokes) {
                                _commitPageCommand(
                                  page,
                                  PageCommands.replaceStrokes(
                                    notebookId: nb.id,
                                    pageId: page.id,
                                    removed: const [],
                                    added: strokes,
                                    description: 'Auto-forma STEM',
                                  ),
                                );
                              },
                              onVectorErase: (hitIds) {
                                final removed = page.strokes
                                    .where((s) => hitIds.contains(s.id))
                                    .toList();
                                if (removed.isEmpty) return;
                                _commitPageCommand(
                                  page,
                                  PageCommands.replaceStrokes(
                                    notebookId: nb.id,
                                    pageId: page.id,
                                    removed: removed,
                                    added: const [],
                                    description: 'Borrado vectorial',
                                  ),
                                );
                              },
                              onPartialErase: (outcome) {
                                final removed = page.strokes
                                    .where(
                                      (s) => outcome.removedStrokeIds
                                          .contains(s.id),
                                    )
                                    .toList();
                                _commitPageCommand(
                                  page,
                                  PageCommands.replaceStrokes(
                                    notebookId: nb.id,
                                    pageId: page.id,
                                    removed: removed,
                                    added: outcome.addedStrokes,
                                    description: 'Borrado parcial',
                                  ),
                                );
                              },
                              onLassoSelected: (sel) {
                                setState(() {
                                  if (sel.isEmpty) {
                                    _selectionPageId = null;
                                    _selectedStrokeIds = const {};
                                    _selectedObjectIds = const {};
                                    _selectionBbox = null;
                                  } else {
                                    _selectionPageId = page.id;
                                    _selectedStrokeIds = sel.strokeIds;
                                    _selectedObjectIds = sel.objectIds;
                                    _selectionBbox = sel.boundingBox;
                                    _activePageIndex = idx;
                                  }
                                });
                              },
                              onLassoDragged: (delta) {
                                _transformSelectedStrokes(delta: delta);
                              },
                              onTapCreateObject: (pos, type) {
                                _createObjectAt(page, pos, type);
                              },
                              onUpdateObject: (updatedObj) {
                                final prev = page.objects
                                    .where((o) => o.id == updatedObj.id)
                                    .firstOrNull;
                                _commitPageCommand(
                                  page,
                                  PageCommands.upsertObject(
                                    notebookId: nb.id,
                                    pageId: page.id,
                                    nextObject: updatedObj,
                                    previousObject: prev,
                                  ),
                                );
                              },
                              onEditObject: (obj) =>
                                  _editCanvasObject(page, obj),
                              onDeleteObject: (obj) {
                                _commitPageCommand(
                                  page,
                                  PageCommands.deleteObject(
                                    notebookId: nb.id,
                                    pageId: page.id,
                                    object: obj,
                                  ),
                                );
                              },
                              onEyedropColor: (pickedColor) {
                                setState(() {
                                  _inkColor = pickedColor;
                                  _toolMode = CanvasToolMode.fountainPen;
                                });
                              },
                              onAudioTapSeek: (ms) => _seekAudioTo(page, ms),
                              onAnchorTapped: _showAnchorPreview,
                              onRulerChanged: (r) => setState(() => _ruler = r),
                            ),
                          );
                        },
                      ),
                    ),
                  ),

                  // TOP EDITORIAL HEADER BAR
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    child: KandlyGlassBar(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      child: Row(
                        children: [
                          IconButton(
                            tooltip: 'Volver a Cuadernos',
                            onPressed: () => context.go('/notebooks'),
                            icon: const Icon(CupertinoIcons.chevron_back),
                          ),
                          SubjectDot(
                            subjectArea: nb.subjectArea,
                            showLabel: false,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  nb.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: textTheme.titleMedium,
                                ),
                                Text(
                                  'Pág. ${_activePageIndex + 1} de ${nb.pages.length} · Tamaño Carta',
                                  style: textTheme.labelSmall?.copyWith(
                                    color: k.inkSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (_isRecordingAudio ||
                              _isAudioPlaying ||
                              _pageHasSavedAudio(activePage))
                            Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(999),
                                onTap: () async {
                                  if (_isRecordingAudio) {
                                    await _toggleAudioRecord();
                                  } else if (_isAudioPlaying) {
                                    await _audioPlayer.pause();
                                    setState(() => _isAudioPlaying = false);
                                  } else {
                                    if (activePage != null) {
                                      final ok = await _ensureAudioLoadedForPage(
                                        activePage,
                                      );
                                      if (!ok) return;
                                    }
                                    await _audioPlayer.play();
                                    if (mounted) {
                                      setState(
                                        () => _isAudioPlaying =
                                            _audioPlayer.isPlaying,
                                      );
                                    }
                                  }
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _isRecordingAudio
                                        ? k.dangerSoft
                                        : k.accentSoft,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        _isRecordingAudio
                                            ? CupertinoIcons.stop_fill
                                            : (_isAudioPlaying
                                                ? CupertinoIcons.pause_fill
                                                : CupertinoIcons.play_fill),
                                        size: 13,
                                        color: _isRecordingAudio
                                            ? k.danger
                                            : k.accentInk,
                                      ),
                                      const SizedBox(width: 5),
                                      Text(
                                        _formatMs(
                                          _isRecordingAudio
                                              ? _recordingElapsedMs
                                              : (_audioPlaybackMs ?? 0),
                                        ),
                                        style: textTheme.labelSmall?.copyWith(
                                          color: _isRecordingAudio
                                              ? k.danger
                                              : k.accentInk,
                                          fontFeatures: const [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          IconButton(
                            tooltip: 'Miniaturas y plantillas de página',
                            onPressed: () {
                              showPageThumbnailsSheet(
                                context,
                                notebook: nb,
                                activePageIndex: _activePageIndex,
                                onJumpToPage: _jumpToPage,
                                onInsertBlankPage: _insertBlankPage,
                                onInsertPdfPages: _insertPdfPagesAfter,
                                onDuplicatePage: _duplicatePage,
                                onDeletePage: _deletePage,
                                onMovePage: _movePage,
                                onChangeTemplate: (idx, tpl) =>
                                    _updatePageMeta(idx, template: tpl),
                                onToggleOrientation: (idx) {
                                  final cur = nb.pages[idx].orientation;
                                  _updatePageMeta(
                                    idx,
                                    orientation:
                                        cur == PageOrientation.portrait
                                            ? PageOrientation.landscape
                                            : PageOrientation.portrait,
                                  );
                                },
                                onToggleBookmark: (idx) => _updatePageMeta(
                                  idx,
                                  isBookmarked: !nb.pages[idx].isBookmarked,
                                ),
                              );
                            },
                            icon: const Icon(
                              CupertinoIcons.square_grid_2x2,
                              size: 20,
                            ),
                          ),
                          IconButton(
                            tooltip: 'Historial de versiones (Time Machine)',
                            onPressed: () {
                              showTimeMachineSheet(
                                context,
                                notebookTitle: nb.title,
                                activePageIndex: _activePageIndex,
                                loadHistory: () => ref
                                    .read(notebookRepositoryProvider)
                                    .fetchTimeMachineHistory(notebookId: nb.id),
                                onRestore: (commitHash, pageIdx) async {
                                  final restored = await ref
                                      .read(notebookRepositoryProvider)
                                      .restoreFromTimeMachine(
                                        commitHash: commitHash,
                                        notebookId: nb.id,
                                        pageIndex: pageIdx,
                                      );
                                  if (restored != null && mounted) {
                                    setState(() => _notebook = restored);
                                    _preloadPdfBackgrounds(restored);
                                    final cur = _activePage;
                                    if (_pageHasSavedAudio(cur)) {
                                      _ensureAudioLoadedForPage(cur!);
                                    }
                                  }
                                },
                              );
                            },
                            icon: const Icon(CupertinoIcons.clock, size: 20),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // COGNITIVE LASSO FLOATING MENU (when selection active)
                  if (_selectionBbox != null && !_selectionBbox!.isEmpty)
                    Positioned(
                      left: 16,
                      right: 16,
                      bottom: 102,
                      child: Center(
                        child: CognitiveLassoMenu(
                          busy: _cognitiveBusy,
                          onConvertToLatex: _cognitiveConvertToLatex,
                          onEmbedGraphic: _cognitiveEmbedGraphic,
                          onAuditProof: _cognitiveAuditProof,
                          onDistillCard: _cognitiveDistillCard,
                          onDuplicate: _duplicateSelected,
                          onCopy: _copySelectedToClipboard,
                          onScaleUp: () =>
                              _transformSelectedStrokes(scale: 1.15),
                          onRotateRight: () =>
                              _transformSelectedStrokes(rotation: 0.261799),
                          onWidthDelta: _changeSelectedStrokeWidth,
                          onRecolor: _recolorSelected,
                          onGroup: _groupSelected,
                          onDelete: _deleteSelected,
                          onClearSelection: _clearSelection,
                        ),
                      ),
                    ),

                  // BOTTOM EDITORIAL FLOATING TOOLBAR (Apple PencilKit × Kandly HIG)
                  Positioned(
                    left: 12,
                    right: 12,
                    bottom: 14,
                    child: Center(
                      child: EditorialFloatingToolbar(
                        toolMode: _toolMode,
                        inkColor: _inkColor,
                        strokeWidth: _strokeWidth,
                        favoriteColors: _favoriteColors,
                        stylusOnly: _stylusOnly,
                        rulerVisible: _ruler.visible,
                        highlighterStraightLine: _highlighterStraightLine,
                        eraserHighlighterOnly: _eraserHighlighterOnly,
                        canUndo: activeStack?.canUndo ?? false,
                        canRedo: activeStack?.canRedo ?? false,
                        isRecordingAudio: _isRecordingAudio,
                        hasClipboard:
                            _clipboardStrokes.isNotEmpty ||
                            _clipboardObjects.isNotEmpty,
                        onSelectTool: (m) {
                          setState(() {
                            _toolMode = m;
                            if (m != CanvasToolMode.lassoFreehand &&
                                m != CanvasToolMode.lassoRect) {
                              _clearSelection();
                            }
                          });
                        },
                        onSelectColor: (c) => setState(() => _inkColor = c),
                        onSelectWidth: (w) => setState(() => _strokeWidth = w),
                        onToggleStylusOnly: () =>
                            setState(() => _stylusOnly = !_stylusOnly),
                        onToggleRuler: () => setState(
                          () => _ruler = _ruler.copyWith(
                            visible: !_ruler.visible,
                          ),
                        ),
                        onRotateRuler: (deltaRad) => setState(
                          () => _ruler = _ruler.copyWith(
                            angleRadians: _ruler.angleRadians + deltaRad,
                          ),
                        ),
                        onToggleHighlighterStraightLine: () => setState(
                          () => _highlighterStraightLine =
                              !_highlighterStraightLine,
                        ),
                        onToggleEraserHighlighterOnly: () => setState(
                          () => _eraserHighlighterOnly =
                              !_eraserHighlighterOnly,
                        ),
                        onUndo: _handleUndo,
                        onRedo: _handleRedo,
                        onToggleAudioRecord: _toggleAudioRecord,
                        onPasteClipboard: _pasteClipboardOnActivePage,
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
