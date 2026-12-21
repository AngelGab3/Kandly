import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/providers.dart';
import '../../../core/platform/apple_vision_ocr.dart';
import '../../../core/platform/device_input_defaults.dart';
import '../../../core/platform/file_picker_helper.dart';
import '../../../core/sync/smart_sync_engine.dart';
import '../../../core/theme/appearance_prefs.dart';
import '../../../core/theme/kandly_theme.dart';
import '../../../core/utils/discipline_labels.dart';
import '../../../core/widgets/kandly_anchored_popover.dart';
import '../../../core/widgets/kandly_glass_bar.dart';
import '../../../core/widgets/kandly_icons.dart';
import '../../../core/widgets/subject_dot.dart';
import '../../pomodoro/pomodoro_controller.dart';
import '../../pomodoro/pomodoro_widgets.dart';
import '../data/lecture_audio_player.dart';
import '../data/notebook_exporter.dart';
import '../data/notebook_repository.dart';
import '../domain/command_stack.dart';
import '../domain/geometry_engine.dart';
import '../domain/notebook_models.dart';
import 'cognitive_lasso_menu.dart';
import 'new_notebook_modal.dart';
import 'page_canvas_view.dart';
import 'page_thumbnails_sheet.dart';
import 'split_latex_editor_dialog.dart';
import 'structured_document_view.dart';
import 'time_machine_sheet.dart';
import 'tool_popovers.dart';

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

class _NotebookRightTabRail extends StatelessWidget {
  const _NotebookRightTabRail({
    required this.coverColor,
    required this.pageCount,
    required this.activePageIndex,
    required this.onTapIndex,
    required this.onTapPage,
    required this.onAddPage,
  });

  final Color coverColor;
  final int pageCount;
  final int activePageIndex;
  final VoidCallback onTapIndex;
  final ValueChanged<int> onTapPage;
  final VoidCallback onAddPage;

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    final inactiveBg = Color.lerp(
      coverColor,
      k.surfaceRaised,
      k.isDark ? 0.65 : 0.76,
    )!;
    final borderCol = coverColor.withValues(alpha: k.isDark ? 0.42 : 0.45);

    Widget buildTab({
      required bool active,
      required String tooltip,
      required VoidCallback onTap,
      required Widget child,
      double height = 28,
    }) {
      return Tooltip(
        message: tooltip,
        child: GestureDetector(
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            width: active ? 30 : 24,
            height: height,
            margin: const EdgeInsets.only(bottom: 3),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: active ? k.surfaceRaised : inactiveBg,
              borderRadius: const BorderRadius.horizontal(
                left: Radius.circular(8),
              ),
              border: Border(
                top: BorderSide(color: borderCol, width: active ? 1.1 : 0.7),
                left: BorderSide(color: borderCol, width: active ? 1.1 : 0.7),
                bottom: BorderSide(color: borderCol, width: active ? 1.1 : 0.7),
              ),
              boxShadow: active
                  ? [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.08),
                        blurRadius: 6,
                        offset: const Offset(-2, 1),
                      ),
                    ]
                  : null,
            ),
            child: child,
          ),
        ),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        buildTab(
          active: false,
          tooltip: 'Índice de páginas',
          onTap: onTapIndex,
          height: 30,
          child: Icon(
            CupertinoIcons.sparkles,
            size: 13,
            color: k.inkSecondary,
          ),
        ),
        for (var i = 0; i < pageCount; i++)
          buildTab(
            active: i == activePageIndex,
            tooltip: 'Página ${i + 1}',
            onTap: () => onTapPage(i),
            child: Text(
              '${i + 1}',
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: i == activePageIndex
                    ? FontWeight.w700
                    : FontWeight.w500,
                color: i == activePageIndex ? k.inkPrimary : k.inkSecondary,
              ),
            ),
          ),
        buildTab(
          active: false,
          tooltip: 'Nueva página',
          onTap: onAddPage,
          height: 26,
          child: Icon(
            CupertinoIcons.add,
            size: 12,
            color: k.inkSecondary,
          ),
        ),
      ],
    );
  }
}

/// Custom ScrollBehavior that explicitly EXCLUDES Apple Pencil (`stylus` / `invertedStylus`)
/// from scroll drag devices so writing with Apple Pencil NEVER scrolls the sheet.
class _NoStylusScrollBehavior extends MaterialScrollBehavior {
  const _NoStylusScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => const {
    PointerDeviceKind.touch,
    PointerDeviceKind.mouse,
    PointerDeviceKind.trackpad,
  };
}

/// Kandly Studio v2 Notebook Editor (CollaNote × Kandly HIG):
/// - Full-bleed US Letter paper with ZERO bottom toolbar (wrist rests freely)
/// - Compact top writing bar + collapsible slim left vertical rail
/// - Dual view: "Manuscrito" <-> "Documento Editorial" (OCR + LaTeX + export)
/// - Strict Apple Pencil no-scroll + 120 Hz zero-setState ink + exact Freehand Lasso contour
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

  // Anchored popover keys (CollaNote-style independent tools + left rail popovers)
  final GlobalKey _penBtnKey = GlobalKey();
  final GlobalKey _highlighterBtnKey = GlobalKey();
  final GlobalKey _eraserBtnKey = GlobalKey();
  final GlobalKey _lassoBtnKey = GlobalKey();
  final GlobalKey _pomodoroBtnKey = GlobalKey();
  final GlobalKey _docBtnKey = GlobalKey();
  final GlobalKey _flashcardsBtnKey = GlobalKey();
  final GlobalKey _pageMenuBtnKey = GlobalKey();
  final GlobalKey _canvasStackKey = GlobalKey();

  Timer? _visionOcrDebounce;
  final AppleVisionOcrService _visionOcr = AppleVisionOcrService();

  StudioNotebook? _notebook;
  List<PageAnchorMarker> _anchors = const [];
  bool _loading = true;
  bool _cognitiveBusy = false;
  bool _docBusy = false;
  bool _showStructuredDoc = false;
  bool _leftRailExpanded = true;

  int _activePageIndex = 0;
  AnchorBBox? _highlightBbox;

  // Tool & Ink state
  CanvasToolMode _toolMode = CanvasToolMode.fountainPen;
  CanvasToolMode _lastPenTool = CanvasToolMode.fountainPen;
  CanvasToolMode _lastEraserTool = CanvasToolMode.eraserVector;
  CanvasToolMode _lastLassoTool = CanvasToolMode.lassoFreehand;
  Color _inkColor = const Color(0xFF1A1816);
  Color _highlighterColor = const Color(0xFFF2C94C);
  double _strokeWidth = 2.8;
  double _inkOpacity = 1.0;
  double _highlighterWidth = 5.5;
  double _highlighterOpacity = 0.85;
  double _eraserRadius = 16.0;
  bool _stylusOnly = false;
  bool _didInitDeviceDefault = false;
  bool _highlighterStraightLine = false;
  bool _eraserHighlighterOnly = false;
  RulerOverlayState _ruler = const RulerOverlayState();

  // Lasso selection & clipboard (preserves exact freehand contour!)
  String? _selectionPageId;
  Set<String> _selectedStrokeIds = const {};
  Set<String> _selectedObjectIds = const {};
  Rect? _selectionBbox;
  List<Offset> _selectionPolygon = const [];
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
      final prefStylus = ref.read(defaultStylusOnlyProvider);
      _stylusOnly = prefStylus || shouldDefaultToPencil(context);
    }
  }

  @override
  void dispose() {
    _visionOcrDebounce?.cancel();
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
        final active =
            doc.pages[_activePageIndex.clamp(0, doc.pages.length - 1)];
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

  String get _currentStructuredDocMarkdown {
    final nb = _notebook;
    if (nb == null) return '';
    if (nb.structuredDocMarkdown.trim().isNotEmpty) {
      return nb.structuredDocMarkdown;
    }
    final active = _activePage;
    if (active != null && active.structuredDocMarkdown.trim().isNotEmpty) {
      return active.structuredDocMarkdown;
    }
    final pageDocs = nb.pages
        .map((p) => p.structuredDocMarkdown.trim())
        .where((s) => s.isNotEmpty)
        .toList();
    return pageDocs.join('\n\n---\n\n');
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
    // Schedule 3s debounced incremental Google Drive sync
    ref.read(smartSyncProvider.notifier).scheduleDebouncedSync();
    // Schedule lightweight on-device Apple Vision OCR indexing for offline search
    if (ref.read(appleVisionAutoOcrProvider) && outcome.page.strokes.isNotEmpty) {
      _scheduleVisionOcrIndex(updatedNb, outcome.page);
    }
  }

  void _scheduleVisionOcrIndex(StudioNotebook nb, NotebookPage page) {
    _visionOcrDebounce?.cancel();
    _visionOcrDebounce = Timer(const Duration(milliseconds: 4500), () async {
      if (!mounted) return;
      try {
        final png = await rasterizeNotebookPageToPng(
          page,
          theme: context.kandly,
          pdfBackgroundBytes: _pdfPageCache[page.id],
          scale: 1.5,
        );
        final text = await ref
            .read(notebookRepositoryProvider)
            .indexPageLocallyWithVision(
              notebook: nb,
              page: page,
              pagePngBytes: png,
            );
        if (text != null && text.isNotEmpty && mounted && _notebook != null) {
          setState(() {
            _notebook = _notebook!.copyWith(
              pages: [
                for (final p in _notebook!.pages)
                  p.id == page.id ? p.copyWith(ocrMarkdown: text) : p,
              ],
            );
          });
        }
      } catch (_) {}
    });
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

  // ---------------- Structured Editorial Document Conversion & Export ----------------

  Future<void> _convertToStructuredDocument({
    required bool fullNotebook,
    EditorialDocumentMode? modeOverride,
  }) async {
    final nb = _notebook;
    final active = _activePage;
    if (nb == null || active == null) return;
    final EditorialDocumentMode mode =
        modeOverride ?? ref.read(editorialDocModeProvider);

    setState(() {
      _showStructuredDoc = true;
      _docBusy = true;
    });
    try {
      final theme = context.kandly;
      final pngs = <Uint8List>[];
      final targetPages = fullNotebook ? nb.pages.take(6).toList() : [active];
      for (final p in targetPages) {
        pngs.add(
          await rasterizeNotebookPageToPng(
            p,
            theme: theme,
            pdfBackgroundBytes: _pdfPageCache[p.id],
            scale: 2.5,
            highContrastOcr: true,
          ),
        );
      }

      final graphicTheme = ref.read(effectiveGraphicsThemeIdProvider).wire;
      final res = await ref
          .read(notebookRepositoryProvider)
          .generateStructuredDocument(
            notebook: nb,
            pageId: fullNotebook ? null : active.id,
            pagePngs: pngs,
            mode: mode,
            themeMode: graphicTheme,
          );
      if (!mounted) return;
      final updatedPages = fullNotebook
          ? nb.pages
          : [
              for (final p in nb.pages)
                p.id == active.id
                    ? p.copyWith(structuredDocMarkdown: res.markdown)
                    : p,
            ];
      setState(() {
        _notebook = nb.copyWith(
          structuredDocMarkdown: res.markdown,
          pages: updatedPages,
        );
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            res.source == 'apple_vision_local'
                ? 'Documento transcrito localmente con Apple Vision (sin consumir API).'
                : res.source == 'offline_local'
                ? 'Documento estructurado creado localmente. Conecta tu Mac en Ajustes para enriquecer con LaTeX y SVG.'
                : 'Documento "${mode.label}" generado correctamente.',
          ),
        ),
      );
    } catch (err) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al generar Documento Editorial: $err')),
        );
      }
    } finally {
      if (mounted) setState(() => _docBusy = false);
    }
  }

  Future<void> _saveEditedStructuredDoc(String markdown) async {
    final nb = _notebook;
    if (nb == null) return;
    final updated = nb.copyWith(structuredDocMarkdown: markdown);
    setState(() => _notebook = updated);
    await ref.read(notebookRepositoryProvider).updateNotebookMetadata(updated);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Documento editorial guardado.')),
      );
    }
  }

  Future<void> _generateFlashcardsNowForNotebook({
    bool currentPageOnly = false,
    int maxCards = 4,
  }) async {
    final nb = _notebook;
    final active = _activePage;
    if (nb == null) return;
    setState(() => _cognitiveBusy = true);
    try {
      final graphicTheme = ref.read(effectiveGraphicsThemeIdProvider).wire;
      final res = await ref
          .read(notebookRepositoryProvider)
          .generateFlashcardsNow(
            notebookIds: [nb.id],
            pageId: currentPageOnly ? active?.id : null,
            maxCardsPerNotebook: maxCards,
            themeMode: graphicTheme,
          );
      ref.invalidate(libraryCardsProvider);
      ref.invalidate(homeMetricsProvider);
      ref.invalidate(dueCardsPreviewProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(res.message)),
        );
      }
    } catch (err) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error generando flashcards: $err')),
        );
      }
    } finally {
      if (mounted) setState(() => _cognitiveBusy = false);
    }
  }

  Future<void> _showExportSheet() async {
    final nb = _notebook;
    if (nb == null) return;
    final k = context.kandly;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: k.surfaceRaised,
      shape: const ContinuousRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: k.borderStrong,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text('Exportar "${nb.title}"', style: Theme.of(ctx).textTheme.titleLarge),
              const SizedBox(height: 12),
              ListTile(
                leading: const Icon(CupertinoIcons.doc_fill),
                title: const Text('PDF Vectorial Tamaño Carta (.pdf)'),
                subtitle: const Text('100% offline con tus trazos y objetos'),
                onTap: () async {
                  Navigator.of(ctx).pop();
                  final bytes = NotebookExporter.toVectorPdfBytes(nb);
                  final name = NotebookExporter.safeFilename(nb.title, 'pdf');
                  final ok = await saveExportFileBytes(
                    filename: name,
                    bytes: bytes,
                    mimeType: 'application/pdf',
                  );
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(ok ? 'Exportado $name' : 'Exportación cancelada.')),
                    );
                  }
                },
              ),
              ListTile(
                leading: const Icon(CupertinoIcons.doc_plaintext),
                title: const Text('Documento Markdown + LaTeX (.md)'),
                subtitle: const Text('Compatible con Obsidian y Notion'),
                onTap: () async {
                  Navigator.of(ctx).pop();
                  final md = NotebookExporter.toMarkdown(nb);
                  final name = NotebookExporter.safeFilename(nb.title, 'md');
                  final ok = await saveExportFileBytes(
                    filename: name,
                    bytes: Uint8List.fromList(utf8.encode(md)),
                    mimeType: 'text/markdown',
                  );
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(ok ? 'Exportado $name' : 'Exportación cancelada.')),
                    );
                  }
                },
              ),
              ListTile(
                leading: const Icon(CupertinoIcons.chevron_left_slash_chevron_right),
                title: const Text('Documento LaTeX compilable (.tex)'),
                subtitle: const Text('Listo para pdflatex / Overleaf'),
                onTap: () async {
                  Navigator.of(ctx).pop();
                  final tex = NotebookExporter.toLatex(nb);
                  final name = NotebookExporter.safeFilename(nb.title, 'tex');
                  final ok = await saveExportFileBytes(
                    filename: name,
                    bytes: Uint8List.fromList(utf8.encode(tex)),
                    mimeType: 'application/x-tex',
                  );
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(ok ? 'Exportado $name' : 'Exportación cancelada.')),
                    );
                  }
                },
              ),
              ListTile(
                leading: const Icon(CupertinoIcons.share),
                title: const Text('Paquete Kandly editable (.knote.json)'),
                subtitle: const Text('Comparte este cuaderno con amigos sin perder trazos'),
                onTap: () async {
                  Navigator.of(ctx).pop();
                  final bytes = NotebookExporter.toKnoteJsonBytes(nb);
                  final name = NotebookExporter.safeFilename(nb.title, 'knote.json');
                  final ok = await saveExportFileBytes(
                    filename: name,
                    bytes: bytes,
                    mimeType: 'application/json',
                  );
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(ok ? 'Exportado $name' : 'Exportación cancelada.')),
                    );
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------------- Page Management ----------------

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
    if (picked == null) return;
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
      if (cachedPdf != null) _pdfPageCache[dupId] = cachedPdf;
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

  Future<void> _deletePages(Set<String> pageIds) async {
    final nb = _notebook;
    if (nb == null || pageIds.isEmpty || nb.pages.length <= 1) return;
    final remaining = nb.pages.where((p) => !pageIds.contains(p.id)).toList();
    if (remaining.isEmpty) return;
    final deletedIds = nb.pages
        .where((p) => pageIds.contains(p.id))
        .map((p) => p.id)
        .toList();
    if (deletedIds.isEmpty) return;

    final reindexed = [
      for (var i = 0; i < remaining.length; i++)
        remaining[i].copyWith(pageIndex: i),
    ];
    final updatedNb = nb.copyWith(
      pages: reindexed,
      pageCount: reindexed.length,
    );
    setState(() {
      for (final id in deletedIds) {
        _pdfPageCache.remove(id);
      }
      _notebook = updatedNb;
      _activePageIndex = _activePageIndex.clamp(0, reindexed.length - 1);
    });
    await ref
        .read(notebookRepositoryProvider)
        .saveWholeNotebookAndEnqueueOps(
          notebook: updatedNb,
          createSnapshot: true,
          ops: [
            for (final id in deletedIds)
              NotebookOp(
                clientOpId: _uid('op_pdel'),
                notebookId: nb.id,
                pageId: id,
                opType: 'page_delete',
                payload: {'page_id': id},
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

    if (orientation != null && orientation != p.orientation) {
      final reflowed = reflowPageForOrientation(p, orientation).copyWith(
        template: template ?? p.template,
        isBookmarked: isBookmarked ?? p.isBookmarked,
      );
      final stack = _stackForPage(p.id);
      final forwardOps = <NotebookOp>[
        NotebookOp(
          clientOpId: _uid('op_pmeta'),
          notebookId: nb.id,
          pageId: p.id,
          opType: 'page_meta',
          payload: {
            'template': reflowed.template.wire,
            'orientation': reflowed.orientation.wire,
            'is_bookmarked': reflowed.isBookmarked,
          },
        ),
        for (final s in reflowed.strokes)
          NotebookOp(
            clientOpId: _uid('op_stroke_reflow'),
            notebookId: nb.id,
            pageId: p.id,
            opType: 'stroke_upsert',
            payload: s.toJson(),
          ),
        for (final o in reflowed.objects)
          NotebookOp(
            clientOpId: _uid('op_obj_reflow'),
            notebookId: nb.id,
            pageId: p.id,
            opType: 'object_upsert',
            payload: o.toJson(),
          ),
      ];
      final backwardOps = <NotebookOp>[
        NotebookOp(
          clientOpId: _uid('op_pmeta_rev'),
          notebookId: nb.id,
          pageId: p.id,
          opType: 'page_meta',
          payload: {
            'template': p.template.wire,
            'orientation': p.orientation.wire,
            'is_bookmarked': p.isBookmarked,
          },
        ),
        for (final s in p.strokes)
          NotebookOp(
            clientOpId: _uid('op_stroke_rev'),
            notebookId: nb.id,
            pageId: p.id,
            opType: 'stroke_upsert',
            payload: s.toJson(),
          ),
        for (final o in p.objects)
          NotebookOp(
            clientOpId: _uid('op_obj_rev'),
            notebookId: nb.id,
            pageId: p.id,
            opType: 'object_upsert',
            payload: o.toJson(),
          ),
      ];
      final cmd = PageEditCommand(
        description: 'Cambiar orientación de página',
        apply: (_) => reflowed,
        revert: (_) => p,
        forwardOps: forwardOps,
        backwardOps: backwardOps,
      );
      final outcome = stack.execute(p, cmd);
      final updatedNb = nb.copyWith(
        pages: [
          for (var i = 0; i < nb.pages.length; i++)
            i == index ? outcome.page : nb.pages[i],
        ],
      );
      setState(() => _notebook = updatedNb);
      await ref
          .read(notebookRepositoryProvider)
          .savePageAndEnqueueOps(
            notebook: updatedNb,
            updatedPage: outcome.page,
            ops: outcome.ops,
          );
      return;
    }

    final updated = p.copyWith(
      template: template ?? p.template,
      orientation: orientation ?? p.orientation,
      isBookmarked: isBookmarked ?? p.isBookmarked,
    );
    final updatedNb = nb.copyWith(
      pages: [
        for (var i = 0; i < nb.pages.length; i++)
          i == index ? updated : nb.pages[i],
      ],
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
              label: const Text('Portapapeles'),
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
      if (picked == null || !mounted) return;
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
      if (!mounted) return;
      setState(() => _toolMode = _lastPenTool);
      return;
    }

    if (type == CanvasObjectType.latex) {
      final submitted = await showSplitLatexEditorDialog(
        context,
        contextHint: nb.title,
      );
      if (submitted == null || submitted.isEmpty || !mounted) return;
      final tightSize = estimateTightLatexBoxSize(submitted);
      final obj = CanvasObject(
        id: generateStudioUuid(),
        pageId: page.id,
        objectType: CanvasObjectType.latex,
        x: pos.dx.clamp(16.0, math.max(16.0, page.width - tightSize.width - 12)),
        y: pos.dy.clamp(16.0, math.max(16.0, page.height - tightSize.height - 12)),
        width: tightSize.width,
        height: tightSize.height,
        data: {'latex': submitted},
      );
      await _commitPageCommand(
        page,
        PageCommands.upsertObject(
          notebookId: nb.id,
          pageId: page.id,
          nextObject: obj,
        ),
      );
      if (!mounted) return;
      setState(() => _toolMode = _lastPenTool);
      return;
    }

    final submitted = await showDialog<String>(
      context: context,
      builder: (_) => const _TextPromptDialog(
        title: 'Caja de texto',
        hintText: 'Escribe tu nota o comentario…',
        confirmLabel: 'Insertar',
        maxLines: 4,
      ),
    );
    if (submitted == null || submitted.isEmpty || !mounted) return;

    final obj = CanvasObject(
      id: generateStudioUuid(),
      pageId: page.id,
      objectType: type,
      x: pos.dx.clamp(16.0, page.width - 280),
      y: pos.dy.clamp(16.0, page.height - 90),
      width: 280,
      height: 84,
      data: {'text': submitted},
    );
    await _commitPageCommand(
      page,
      PageCommands.upsertObject(
        notebookId: nb.id,
        pageId: page.id,
        nextObject: obj,
      ),
    );
    if (!mounted) return;
    setState(() => _toolMode = _lastPenTool);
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
      _selectionPolygon = const [];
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
    String? updated;
    if (isLatex) {
      updated = await showSplitLatexEditorDialog(
        context,
        initialLatex: initial,
        contextHint: nb.title,
        isEditing: true,
      );
    } else {
      updated = await showDialog<String>(
        context: context,
        builder: (_) => _TextPromptDialog(
          title: 'Editar texto',
          initialText: initial,
          confirmLabel: 'Guardar',
          maxLines: 5,
        ),
      );
    }
    if (updated == null || updated.isEmpty || updated == initial || !mounted) {
      return;
    }
    final tightSize = isLatex ? estimateTightLatexBoxSize(updated) : null;
    final next = obj.copyWith(
      width: tightSize != null && obj.data['manual_size'] != true
          ? tightSize.width
          : obj.width,
      height: tightSize != null && obj.data['manual_size'] != true
          ? tightSize.height
          : obj.height,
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
    // Shift preserved freehand contour by delta so it stays glued to the moved strokes!
    final shiftedPoly = _selectionPolygon.isNotEmpty
        ? [for (final pt in _selectionPolygon) pt + delta]
        : const <Offset>[];
    if (nextBox != null && mounted) {
      setState(() {
        _selectionBbox = nextBox;
        if (scale == 1.0 && rotation == 0.0) {
          _selectionPolygon = shiftedPoly;
        }
      });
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
      _selectionPolygon = [
        for (final pt in _selectionPolygon) pt + const Offset(28, 28),
      ];
    });
  }

  Future<void> _cutSelectedToClipboard() async {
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
    await _deleteSelected();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Selección cortada. Pulsa Pegar en cualquier página.'),
        ),
      );
    }
  }

  Future<void> _recognizeSelectionLocalVision() async {
    final nb = _notebook;
    final page = _selectionPage;
    final box = _selectionBbox;
    if (nb == null || page == null || box == null) return;
    setState(() => _cognitiveBusy = true);
    try {
      final png = await _rasterizeCurrentLasso();
      if (png == null) return;
      final res = await _visionOcr.recognizePngBytes(
        png,
        languages: nb.language == 'en'
            ? const ['en-US', 'es-ES']
            : const ['es-ES', 'en-US'],
      );
      if (res == null || !res.isNotEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Apple Vision local no detectó texto claro en esta selección.',
              ),
            ),
          );
        }
        return;
      }
      final txtObj = CanvasObject(
        id: generateStudioUuid(),
        pageId: page.id,
        objectType: CanvasObjectType.text,
        x: box.left.clamp(16.0, page.width - 280),
        y: (box.bottom + 10).clamp(16.0, page.height - 90),
        width: box.width.clamp(180.0, 380.0),
        height: 76.0,
        data: {'text': res.text},
      );
      await _commitPageCommand(
        page,
        PageCommands.upsertObject(
          notebookId: nb.id,
          pageId: page.id,
          nextObject: txtObj,
        ),
      );
      _clearSelection();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Texto reconocido localmente con Apple Vision.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _cognitiveBusy = false);
    }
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
            x: (ob.x + 20)
                .clamp(0.0, (page.width - ob.width).clamp(0.0, page.width)),
            y: (ob.y + 20)
                .clamp(0.0, (page.height - ob.height).clamp(0.0, page.height)),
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

    final result = await showDialog<_EmbedGraphicResult>(
      context: context,
      builder: (_) => const _EmbedGraphicDialog(),
    );
    if (result == null || result.prompt.isEmpty || !mounted) return;

    final themeMode = ref.read(effectiveGraphicsThemeIdProvider).wire;
    setState(() => _cognitiveBusy = true);
    try {
      final res = await ref
          .read(notebookRepositoryProvider)
          .compileGraphicForLasso(
            notebookId: nb.id,
            pageId: page.id,
            promptOrLatex: result.prompt,
            engine: result.engine,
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
      ref.invalidate(libraryCardsProvider);
      ref.invalidate(homeMetricsProvider);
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
    if (_loadedAudioPageId == page.id && _hasLoadedAudio) return true;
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

  Future<void> _clearActivePageStrokes() async {
    final nb = _notebook;
    final page = _activePage;
    if (nb == null || page == null || page.strokes.isEmpty) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Limpiar trazos de la página'),
        content: Text(
          'Se borrarán ${page.strokes.length} trazo(s) de la página ${page.pageIndex + 1}. Podrás deshacerlo.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: context.kandly.danger,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Limpiar'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _commitPageCommand(
      page,
      PageCommands.replaceStrokes(
        notebookId: nb.id,
        pageId: page.id,
        removed: List<InkStroke>.from(page.strokes),
        added: const [],
        description: 'Limpiar página',
      ),
    );
  }

  void _openPenPopover() {
    showPenToolPopover(
      context: context,
      anchorKey: _penBtnKey,
      currentPenTool: _lastPenTool,
      currentColor: _inkColor,
      currentWidth: _strokeWidth,
      currentOpacity: _inkOpacity,
      onSelectPenTool: (m) {
        setState(() {
          _lastPenTool = m;
          _toolMode = m;
          _showStructuredDoc = false;
        });
      },
      onSelectColor: (c) => setState(() => _inkColor = c),
      onSelectWidth: (w) => setState(() => _strokeWidth = w),
      onSelectOpacity: (op) => setState(() => _inkOpacity = op),
      onPickEyedropper: () => _selectTool(CanvasToolMode.eyedropper),
      onAddToFavorites: () {
        ref.read(favoriteInkColorsProvider.notifier).addFavorite(_inkColor);
      },
    );
  }

  void _openHighlighterPopover() {
    showHighlighterToolPopover(
      context: context,
      anchorKey: _highlighterBtnKey,
      currentColor: _highlighterColor,
      currentWidth: _highlighterWidth,
      currentOpacity: _highlighterOpacity,
      straightLine: _highlighterStraightLine,
      onSelectColor: (c) => setState(() => _highlighterColor = c),
      onSelectWidth: (w) => setState(() => _highlighterWidth = w),
      onSelectOpacity: (op) => setState(() => _highlighterOpacity = op),
      onToggleStraightLine: (v) =>
          setState(() => _highlighterStraightLine = v),
    );
  }

  void _openEraserPopover() {
    showEraserToolPopover(
      context: context,
      anchorKey: _eraserBtnKey,
      currentEraserMode: _lastEraserTool,
      highlighterOnly: _eraserHighlighterOnly,
      eraserRadius: _eraserRadius,
      onSelectEraserMode: (m) {
        setState(() {
          _lastEraserTool = m;
          _toolMode = m;
          _showStructuredDoc = false;
        });
      },
      onToggleHighlighterOnly: (v) =>
          setState(() => _eraserHighlighterOnly = v),
      onChangeRadius: (r) => setState(() => _eraserRadius = r),
      onClearPage: _clearActivePageStrokes,
    );
  }

  void _openLassoPopover() {
    showLassoToolPopover(
      context: context,
      anchorKey: _lassoBtnKey,
      currentLassoMode: _lastLassoTool,
      hasClipboard:
          _clipboardStrokes.isNotEmpty || _clipboardObjects.isNotEmpty,
      onSelectLassoMode: (m) {
        setState(() {
          _lastLassoTool = m;
          _toolMode = m;
          _showStructuredDoc = false;
        });
      },
      onPasteClipboard: _pasteClipboardOnActivePage,
    );
  }

  /// Computes the viewport-relative position directly ABOVE the active Lasso selection
  /// so the compact contextual toolbar floats right over what the user circled.
  Offset? _computeLassoMenuAnchorOffset(BoxConstraints stackConstraints) {
    final pageId = _selectionPageId;
    final box = _selectionBbox;
    if (pageId == null || box == null || box.isEmpty) return null;
    final pageCtx = _keyForPage(pageId).currentContext;
    final stackCtx = _canvasStackKey.currentContext;
    if (pageCtx == null || stackCtx == null) return null;
    final pageRender = pageCtx.findRenderObject() as RenderBox?;
    final stackRender = stackCtx.findRenderObject() as RenderBox?;
    if (pageRender == null ||
        stackRender == null ||
        !pageRender.hasSize ||
        !stackRender.hasSize) {
      return null;
    }
    final selTopCenterGlobal = pageRender.localToGlobal(
      Offset(box.center.dx, box.top),
    );
    final selInStack = stackRender.globalToLocal(selTopCenterGlobal);
    const estW = 460.0;
    const estH = 52.0;
    final left = (selInStack.dx - estW * 0.5).clamp(
      12.0,
      (stackConstraints.maxWidth - estW - 12.0).clamp(12.0, double.infinity),
    );
    final top = (selInStack.dy - estH - 14.0).clamp(
      10.0,
      (stackConstraints.maxHeight - 120.0).clamp(10.0, double.infinity),
    );
    return Offset(left, top);
  }

  String _formatMs(int ms) {
    final secs = (ms / 1000).floor();
    final m = secs ~/ 60;
    final s = secs % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  void _openThumbnails(StudioNotebook nb) {
    showPageThumbnailsSheet(
      context,
      notebook: nb,
      activePageIndex: _activePageIndex,
      onJumpToPage: _jumpToPage,
      onInsertBlankPage: _insertBlankPage,
      onInsertPdfPages: _insertPdfPagesAfter,
      onDuplicatePage: _duplicatePage,
      onDeletePage: _deletePage,
      onDeletePages: _deletePages,
      onMovePage: _movePage,
      onChangeTemplate: (idx, tpl) => _updatePageMeta(idx, template: tpl),
      onToggleOrientation: (idx) {
        final cur = nb.pages[idx].orientation;
        _updatePageMeta(
          idx,
          orientation: cur == PageOrientation.portrait
              ? PageOrientation.landscape
              : PageOrientation.portrait,
        );
      },
      onToggleBookmark: (idx) => _updatePageMeta(
        idx,
        isBookmarked: !nb.pages[idx].isBookmarked,
      ),
    );
  }

  void _openTimeMachine(StudioNotebook nb) {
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
  }

  static bool _isPenTool(CanvasToolMode mode) =>
      mode == CanvasToolMode.fountainPen ||
      mode == CanvasToolMode.technicalPen ||
      mode == CanvasToolMode.brush ||
      mode == CanvasToolMode.pencil ||
      mode == CanvasToolMode.dottedPen ||
      mode == CanvasToolMode.dashedPen ||
      mode == CanvasToolMode.outlinePen;

  Future<void> _confirmAndDeleteCurrentPage(StudioNotebook nb) async {
    if (nb.pages.length <= 1) return;
    final page = nb.pages[_activePageIndex.clamp(0, nb.pages.length - 1)];
    if (page.strokes.isNotEmpty || page.objects.isNotEmpty) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: context.kandly.surfaceRaised,
          title: Text('Eliminar página ${page.pageIndex + 1}'),
          content: const Text(
            'Esta página tiene trazos u objetos guardados. ¿Deseas eliminarla?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: context.kandly.danger,
              ),
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Eliminar'),
            ),
          ],
        ),
      );
      if (ok != true || !mounted) return;
    }
    await _deletePage(page.pageIndex);
  }

  void _openPageOptionsPopover(StudioNotebook nb) {
    final active = _activePage;
    if (active == null) return;
    final canDelete = nb.pages.length > 1;
    showKandlyAnchoredPopover<void>(
      context: context,
      anchorKey: _pageMenuBtnKey,
      direction: PopoverDirection.below,
      maxWidth: 276,
      maxHeight: 380,
      builder: (ctx) {
        final k = ctx.kandly;
        final tt = Theme.of(ctx).textTheme;
        return Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Página ${active.pageIndex + 1} de ${nb.pages.length}',
                style: tt.titleSmall?.copyWith(color: k.inkPrimary),
              ),
              const SizedBox(height: 8),
              ListTile(
                dense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 6),
                leading: Icon(CupertinoIcons.add_circled, size: 18, color: k.accentInk),
                title: const Text('Añadir hoja después'),
                onTap: () {
                  Navigator.of(ctx).pop();
                  _insertBlankPage(_activePageIndex);
                },
              ),
              ListTile(
                dense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 6),
                leading: Icon(CupertinoIcons.doc_on_doc, size: 18, color: k.inkSecondary),
                title: const Text('Duplicar esta hoja'),
                onTap: () {
                  Navigator.of(ctx).pop();
                  _duplicatePage(_activePageIndex);
                },
              ),
              ListTile(
                dense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 6),
                leading: Icon(
                  CupertinoIcons.trash,
                  size: 18,
                  color: canDelete ? k.danger : k.inkMuted,
                ),
                title: Text(
                  'Eliminar esta hoja',
                  style: TextStyle(
                    color: canDelete ? k.danger : k.inkMuted,
                  ),
                ),
                subtitle: canDelete
                    ? null
                    : const Text(
                        'Debe quedar al menos 1 hoja',
                        style: TextStyle(fontSize: 11),
                      ),
                enabled: canDelete,
                onTap: canDelete
                    ? () {
                        Navigator.of(ctx).pop();
                        _confirmAndDeleteCurrentPage(nb);
                      }
                    : null,
              ),
              Divider(height: 12, color: k.borderSubtle),
              Text('Plantilla', style: tt.labelSmall),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final tpl in PaperTemplate.values)
                    ChoiceChip(
                      label: Text(tpl.label, style: const TextStyle(fontSize: 11.5)),
                      selected: active.template == tpl,
                      onSelected: (_) {
                        Navigator.of(ctx).pop();
                        _updatePageMeta(_activePageIndex, template: tpl);
                      },
                    ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  void _selectTool(CanvasToolMode mode) {
    HapticFeedback.selectionClick();
    setState(() {
      _toolMode = mode;
      if (_isPenTool(mode)) {
        _lastPenTool = mode;
      } else if (mode == CanvasToolMode.eraserVector ||
          mode == CanvasToolMode.eraserPartial) {
        _lastEraserTool = mode;
      } else if (mode == CanvasToolMode.lassoFreehand ||
          mode == CanvasToolMode.lassoRect) {
        _lastLassoTool = mode;
      }
      if (mode != CanvasToolMode.lassoFreehand &&
          mode != CanvasToolMode.lassoRect) {
        _clearSelection();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    final textTheme = Theme.of(context).textTheme;
    final nb = _notebook;
    final activePage = _activePage;
    final activeStack = activePage != null ? _stackForPage(activePage.id) : null;
    final autoShapeEnabled = ref.watch(autoShapeEnabledProvider);
    final holdToSnapDuration = ref.watch(holdToSnapDurationProvider);
    final stabilizerLevel = ref.watch(strokeStabilizerProvider);
    final writingSoundEnabled = ref.watch(writingSoundEnabledProvider);
    final writingSoundVolume = ref.watch(writingSoundVolumeProvider);
    final writingSoundTexture = ref.watch(writingSoundTextureProvider);
    final favoriteColors = ref.watch(favoriteInkColorsProvider);
    final editorialDocMode = ref.watch(editorialDocModeProvider);
    final pomoState = ref.watch(pomodoroProvider);
    final isPanMode = _toolMode == CanvasToolMode.pan;
    final isPenActive = !_showStructuredDoc && _isPenTool(_toolMode);
    final isHighlighterActive =
        !_showStructuredDoc && _toolMode == CanvasToolMode.highlighter;
    final isEraserActive =
        !_showStructuredDoc &&
        (_toolMode == CanvasToolMode.eraserVector ||
            _toolMode == CanvasToolMode.eraserPartial);
    final isLassoActive =
        !_showStructuredDoc &&
        (_toolMode == CanvasToolMode.lassoFreehand ||
            _toolMode == CanvasToolMode.lassoRect);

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
            : Column(
                children: [
                  // SINGLE-ROW COZY PASTEL TOP CAPSULE BAR (keeps bottom 100% clear for wrist!)
                  KandlyGlassBar(
                    topBorder: false,
                    bottomBorder: true,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    child: Row(
                      children: [
                        // Left: Back, Thumbnails, Compact Title/Page Pill, Undo, Redo
                        IconButton(
                          tooltip: 'Volver a Cuadernos',
                          onPressed: () => context.go('/notebooks'),
                          icon: const Icon(
                            CupertinoIcons.chevron_back,
                            size: 19,
                          ),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                            minWidth: 32,
                            minHeight: 34,
                          ),
                          visualDensity: VisualDensity.compact,
                        ),
                        IconButton(
                          tooltip: 'Miniaturas y plantillas de página',
                          onPressed: () => _openThumbnails(nb),
                          icon: const Icon(
                            CupertinoIcons.line_horizontal_3,
                            size: 19,
                          ),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                            minWidth: 32,
                            minHeight: 34,
                          ),
                          visualDensity: VisualDensity.compact,
                        ),
                        Container(
                          constraints: const BoxConstraints(maxWidth: 148),
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: k.peachTint.withValues(
                              alpha: k.isDark ? 0.55 : 0.72,
                            ),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: k.accent.withValues(alpha: 0.2),
                            ),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  SubjectDot(
                                    subjectArea: nb.subjectArea,
                                    showLabel: false,
                                    dotSize: 6,
                                  ),
                                  if (humanSubjectLabel(
                                    nb.subjectArea,
                                  ).isNotEmpty)
                                    const SizedBox(width: 4),
                                  Flexible(
                                    child: Text(
                                      nb.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: textTheme.labelSmall?.copyWith(
                                        color: k.inkPrimary,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 11.5,
                                        height: 1.15,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              InkWell(
                                key: _pageMenuBtnKey,
                                borderRadius: BorderRadius.circular(6),
                                onTap: () => _openPageOptionsPopover(nb),
                                child: Padding(
                                  padding: const EdgeInsets.only(top: 1),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        'Pág. ${_activePageIndex + 1} de ${nb.pages.length}',
                                        style: textTheme.labelSmall?.copyWith(
                                          color: k.inkSecondary,
                                          fontWeight: FontWeight.w600,
                                          fontSize: 10,
                                          height: 1.15,
                                          fontFeatures: const [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 2),
                                      Icon(
                                        CupertinoIcons.chevron_down,
                                        size: 9.5,
                                        color: k.inkMuted,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (_isRecordingAudio ||
                            _isAudioPlaying ||
                            _pageHasSavedAudio(activePage)) ...[
                          InkWell(
                            borderRadius: BorderRadius.circular(999),
                            onTap: () async {
                              if (_isRecordingAudio) {
                                await _toggleAudioRecord();
                              } else if (_isAudioPlaying) {
                                await _audioPlayer.pause();
                                setState(() => _isAudioPlaying = false);
                              } else if (activePage != null) {
                                final ok = await _ensureAudioLoadedForPage(
                                  activePage,
                                );
                                if (!ok) return;
                                await _audioPlayer.play();
                                if (mounted) {
                                  setState(
                                    () =>
                                        _isAudioPlaying = _audioPlayer.isPlaying,
                                  );
                                }
                              }
                            },
                            child: Container(
                              margin: const EdgeInsets.only(right: 2),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 3,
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
                                    size: 10,
                                    color: _isRecordingAudio
                                        ? k.danger
                                        : k.accentInk,
                                  ),
                                  const SizedBox(width: 3),
                                  Text(
                                    _formatMs(
                                      _isRecordingAudio
                                          ? _recordingElapsedMs
                                          : (_audioPlaybackMs ?? 0),
                                    ),
                                    style: textTheme.labelSmall?.copyWith(
                                      fontSize: 10,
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
                        ],
                        IconButton(
                          tooltip: 'Deshacer',
                          onPressed: (activeStack?.canUndo ?? false)
                              ? _handleUndo
                              : null,
                          icon: const Icon(
                            CupertinoIcons.arrow_uturn_left,
                            size: 17,
                          ),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                            minWidth: 30,
                            minHeight: 34,
                          ),
                          visualDensity: VisualDensity.compact,
                        ),
                        IconButton(
                          tooltip: 'Rehacer',
                          onPressed: (activeStack?.canRedo ?? false)
                              ? _handleRedo
                              : null,
                          icon: const Icon(
                            CupertinoIcons.arrow_uturn_right,
                            size: 17,
                          ),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                            minWidth: 30,
                            minHeight: 34,
                          ),
                          visualDensity: VisualDensity.compact,
                        ),
                        const SizedBox(width: 4),

                        // Center: Primary Ink Tools Capsule (scrollable on compact screens)
                        Expanded(
                          child: Center(
                            child: SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: k.surfaceSunken.withValues(
                                    alpha: k.isDark ? 0.85 : 0.9,
                                  ),
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(color: k.borderSubtle),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                  _TopToolIcon(
                                    key: _penBtnKey,
                                    glyphWidget: KandlyGlyphIcon(
                                      glyph: switch (_lastPenTool) {
                                        CanvasToolMode.technicalPen =>
                                          KandlyGlyph.technicalPen,
                                        CanvasToolMode.brush =>
                                          KandlyGlyph.brushPen,
                                        CanvasToolMode.pencil =>
                                          KandlyGlyph.graphitePencil,
                                        _ => KandlyGlyph.fountainPen,
                                      },
                                      size: 20,
                                      color: isPenActive
                                          ? k.accentInk
                                          : k.inkSecondary,
                                      accentColor: _inkColor,
                                    ),
                                    tooltip: 'Pluma estilográfica (presión)',
                                    selected: isPenActive,
                                    accentDot: _inkColor,
                                    onTap: () {
                                      if (isPenActive) {
                                        _openPenPopover();
                                      } else {
                                        setState(
                                          () => _showStructuredDoc = false,
                                        );
                                        _selectTool(_lastPenTool);
                                      }
                                    },
                                    onLongPress: _openPenPopover,
                                  ),
                                  _TopToolIcon(
                                    key: _highlighterBtnKey,
                                    glyphWidget: KandlyGlyphIcon(
                                      glyph: KandlyGlyph.highlighter,
                                      size: 20,
                                      color: isHighlighterActive
                                          ? k.accentInk
                                          : k.inkSecondary,
                                      accentColor: _highlighterColor,
                                    ),
                                    tooltip: 'Resaltador',
                                    selected: isHighlighterActive,
                                    accentDot: _highlighterColor,
                                    onTap: () {
                                      if (isHighlighterActive) {
                                        _openHighlighterPopover();
                                      } else {
                                        setState(
                                          () => _showStructuredDoc = false,
                                        );
                                        _selectTool(CanvasToolMode.highlighter);
                                      }
                                    },
                                    onLongPress: _openHighlighterPopover,
                                  ),
                                  _TopToolIcon(
                                    key: _eraserBtnKey,
                                    glyphWidget: KandlyGlyphIcon(
                                      glyph: KandlyGlyph.eraser,
                                      size: 20,
                                      color: isEraserActive
                                          ? k.accentInk
                                          : k.inkSecondary,
                                      accentColor: k.accent,
                                    ),
                                    tooltip: 'Borrador',
                                    selected: isEraserActive,
                                    onTap: () {
                                      if (isEraserActive) {
                                        _openEraserPopover();
                                      } else {
                                        setState(
                                          () => _showStructuredDoc = false,
                                        );
                                        _selectTool(_lastEraserTool);
                                      }
                                    },
                                    onLongPress: _openEraserPopover,
                                  ),
                                  _TopToolIcon(
                                    key: _lassoBtnKey,
                                    glyphWidget: KandlyGlyphIcon(
                                      glyph: KandlyGlyph.lasso,
                                      size: 20,
                                      color: isLassoActive
                                          ? k.accentInk
                                          : k.inkSecondary,
                                      accentColor: k.accent,
                                    ),
                                    tooltip: 'Lazo',
                                    selected: isLassoActive,
                                    onTap: () {
                                      if (isLassoActive) {
                                        _openLassoPopover();
                                      } else {
                                        setState(
                                          () => _showStructuredDoc = false,
                                        );
                                        _selectTool(_lastLassoTool);
                                      }
                                    },
                                    onLongPress: _openLassoPopover,
                                  ),
                                  _TopToolIcon(
                                    glyphWidget: KandlyGlyphIcon(
                                      glyph: KandlyGlyph.textBox,
                                      size: 19,
                                      color: (!_showStructuredDoc &&
                                              _toolMode ==
                                                  CanvasToolMode.textBox)
                                          ? k.accentInk
                                          : k.inkSecondary,
                                      accentColor: k.accent,
                                    ),
                                    tooltip: 'Caja de texto',
                                    selected:
                                        !_showStructuredDoc &&
                                        _toolMode == CanvasToolMode.textBox,
                                    onTap: () {
                                      setState(() => _showStructuredDoc = false);
                                      _selectTool(CanvasToolMode.textBox);
                                    },
                                  ),
                                  _TopToolIcon(
                                    glyphWidget: KandlyGlyphIcon(
                                      glyph: KandlyGlyph.latex,
                                      size: 19,
                                      color: (!_showStructuredDoc &&
                                              _toolMode ==
                                                  CanvasToolMode.latexBox)
                                          ? k.accentInk
                                          : k.inkSecondary,
                                      accentColor: k.accent,
                                    ),
                                    tooltip: 'Insertar ecuación LaTeX',
                                    selected:
                                        !_showStructuredDoc &&
                                        _toolMode == CanvasToolMode.latexBox,
                                    onTap: () {
                                      setState(() => _showStructuredDoc = false);
                                      _selectTool(CanvasToolMode.latexBox);
                                    },
                                  ),
                                  _TopToolIcon(
                                    glyphWidget: KandlyGlyphIcon(
                                      glyph: KandlyGlyph.imageInsert,
                                      size: 19,
                                      color: (!_showStructuredDoc &&
                                              _toolMode ==
                                                  CanvasToolMode.imageInsert)
                                          ? k.accentInk
                                          : k.inkSecondary,
                                      accentColor: k.accent,
                                    ),
                                    tooltip: 'Insertar imagen',
                                    selected:
                                        !_showStructuredDoc &&
                                        _toolMode == CanvasToolMode.imageInsert,
                                    onTap: () {
                                      setState(() => _showStructuredDoc = false);
                                      _selectTool(CanvasToolMode.imageInsert);
                                    },
                                  ),
                                  _TopToolIcon(
                                    glyphWidget: KandlyGlyphIcon(
                                      glyph: KandlyGlyph.laser,
                                      size: 19,
                                      color: (!_showStructuredDoc &&
                                              _toolMode == CanvasToolMode.laser)
                                          ? k.accentInk
                                          : k.inkSecondary,
                                      accentColor: k.danger,
                                    ),
                                    tooltip: 'Puntero láser',
                                    selected:
                                        !_showStructuredDoc &&
                                        _toolMode == CanvasToolMode.laser,
                                    onTap: () {
                                      setState(() => _showStructuredDoc = false);
                                      _selectTool(CanvasToolMode.laser);
                                    },
                                  ),
                                  const SizedBox(width: 6),
                                  for (final c in favoriteColors.take(4))
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 2.5,
                                      ),
                                      child: GestureDetector(
                                        onTap: () {
                                          HapticFeedback.selectionClick();
                                          setState(() {
                                            if (isHighlighterActive) {
                                              _highlighterColor = c;
                                            } else {
                                              _inkColor = c;
                                            }
                                          });
                                        },
                                        child: Container(
                                          width: 22,
                                          height: 22,
                                          decoration: BoxDecoration(
                                            color: c,
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color:
                                                  (isHighlighterActive
                                                                  ? _highlighterColor
                                                                  : _inkColor)
                                                              .toARGB32() ==
                                                          c.toARGB32()
                                                      ? k.surfaceRaised
                                                      : k.borderStrong,
                                              width:
                                                  (isHighlighterActive
                                                                  ? _highlighterColor
                                                                  : _inkColor)
                                                              .toARGB32() ==
                                                          c.toARGB32()
                                                      ? 2.4
                                                      : 1.0,
                                            ),
                                            boxShadow:
                                                (isHighlighterActive
                                                                ? _highlighterColor
                                                                : _inkColor)
                                                            .toARGB32() ==
                                                        c.toARGB32()
                                                    ? [
                                                        BoxShadow(
                                                          color: k.accent,
                                                          spreadRadius: 1.6,
                                                          blurRadius: 0,
                                                        ),
                                                      ]
                                                    : null,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(width: 4),
                        // Right: Manuscrito <-> Documento toggle, Add/Delete page, Export
                        Container(
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            color: k.surfaceSunken,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: k.borderSubtle),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _MiniModeChip(
                                label: 'Manuscrito',
                                selected: !_showStructuredDoc,
                                onTap: () =>
                                    setState(() => _showStructuredDoc = false),
                              ),
                              _MiniModeChip(
                                label: 'Documento',
                                selected: _showStructuredDoc,
                                onTap: () =>
                                    setState(() => _showStructuredDoc = true),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Añadir hoja Tamaño Carta',
                          onPressed: () => _insertBlankPage(_activePageIndex),
                          icon: const Icon(
                            CupertinoIcons.add_circled,
                            size: 19,
                          ),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                            minWidth: 30,
                            minHeight: 34,
                          ),
                          visualDensity: VisualDensity.compact,
                        ),
                        IconButton(
                          tooltip: nb.pages.length > 1
                              ? 'Eliminar hoja actual'
                              : 'Debe quedar al menos 1 hoja',
                          onPressed: nb.pages.length > 1
                              ? () => _confirmAndDeleteCurrentPage(nb)
                              : null,
                          icon: const Icon(
                            CupertinoIcons.minus_circle,
                            size: 19,
                          ),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                            minWidth: 30,
                            minHeight: 34,
                          ),
                          visualDensity: VisualDensity.compact,
                        ),
                        IconButton(
                          tooltip: 'Exportar cuaderno',
                          onPressed: _showExportSheet,
                          icon: const Icon(CupertinoIcons.share, size: 18),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                            minWidth: 30,
                            minHeight: 34,
                          ),
                          visualDensity: VisualDensity.compact,
                        ),
                      ],
                    ),
                  ),

                  // MAIN BODY: Collapsible Slim Left Rail + Full-Bleed Canvas (or Structured Editorial Document)
                  Expanded(
                    child: Row(
                      children: [
                        // COLLAPSIBLE FLOATING PASTEL LEFT RAIL (keeps bottom 100% clear for wrist!)
                        if (_leftRailExpanded)
                          Container(
                            width: 52,
                            margin: const EdgeInsets.fromLTRB(8, 10, 4, 10),
                            decoration: BoxDecoration(
                              color: k.surfaceRaised,
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(
                                color: k.borderSubtle,
                                width: 1.1,
                              ),
                              boxShadow: k.elevationSoft,
                            ),
                            child: Column(
                              children: [
                                Expanded(
                                  child: SingleChildScrollView(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 8,
                                    ),
                                    child: Column(
                                      children: [
                                        _LeftRailButton(
                                          icon: CupertinoIcons.hand_raised,
                                          tooltip: isPanMode
                                              ? 'Modo Mano activo (desplazar)'
                                              : 'Mano / Desplazar página',
                                          active: isPanMode,
                                          onTap: () => _selectTool(
                                            isPanMode
                                                ? _lastPenTool
                                                : CanvasToolMode.pan,
                                          ),
                                        ),
                                        _LeftRailButton(
                                          icon: CupertinoIcons.pencil_outline,
                                          tooltip: _stylusOnly
                                              ? 'Solo Apple Pencil activo (dedos desplazan)'
                                              : 'Activar Solo Apple Pencil',
                                          active: _stylusOnly,
                                          onTap: () => setState(
                                            () => _stylusOnly = !_stylusOnly,
                                          ),
                                        ),
                                        _LeftRailButton(
                                          icon: CupertinoIcons.skew,
                                          tooltip: autoShapeEnabled
                                              ? 'Auto-Formas activo (mantén 650 ms)'
                                              : 'Auto-Formas desactivado',
                                          active: autoShapeEnabled,
                                          onTap: () => ref
                                              .read(
                                                autoShapeEnabledProvider
                                                    .notifier,
                                              )
                                              .setEnabled(!autoShapeEnabled),
                                        ),
                                        _LeftRailButton(
                                          glyphWidget: KandlyGlyphIcon(
                                            glyph: KandlyGlyph.ruler,
                                            size: 19,
                                            color: _ruler.visible
                                                ? k.accentInk
                                                : k.inkSecondary,
                                            accentColor: k.accent,
                                          ),
                                          tooltip: 'Regla y transportador',
                                          active: _ruler.visible,
                                          onTap: () => setState(
                                            () => _ruler = _ruler.copyWith(
                                              visible: !_ruler.visible,
                                            ),
                                          ),
                                        ),
                                        if (_ruler.visible)
                                          _LeftRailButton(
                                            icon: CupertinoIcons.rotate_right,
                                            tooltip: 'Rotar regla 15°',
                                            active: false,
                                            onTap: () => setState(
                                              () => _ruler = _ruler.copyWith(
                                                angleRadians:
                                                    _ruler.angleRadians +
                                                    0.261799,
                                              ),
                                            ),
                                          ),
                                        _LeftRailButton(
                                          icon: _isRecordingAudio
                                              ? CupertinoIcons.stop_circle_fill
                                              : CupertinoIcons.mic,
                                          tooltip: 'Grabar audio sincronizado',
                                          active: _isRecordingAudio,
                                          danger: _isRecordingAudio,
                                          onTap: _toggleAudioRecord,
                                        ),
                                        _LeftRailButton(
                                          icon: (activePage?.isBookmarked ??
                                                  false)
                                              ? CupertinoIcons.bookmark_fill
                                              : CupertinoIcons.bookmark,
                                          tooltip: 'Marcar página',
                                          active:
                                              activePage?.isBookmarked ?? false,
                                          onTap: () => _updatePageMeta(
                                            _activePageIndex,
                                            isBookmarked:
                                                !(activePage?.isBookmarked ??
                                                    false),
                                          ),
                                        ),
                                        _LeftRailButton(
                                          key: _pomodoroBtnKey,
                                          icon: CupertinoIcons.timer,
                                          tooltip: 'Pomodoro de enfoque',
                                          active: pomoState.isRunning,
                                          onTap: () => showPomodoroPopover(
                                            context,
                                            anchorKey: _pomodoroBtnKey,
                                          ),
                                        ),
                                        _LeftRailButton(
                                          key: _docBtnKey,
                                          icon: CupertinoIcons.sparkles,
                                          tooltip:
                                              'Documento Editorial (opciones)',
                                          active: _showStructuredDoc,
                                          onTap: () =>
                                              showDocumentConvertPopover(
                                                context: context,
                                                anchorKey: _docBtnKey,
                                                initialMode: editorialDocMode,
                                                pageCount: nb.pages.length,
                                                hasExistingDoc:
                                                    _currentStructuredDocMarkdown
                                                        .trim()
                                                        .isNotEmpty,
                                                onModeChanged: (m) => ref
                                                    .read(
                                                      editorialDocModeProvider
                                                          .notifier,
                                                    )
                                                    .setMode(m),
                                                onConvertActivePage: (m) =>
                                                    _convertToStructuredDocument(
                                                      fullNotebook: false,
                                                      modeOverride: m,
                                                    ),
                                                onConvertFullNotebook: (m) =>
                                                    _convertToStructuredDocument(
                                                      fullNotebook: true,
                                                      modeOverride: m,
                                                    ),
                                                onViewDocumentOnly: () =>
                                                    setState(
                                                      () =>
                                                          _showStructuredDoc =
                                                              true,
                                                    ),
                                              ),
                                        ),
                                        _LeftRailButton(
                                          key: _flashcardsBtnKey,
                                          icon: CupertinoIcons.bolt_fill,
                                          tooltip: 'Flashcards (opciones)',
                                          active: false,
                                          onTap: _cognitiveBusy
                                              ? () {}
                                              : () =>
                                                    showFlashcardsEditorPopover(
                                                      context: context,
                                                      anchorKey:
                                                          _flashcardsBtnKey,
                                                      activePageNumber:
                                                          _activePageIndex + 1,
                                                      totalPages:
                                                          nb.pages.length,
                                                      onGenerate: ({
                                                        required currentPageOnly,
                                                        required maxCards,
                                                      }) =>
                                                          _generateFlashcardsNowForNotebook(
                                                            currentPageOnly:
                                                                currentPageOnly,
                                                            maxCards: maxCards,
                                                          ),
                                                    ),
                                        ),
                                        if (_clipboardStrokes.isNotEmpty ||
                                            _clipboardObjects.isNotEmpty)
                                          _LeftRailButton(
                                            icon: CupertinoIcons
                                                .doc_on_clipboard_fill,
                                            tooltip: 'Pegar selección copiada',
                                            active: true,
                                            onTap: _pasteClipboardOnActivePage,
                                          ),
                                        _LeftRailButton(
                                          icon: CupertinoIcons.clock,
                                          tooltip:
                                              'Historial de versiones (Time Machine)',
                                          active: false,
                                          onTap: () => _openTimeMachine(nb),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                Divider(height: 1, color: k.borderSubtle),
                                _LeftRailButton(
                                  icon: CupertinoIcons.chevron_left,
                                  tooltip: 'Ocultar barra lateral',
                                  active: false,
                                  onTap: () => setState(
                                    () => _leftRailExpanded = false,
                                  ),
                                ),
                              ],
                            ),
                          ),

                        // FULL-BLEED CANVAS OR STRUCTURED EDITORIAL DOCUMENT
                        Expanded(
                          child: LayoutBuilder(
                            builder: (context, stackConstraints) {
                              final lassoAnchor = _computeLassoMenuAnchorOffset(
                                stackConstraints,
                              );
                              return Stack(
                                key: _canvasStackKey,
                                children: [
                                  if (_showStructuredDoc)
                                    Positioned.fill(
                                      child: StructuredDocumentView(
                                        notebook: nb,
                                        markdown: _currentStructuredDocMarkdown,
                                        busy: _docBusy,
                                        mode: editorialDocMode,
                                        onModeChanged: (m) => ref
                                            .read(
                                              editorialDocModeProvider.notifier,
                                            )
                                            .setMode(m),
                                        onConvertActivePage: () =>
                                            _convertToStructuredDocument(
                                              fullNotebook: false,
                                            ),
                                        onConvertFullNotebook: () =>
                                            _convertToStructuredDocument(
                                              fullNotebook: true,
                                            ),
                                        onSaveEditedMarkdown:
                                            _saveEditedStructuredDoc,
                                      ),
                                    )
                                  else
                                Positioned.fill(
                                  child: ScrollConfiguration(
                                    behavior: const _NoStylusScrollBehavior(),
                                    child: InteractiveViewer(
                                      transformationController:
                                          _transformController,
                                      minScale: 0.45,
                                      maxScale: 3.5,
                                      panEnabled: isPanMode || _stylusOnly,
                                      scaleEnabled: true,
                                      boundaryMargin: const EdgeInsets.all(120),
                                      child: RawGestureDetector(
                                        behavior: HitTestBehavior.translucent,
                                        gestures: <Type, GestureRecognizerFactory>{
                                          CanvasDrawingArenaRecognizer:
                                              GestureRecognizerFactoryWithHandlers<
                                                CanvasDrawingArenaRecognizer
                                              >(
                                                () => CanvasDrawingArenaRecognizer(
                                                  shouldClaimPointer: (e) =>
                                                      !isPanMode &&
                                                      (e.kind ==
                                                              PointerDeviceKind
                                                                  .stylus ||
                                                          e.kind ==
                                                              PointerDeviceKind
                                                                  .invertedStylus),
                                                ),
                                                (instance) {
                                                  instance.shouldClaimPointer =
                                                      (e) =>
                                                          !isPanMode &&
                                                          (e.kind ==
                                                                  PointerDeviceKind
                                                                      .stylus ||
                                                              e.kind ==
                                                                  PointerDeviceKind
                                                                      .invertedStylus);
                                                },
                                              ),
                                        },
                                        child: ListView.separated(
                                        controller: _scrollController,
                                        physics:
                                            (isPanMode || _stylusOnly)
                                                ? const BouncingScrollPhysics()
                                                : const NeverScrollableScrollPhysics(),
                                        padding: const EdgeInsets.fromLTRB(
                                          20,
                                          16,
                                          20,
                                          80,
                                        ),
                                        itemCount: nb.pages.length + 1,
                                        separatorBuilder: (_, _) =>
                                            const SizedBox(height: 24),
                                        itemBuilder: (context, idx) {
                                          if (idx == nb.pages.length) {
                                            return Center(
                                              child: OutlinedButton.icon(
                                                onPressed: () =>
                                                    _insertBlankPage(
                                                      nb.pages.length - 1,
                                                    ),
                                                icon: const Icon(
                                                  CupertinoIcons.add,
                                                  size: 16,
                                                ),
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
                                                    a.pageIndex ==
                                                        page.pageIndex,
                                              )
                                              .toList();
                                          return Center(
                                            child: PageCanvasView(
                                              key: _keyForPage(page.id),
                                              page: page,
                                              toolMode: _toolMode,
                                              inkColor: isHighlighterActive
                                                  ? _highlighterColor
                                                  : _inkColor,
                                              strokeWidth: isHighlighterActive
                                                  ? _highlighterWidth
                                                  : _strokeWidth,
                                              inkOpacity: isHighlighterActive
                                                  ? _highlighterOpacity
                                                  : _inkOpacity,
                                              eraserRadius: _eraserRadius,
                                              stylusOnly: _stylusOnly,
                                              autoShapeEnabled:
                                                  autoShapeEnabled &&
                                                  holdToSnapDuration.isEnabled,
                                              holdToSnapMs:
                                                  holdToSnapDuration
                                                      .milliseconds,
                                              stabilizerAlpha:
                                                  stabilizerLevel
                                                      .smoothingAlpha,
                                              writingSoundEnabled:
                                                  writingSoundEnabled,
                                              writingSoundVolume:
                                                  writingSoundVolume,
                                              writingSoundTexture:
                                                  writingSoundTexture.wire,
                                              highlighterStraightLine:
                                                  _highlighterStraightLine,
                                              eraserHighlighterOnly:
                                                  _eraserHighlighterOnly,
                                              ruler: idx == _activePageIndex
                                                  ? _ruler
                                                  : const RulerOverlayState(),
                                              anchors: pageAnchors,
                                              isRecordingAudio:
                                                  _isRecordingAudio &&
                                                  idx == _activePageIndex,
                                              recordingElapsedMs:
                                                  _recordingElapsedMs,
                                              audioPlaybackMs:
                                                  _loadedAudioPageId == page.id
                                                      ? _audioPlaybackMs
                                                      : null,
                                              isAudioPlaying:
                                                  _isAudioPlaying &&
                                                  _loadedAudioPageId == page.id,
                                              pdfBackgroundBytes:
                                                  _pdfPageCache[page.id],
                                              highlightBbox:
                                                  idx == _activePageIndex
                                                      ? _highlightBbox
                                                      : null,
                                              selectedStrokeIds:
                                                  _selectionPageId == page.id
                                                      ? _selectedStrokeIds
                                                      : const {},
                                              selectedObjectIds:
                                                  _selectionPageId == page.id
                                                      ? _selectedObjectIds
                                                      : const {},
                                              selectionBbox:
                                                  _selectionPageId == page.id
                                                      ? _selectionBbox
                                                      : null,
                                              selectionPolygon:
                                                  _selectionPageId == page.id
                                                      ? _selectionPolygon
                                                      : const [],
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
                                                    description:
                                                        'Auto-forma STEM',
                                                  ),
                                                );
                                              },
                                              onVectorErase: (hitIds) {
                                                final removed = page.strokes
                                                    .where(
                                                      (s) =>
                                                          hitIds.contains(s.id),
                                                    )
                                                    .toList();
                                                if (removed.isEmpty) return;
                                                _commitPageCommand(
                                                  page,
                                                  PageCommands.replaceStrokes(
                                                    notebookId: nb.id,
                                                    pageId: page.id,
                                                    removed: removed,
                                                    added: const [],
                                                    description:
                                                        'Borrado vectorial',
                                                  ),
                                                );
                                              },
                                              onPartialErase: (outcome) {
                                                final removed = page.strokes
                                                    .where(
                                                      (s) => outcome
                                                          .removedStrokeIds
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
                                                    description:
                                                        'Borrado parcial',
                                                  ),
                                                );
                                              },
                                              onLassoSelected: (sel) {
                                                setState(() {
                                                  if (sel.isEmpty) {
                                                    _selectionPageId = null;
                                                    _selectedStrokeIds =
                                                        const {};
                                                    _selectedObjectIds =
                                                        const {};
                                                    _selectionBbox = null;
                                                    _selectionPolygon =
                                                        const [];
                                                  } else {
                                                    _selectionPageId = page.id;
                                                    _selectedStrokeIds =
                                                        sel.strokeIds;
                                                    _selectedObjectIds =
                                                        sel.objectIds;
                                                    _selectionBbox =
                                                        sel.boundingBox;
                                                    _selectionPolygon =
                                                        sel.lassoPolygon;
                                                    _activePageIndex = idx;
                                                  }
                                                });
                                              },
                                              onLassoDragged: (delta) {
                                                _transformSelectedStrokes(
                                                  delta: delta,
                                                );
                                              },
                                              onTapCreateObject: (pos, type) {
                                                _createObjectAt(
                                                  page,
                                                  pos,
                                                  type,
                                                );
                                              },
                                              onUpdateObject: (updatedObj) {
                                                final prev = page.objects
                                                    .where(
                                                      (o) =>
                                                          o.id == updatedObj.id,
                                                    )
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
                                                  _toolMode = _lastPenTool;
                                                });
                                              },
                                              onAudioTapSeek: (ms) =>
                                                  _seekAudioTo(page, ms),
                                              onAnchorTapped:
                                                  _showAnchorPreview,
                                              onRulerChanged: (r) =>
                                                  setState(() => _ruler = r),
                                            ),
                                          );
                                        },
                                      ),
                                    ),
                                  ),
                                ),
                                ),

                              // Collapsed left rail restore chevron
                              if (!_leftRailExpanded)
                                Positioned(
                                  left: 8,
                                  bottom: 20,
                                  child: Material(
                                    color: k.surfaceRaised,
                                    elevation: 2,
                                    shape: const CircleBorder(),
                                    child: IconButton(
                                      tooltip: 'Mostrar barra lateral',
                                      onPressed: () => setState(
                                        () => _leftRailExpanded = true,
                                      ),
                                      icon: const Icon(
                                        CupertinoIcons.chevron_right,
                                        size: 18,
                                      ),
                                    ),
                                  ),
                                ),

                              // Discreet floating Pomodoro mini-countdown pill (top-right)
                              Positioned(
                                top: 12,
                                right: 16,
                                child: PomodoroFloatingPill(
                                  onTapOpen: () => showPomodoroPopover(
                                    context,
                                    anchorKey: _pomodoroBtnKey,
                                  ),
                                ),
                              ),

                              // Etsy-inspired right-edge vertical page tab rail
                              // (bottom 72px kept completely free for Apple Pencil wrist rest)
                              if (!_showStructuredDoc &&
                                  stackConstraints.maxWidth >= 600)
                                Positioned(
                                  right: 0,
                                  top: 64,
                                  bottom: 72,
                                  child: Align(
                                    alignment: Alignment.topRight,
                                    child: ConstrainedBox(
                                      constraints: BoxConstraints(
                                        maxHeight: math.max(
                                          120,
                                          stackConstraints.maxHeight - 136,
                                        ),
                                      ),
                                      child: SingleChildScrollView(
                                        physics: const BouncingScrollPhysics(),
                                        child: _NotebookRightTabRail(
                                          coverColor: parseHexColor(
                                            nb.coverColor,
                                            fallback: k.accent,
                                          ),
                                          pageCount: nb.pages.length,
                                          activePageIndex: _activePageIndex,
                                          onTapIndex: () => _openThumbnails(nb),
                                          onTapPage: (i) {
                                            HapticFeedback.selectionClick();
                                            _jumpToPage(i);
                                          },
                                          onAddPage: () => _insertBlankPage(
                                            nb.pages.length - 1,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),

                              // COMPACT LASSO CONTEXTUAL FLOATING MENU (anchored right above the selection!)
                              if (!_showStructuredDoc &&
                                  _selectionBbox != null &&
                                  !_selectionBbox!.isEmpty)
                                Positioned(
                                  left: lassoAnchor?.dx ?? 16,
                                  right: lassoAnchor == null ? 16 : null,
                                  top: lassoAnchor?.dy ?? 12,
                                  child: lassoAnchor == null
                                      ? Center(
                                          child: CognitiveLassoMenu(
                                            busy: _cognitiveBusy,
                                            onConvertToLatex:
                                                _cognitiveConvertToLatex,
                                            onEmbedGraphic:
                                                _cognitiveEmbedGraphic,
                                            onAuditProof: _cognitiveAuditProof,
                                            onDistillCard:
                                                _cognitiveDistillCard,
                                            onRecognizeLocalText:
                                                _recognizeSelectionLocalVision,
                                            onCut: _cutSelectedToClipboard,
                                            onDuplicate: _duplicateSelected,
                                            onCopy: _copySelectedToClipboard,
                                            onScaleUp: () =>
                                                _transformSelectedStrokes(
                                                  scale: 1.15,
                                                ),
                                            onRotateRight: () =>
                                                _transformSelectedStrokes(
                                                  rotation: 0.261799,
                                                ),
                                            onWidthDelta:
                                                _changeSelectedStrokeWidth,
                                            onRecolor: _recolorSelected,
                                            onGroup: _groupSelected,
                                            onDelete: _deleteSelected,
                                            onClearSelection: _clearSelection,
                                          ),
                                        )
                                      : CognitiveLassoMenu(
                                          busy: _cognitiveBusy,
                                          onConvertToLatex:
                                              _cognitiveConvertToLatex,
                                          onEmbedGraphic:
                                              _cognitiveEmbedGraphic,
                                          onAuditProof: _cognitiveAuditProof,
                                          onDistillCard: _cognitiveDistillCard,
                                          onRecognizeLocalText:
                                              _recognizeSelectionLocalVision,
                                          onCut: _cutSelectedToClipboard,
                                          onDuplicate: _duplicateSelected,
                                          onCopy: _copySelectedToClipboard,
                                          onScaleUp: () =>
                                              _transformSelectedStrokes(
                                                scale: 1.15,
                                              ),
                                          onRotateRight: () =>
                                              _transformSelectedStrokes(
                                                rotation: 0.261799,
                                              ),
                                          onWidthDelta:
                                              _changeSelectedStrokeWidth,
                                          onRecolor: _recolorSelected,
                                          onGroup: _groupSelected,
                                          onDelete: _deleteSelected,
                                          onClearSelection: _clearSelection,
                                        ),
                                ),
                            ],
                          );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _TopToolIcon extends StatelessWidget {
  const _TopToolIcon({
    super.key,
    required this.glyphWidget,
    required this.tooltip,
    required this.selected,
    required this.onTap,
    this.onLongPress,
    this.accentDot,
  });

  final Widget glyphWidget;
  final String tooltip;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final Color? accentDot;

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        onLongPress: onLongPress,
        child: InkWell(
          borderRadius: BorderRadius.circular(13),
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            width: 38,
            height: 36,
            margin: const EdgeInsets.symmetric(horizontal: 2),
            decoration: BoxDecoration(
              color: selected ? k.surfaceRaised : Colors.transparent,
              borderRadius: BorderRadius.circular(13),
              border: Border.all(
                color: selected
                    ? k.accent.withValues(alpha: 0.55)
                    : Colors.transparent,
                width: 1.2,
              ),
              boxShadow: selected ? k.elevationSoft : null,
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                glyphWidget,
                if (accentDot != null)
                  Positioned(
                    right: 4,
                    bottom: 4,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: accentDot,
                        shape: BoxShape.circle,
                        border: Border.all(color: k.surfaceRaised, width: 1.2),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LeftRailButton extends StatelessWidget {
  const _LeftRailButton({
    super.key,
    this.icon,
    this.glyphWidget,
    required this.tooltip,
    required this.active,
    required this.onTap,
    this.danger = false,
  });

  final IconData? icon;
  final Widget? glyphWidget;
  final String tooltip;
  final bool active;
  final VoidCallback onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    final fg = danger
        ? k.danger
        : (active ? k.accentInk : k.inkSecondary);
    final bg = danger
        ? k.dangerSoft
        : (active ? k.accentSoft : Colors.transparent);

    return Tooltip(
      message: tooltip,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          width: 38,
          height: 38,
          margin: const EdgeInsets.symmetric(vertical: 3),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(14),
            border: active || danger
                ? Border.all(
                    color: (danger ? k.danger : k.accent)
                        .withValues(alpha: 0.3),
                  )
                : null,
          ),
          child: Center(
            child: glyphWidget ?? Icon(icon, size: 19, color: fg),
          ),
        ),
      ),
    );
  }
}

class _MiniModeChip extends StatelessWidget {
  const _MiniModeChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? k.surfaceRaised : Colors.transparent,
          borderRadius: BorderRadius.circular(11),
          boxShadow: selected ? k.elevationSoft : null,
        ),
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: selected ? k.inkPrimary : k.inkSecondary,
            fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
          ),
        ),
      ),
    );
  }
}


class _TextPromptDialog extends StatefulWidget {
  const _TextPromptDialog({
    required this.title,
    required this.confirmLabel,
    this.initialText = '',
    this.hintText,
    this.maxLines = 4,
  });

  final String title;
  final String confirmLabel;
  final String initialText;
  final String? hintText;
  final int maxLines;

  @override
  State<_TextPromptDialog> createState() => _TextPromptDialogState();
}

class _TextPromptDialogState extends State<_TextPromptDialog> {
  late final TextEditingController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.initialText);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _ctrl,
        autofocus: true,
        maxLines: widget.maxLines,
        decoration: widget.hintText == null
            ? null
            : InputDecoration(hintText: widget.hintText),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_ctrl.text.trim()),
          child: Text(widget.confirmLabel),
        ),
      ],
    );
  }
}

typedef _EmbedGraphicResult = ({String prompt, String engine});

class _EmbedGraphicDialog extends StatefulWidget {
  const _EmbedGraphicDialog();

  @override
  State<_EmbedGraphicDialog> createState() => _EmbedGraphicDialogState();
}

class _EmbedGraphicDialogState extends State<_EmbedGraphicDialog> {
  late final TextEditingController _promptCtrl;
  String _engine = 'tikz';

  @override
  void initState() {
    super.initState();
    _promptCtrl = TextEditingController();
  }

  @override
  void dispose() {
    _promptCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Incrustar gráfico editorial'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _promptCtrl,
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
                selected: _engine == 'tikz',
                onSelected: (_) => setState(() => _engine = 'tikz'),
              ),
              const SizedBox(width: 8),
              ChoiceChip(
                label: const Text('Matplotlib'),
                selected: _engine == 'matplotlib',
                onSelected: (_) => setState(() => _engine = 'matplotlib'),
              ),
            ],
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop((
            prompt: _promptCtrl.text.trim(),
            engine: _engine,
          )),
          child: const Text('Compilar SVG'),
        ),
      ],
    );
  }
}
