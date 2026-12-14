import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/auth/google_auth_service.dart';
import '../../../core/di/providers.dart';
import '../../../core/platform/file_picker_helper.dart';
import '../../../core/sync/smart_sync_engine.dart';
import '../../../core/theme/appearance_prefs.dart';
import '../../../core/theme/kandly_theme.dart';
import '../../../core/utils/discipline_labels.dart';
import '../../../core/widgets/kandly_adaptive_scaffold.dart';
import '../../../core/widgets/kandly_glass_bar.dart';
import '../../../core/widgets/kandly_grouped_list.dart';
import '../../../core/widgets/subject_dot.dart';
import '../data/notebook_exporter.dart';
import '../data/notebook_repository.dart';
import '../domain/notebook_models.dart';
import 'new_notebook_modal.dart';
import 'tool_popovers.dart';

/// CollaNote × Kandly HIG Cuadernos Home:
/// - Visual grid of user-creatable Folders (with `Incluir en Flashcards` toggle & instant generation)
/// - Visual grid of Notebook Covers
/// - `Editar` multi-select mode for batch deletion & batch flashcard generation
/// - Floating bottom quick-action pill (`Nota rápida`, `Anotar PDF`, `+`, `Nueva carpeta`, `Importar .cnote`)
class NotebooksHomeScreen extends ConsumerStatefulWidget {
  const NotebooksHomeScreen({super.key});

  @override
  ConsumerState<NotebooksHomeScreen> createState() =>
      _NotebooksHomeScreenState();
}

class _NotebooksHomeScreenState extends ConsumerState<NotebooksHomeScreen> {
  final _searchCtrl = TextEditingController();
  final GlobalKey _flashcardsHeaderKey = GlobalKey();
  Timer? _searchDebounce;

  List<NotebookFolder> _folders = const [];
  List<StudioNotebook> _notebooks = const [];
  Map<String, List<InkStroke>> _pageOnePreviews = const {};
  StudioTransport _transport = StudioTransport.offline;
  int _pendingOps = 0;
  bool _loading = true;
  bool _busy = false;
  String _selectedSubject = 'all';
  String? _openFolderId;

  // Multi-select edit mode
  bool _editMode = false;
  final Set<String> _selectedFolderIds = <String>{};
  final Set<String> _selectedNotebookIds = <String>{};

  List<NotebookSearchHit> _searchHits = const [];
  bool _searching = false;

  static const _subjects = <String>[
    'all',
    'physics',
    'mathematics',
    'computer_science',
    'interdisciplinary',
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final repo = ref.read(notebookRepositoryProvider);
    final googleAuth = ref.read(googleAuthProvider);
    if (googleAuth.isSignedIn &&
        ref.read(googleAuthProvider.notifier).driveSyncEnabled) {
      await ref.read(smartSyncProvider.notifier).syncNow();
    }
    await repo.flushPendingOps();
    final res = await repo.listNotebooks();
    final folders = await repo.listFolders();
    final pending = await repo.pendingOpsCount();
    final db = ref.read(appDatabaseProvider);
    final previews = <String, List<InkStroke>>{};
    for (final nb in res.notebooks.take(24)) {
      try {
        final full = await db.loadLocalNotebookDocument(nb.id);
        if (full != null &&
            full.pages.isNotEmpty &&
            full.pages.first.strokes.isNotEmpty) {
          previews[nb.id] = full.pages.first.strokes;
        }
      } catch (_) {}
    }
    if (!mounted) return;
    setState(() {
      _notebooks = res.notebooks;
      _folders = folders;
      _pageOnePreviews = previews;
      _transport = res.transport;
      _pendingOps = pending;
      _loading = false;
      if (_openFolderId != null &&
          !_folders.any((f) => f.id == _openFolderId)) {
        _openFolderId = null;
      }
    });
  }

  NotebookFolder? get _activeFolder => _openFolderId == null
      ? null
      : _folders.where((f) => f.id == _openFolderId).firstOrNull;

  void _onSearchChanged(String val) {
    _searchDebounce?.cancel();
    final q = val.trim();
    if (q.isEmpty) {
      setState(() {
        _searchHits = const [];
        _searching = false;
      });
      return;
    }
    setState(() => _searching = true);
    _searchDebounce = Timer(const Duration(milliseconds: 300), () async {
      final hits = await ref
          .read(notebookRepositoryProvider)
          .searchHandwrittenNotes(q);
      if (!mounted) return;
      setState(() {
        _searchHits = hits;
        _searching = false;
      });
    });
  }

  Future<void> _createQuickNote() async {
    setState(() => _busy = true);
    try {
      final now = DateTime.now();
      final label =
          'Nota rápida ${now.day}/${now.month} ${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
      final f = _activeFolder;
      final doc = await ref.read(notebookRepositoryProvider).createNotebook(
        title: label,
        subjectArea: f?.subjectArea ??
            (_selectedSubject == 'all' ? 'interdisciplinary' : _selectedSubject),
        folderId: f?.id,
        folderName: f?.name ?? '',
        coverColor: f?.coverColor ?? '#2563EB',
        defaultTemplate: PaperTemplate.dotGrid,
      );
      if (mounted) {
        context.go('/notebooks/${doc.id}');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _showCreateNotebookModal() async {
    final draft = await showNewNotebookModal(
      context,
      folders: _folders,
      initialFolderId: _openFolderId,
      initialSubject: _selectedSubject,
    );
    if (draft == null || !mounted) return;
    setState(() => _busy = true);
    try {
      final doc = await ref.read(notebookRepositoryProvider).createNotebook(
        title: draft.title,
        subjectArea: draft.subjectArea,
        language: draft.language,
        folderId: draft.folderId,
        folderName: draft.folderName,
        coverColor: draft.coverColor,
        coverStyle: draft.coverStyle,
        includeInFlashcards: draft.includeInFlashcards,
        defaultTemplate: draft.template,
        orientation: draft.orientation,
      );
      await _load();
      if (mounted) {
        context.go('/notebooks/${doc.id}');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _showCreateOrEditFolderDialog({NotebookFolder? editing}) async {
    final k = context.kandly;
    final nameCtrl = TextEditingController(text: editing?.name ?? '');
    var subject = editing?.subjectArea ??
        (_selectedSubject == 'all' ? 'mathematics' : _selectedSubject);
    var color = editing?.coverColor ?? '#3B82C4';
    var includeFc = editing?.includeInFlashcards ?? true;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          backgroundColor: k.surfaceRaised,
          title: Text(editing == null ? 'Nueva carpeta' : 'Editar carpeta'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: nameCtrl,
                  autofocus: true,
                  decoration: const InputDecoration(
                    labelText: 'Nombre de la carpeta',
                    hintText: 'Ej. Análisis Matemático II',
                  ),
                ),
                const SizedBox(height: 14),
                Text('Color', style: Theme.of(ctx).textTheme.labelMedium),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final hex in kEditorialCoverPalette.take(10))
                      GestureDetector(
                        onTap: () => setDlg(() => color = hex),
                        child: Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: parseHexColor(hex),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: color == hex
                                  ? k.inkPrimary
                                  : Colors.transparent,
                              width: 2.5,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                Text('Materia', style: Theme.of(ctx).textTheme.labelMedium),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final s in _subjects.where((e) => e != 'all'))
                      ChoiceChip(
                        label: Text(humanSubjectLabel(s)),
                        selected: subject == s,
                        onSelected: (_) => setDlg(() => subject = s),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Incluir en Flashcards'),
                  subtitle: const Text(
                    'Generar tarjetas FSRS desde los cuadernos de esta carpeta.',
                  ),
                  value: includeFc,
                  onChanged: (v) => setDlg(() => includeFc = v),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: Text(editing == null ? 'Crear carpeta' : 'Guardar'),
            ),
          ],
        ),
      ),
    );
    final cleanName = nameCtrl.text.trim();
    nameCtrl.dispose();
    if (confirmed != true || cleanName.isEmpty || !mounted) return;

    final repo = ref.read(notebookRepositoryProvider);
    if (editing == null) {
      await repo.createFolder(
        name: cleanName,
        subjectArea: subject,
        coverColor: color,
        includeInFlashcards: includeFc,
      );
    } else {
      await repo.updateFolder(
        editing.copyWith(
          name: cleanName,
          subjectArea: subject,
          coverColor: color,
          includeInFlashcards: includeFc,
        ),
      );
    }
    await _load();
  }

  Future<void> _toggleFolderFlashcards(NotebookFolder folder) async {
    await ref.read(notebookRepositoryProvider).updateFolder(
      folder.copyWith(includeInFlashcards: !folder.includeInFlashcards),
    );
    await _load();
  }

  Future<void> _generateFlashcardsNow({
    List<String> folderIds = const [],
    List<String> notebookIds = const [],
    int maxCardsPerNotebook = 4,
  }) async {
    setState(() => _busy = true);
    try {
      final graphicTheme = ref.read(effectiveGraphicsThemeIdProvider).wire;
      final res = await ref
          .read(notebookRepositoryProvider)
          .generateFlashcardsNow(
            folderIds: folderIds,
            notebookIds: notebookIds,
            maxCardsPerNotebook: maxCardsPerNotebook,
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
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _moveNotebookToFolder(StudioNotebook nb) async {
    final chosen = await showDialog<String?>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text('Mover "${nb.title}"'),
        children: [
          SimpleDialogOption(
            onPressed: () => Navigator.of(ctx).pop('__none__'),
            child: const Text('Sin carpeta (Raíz)'),
          ),
          for (final f in _folders)
            SimpleDialogOption(
              onPressed: () => Navigator.of(ctx).pop(f.id),
              child: Row(
                children: [
                  Icon(
                    CupertinoIcons.folder_fill,
                    size: 16,
                    color: parseHexColor(f.coverColor),
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: Text(f.name)),
                ],
              ),
            ),
        ],
      ),
    );
    if (chosen == null || !mounted) return;
    final repo = ref.read(notebookRepositoryProvider);
    if (chosen == '__none__') {
      await repo.updateNotebookMetadata(
        nb.copyWith(clearFolderId: true, folderName: ''),
      );
    } else {
      final f = _folders.where((e) => e.id == chosen).firstOrNull;
      if (f != null) {
        await repo.updateNotebookMetadata(
          nb.copyWith(folderId: f.id, folderName: f.name),
        );
      }
    }
    await _load();
  }

  Future<void> _exportNotebookQuick(StudioNotebook nb) async {
    final full =
        await ref.read(notebookRepositoryProvider).loadNotebook(nb.id) ?? nb;
    final bytes = NotebookExporter.toKnoteJsonBytes(full);
    final filename = NotebookExporter.safeFilename(full.title, 'knote.json');
    final ok = await saveExportFileBytes(
      filename: filename,
      bytes: bytes,
      mimeType: 'application/json',
    );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ok ? 'Exportado $filename' : 'Exportación cancelada.'),
        ),
      );
    }
  }

  Future<void> _deleteSelectedItems() async {
    final total = _selectedFolderIds.length + _selectedNotebookIds.length;
    if (total == 0) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Eliminar $total elemento(s)'),
        content: const Text(
          'Esta acción eliminará los cuadernos y carpetas seleccionados (con respaldo automático en Mac Time Machine si está conectado).',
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
    if (confirmed != true || !mounted) return;

    setState(() => _busy = true);
    try {
      final repo = ref.read(notebookRepositoryProvider);
      if (_selectedNotebookIds.isNotEmpty) {
        await repo.batchDeleteNotebooks(_selectedNotebookIds.toList());
      }
      for (final fid in _selectedFolderIds) {
        await repo.deleteFolder(fid);
      }
      setState(() {
        _editMode = false;
        _selectedFolderIds.clear();
        _selectedNotebookIds.clear();
      });
      await _load();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _importCnote() async {
    final picked = await pickFileBytes(
      extensions: ['.cnote', '.zip', '.json'],
    );
    if (picked == null) return;
    setState(() => _busy = true);
    try {
      final f = _activeFolder;
      final doc = await ref.read(notebookRepositoryProvider).importCnote(
        bytes: picked.bytes,
        filename: picked.name,
        folderId: f?.id,
        folderName: f?.name ?? '',
      );
      await _load();
      if (mounted) {
        context.go('/notebooks/${doc.id}');
      }
    } catch (err) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('No se pudo importar .cnote: $err')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _importPdf() async {
    final picked = await pickFileBytes(extensions: ['.pdf']);
    if (picked == null) return;
    setState(() => _busy = true);
    try {
      final f = _activeFolder;
      final subj = f?.subjectArea ??
          (_selectedSubject == 'all' ? 'mathematics' : _selectedSubject);
      final doc = await ref.read(notebookRepositoryProvider).importPdf(
        bytes: picked.bytes,
        filename: picked.name,
        subjectArea: subj,
        folderId: f?.id,
        folderName: f?.name ?? '',
      );
      await _load();
      if (mounted) {
        context.go('/notebooks/${doc.id}');
      }
    } catch (err) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('No se pudo importar PDF: $err')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _shortDate(String iso) {
    final dt = DateTime.tryParse(iso)?.toLocal();
    if (dt == null) return 'Hoy';
    const months = [
      'ene', 'feb', 'mar', 'abr', 'may', 'jun',
      'jul', 'ago', 'sep', 'oct', 'nov', 'dic',
    ];
    return '${dt.day} ${months[dt.month - 1]} ${dt.year}';
  }

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    final textTheme = Theme.of(context).textTheme;
    final activeFolder = _activeFolder;

    final visibleFolders = activeFolder == null
        ? _folders.where((f) {
            if (_selectedSubject == 'all') return true;
            return f.subjectArea == _selectedSubject;
          }).toList()
        : const <NotebookFolder>[];

    final visibleNotebooks = _notebooks.where((n) {
      if (activeFolder != null) {
        return n.folderId == activeFolder.id;
      }
      if (_selectedSubject != 'all' && n.subjectArea != _selectedSubject) {
        return false;
      }
      // Show root notebooks (unassigned or whose folder was deleted) in root grid
      if (n.folderId != null &&
          n.folderId!.isNotEmpty &&
          _folders.any((f) => f.id == n.folderId)) {
        return false;
      }
      return true;
    }).toList();

    final googleSession = ref.watch(googleAuthProvider);
    final syncState = ref.watch(smartSyncProvider);
    final transportLabel = googleSession.isSignedIn
        ? switch (syncState.phase) {
            SmartSyncPhase.syncing => 'Google Drive · Sincronizando…',
            SmartSyncPhase.scheduled => 'Google Drive · Pendiente',
            SmartSyncPhase.error => 'Google Drive · Sin conexión',
            _ => 'Google Drive',
          }
        : switch (_transport) {
            StudioTransport.localMacLan => 'Mac LAN',
            StudioTransport.supabaseCloud => 'Nube 24/7',
            StudioTransport.directGemini => 'IA Directa',
            StudioTransport.offline => 'Local 100% offline',
          };

    final selectedTotal =
        _selectedFolderIds.length + _selectedNotebookIds.length;

    return KandlyAdaptiveScaffold(
      activeTab: KandlyNavTab.notebooks,
      body: SafeArea(
        child: Stack(
          children: [
            RefreshIndicator(
              onRefresh: _load,
              color: k.accent,
              child: CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 1040),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // Responsive Header: Title + Generate Flashcards Now + Edit Multi-Select + Sync
                              Wrap(
                                spacing: 10,
                                runSpacing: 8,
                                alignment: WrapAlignment.spaceBetween,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      maxWidth: 420,
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        if (activeFolder != null)
                                          IconButton(
                                            tooltip:
                                                'Volver a todas las carpetas',
                                            onPressed: () => setState(
                                              () => _openFolderId = null,
                                            ),
                                            icon: const Icon(
                                              CupertinoIcons.chevron_back,
                                            ),
                                          ),
                                        Flexible(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                activeFolder?.name ??
                                                    'Cuadernos',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: textTheme.displayLarge,
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                'Tamaño Carta · $transportLabel'
                                                '${_pendingOps > 0 ? " · $_pendingOps pendientes" : ""}',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: textTheme.bodySmall
                                                    ?.copyWith(
                                                      color: k.inkSecondary,
                                                    ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 6,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      if (!_editMode)
                                        InkWell(
                                          key: _flashcardsHeaderKey,
                                          borderRadius: BorderRadius.circular(11),
                                          onTap: _busy
                                              ? null
                                              : () => showFlashcardsHomePopover(
                                                    context: context,
                                                    anchorKey:
                                                        _flashcardsHeaderKey,
                                                    activeFolderName:
                                                        activeFolder?.name,
                                                    onGenerate: ({
                                                      required currentFolderOnly,
                                                      required maxCards,
                                                    }) =>
                                                        _generateFlashcardsNow(
                                                          folderIds:
                                                              (currentFolderOnly &&
                                                                      activeFolder !=
                                                                          null)
                                                                  ? [
                                                                      activeFolder
                                                                          .id,
                                                                    ]
                                                                  : const [],
                                                          maxCardsPerNotebook:
                                                              maxCards,
                                                        ),
                                                    onEnterManualSelect: () {
                                                      setState(
                                                        () => _editMode = true,
                                                      );
                                                    },
                                                  ),
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 13,
                                              vertical: 9,
                                            ),
                                            decoration: BoxDecoration(
                                              color: k.surfaceRaised,
                                              borderRadius:
                                                  BorderRadius.circular(11),
                                              border: Border.all(
                                                color: k.borderStrong,
                                              ),
                                              boxShadow: [
                                                BoxShadow(
                                                  color: k.shadowTint,
                                                  blurRadius: 10,
                                                  offset: const Offset(0, 3),
                                                ),
                                              ],
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(
                                                  CupertinoIcons.bolt_fill,
                                                  size: 14,
                                                  color: k.accentInk,
                                                ),
                                                const SizedBox(width: 6),
                                                Text(
                                                  'Flashcards',
                                                  style: textTheme.labelLarge
                                                      ?.copyWith(
                                                        fontSize: 13.5,
                                                        color: k.inkPrimary,
                                                      ),
                                                ),
                                                const SizedBox(width: 4),
                                                Icon(
                                                  CupertinoIcons.chevron_down,
                                                  size: 12,
                                                  color: k.inkMuted,
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      TextButton(
                                        onPressed: () {
                                          HapticFeedback.selectionClick();
                                          setState(() {
                                            _editMode = !_editMode;
                                            if (!_editMode) {
                                              _selectedFolderIds.clear();
                                              _selectedNotebookIds.clear();
                                            }
                                          });
                                        },
                                        child: Text(
                                          _editMode ? 'Listo' : 'Editar',
                                          style: textTheme.labelLarge?.copyWith(
                                            color: k.accentInk,
                                          ),
                                        ),
                                      ),
                                      IconButton(
                                        tooltip: 'Sincronizar ahora',
                                        onPressed: _load,
                                        icon: Icon(
                                          CupertinoIcons.refresh,
                                          size: 19,
                                          color: k.inkSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),

                              // Folder Flashcards Banner when inside a folder
                              if (activeFolder != null) ...[
                                const SizedBox(height: 10),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: k.surfaceRaised,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(color: k.borderSubtle),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        CupertinoIcons.bolt_circle_fill,
                                        size: 18,
                                        color: activeFolder.includeInFlashcards
                                            ? k.success
                                            : k.inkMuted,
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                          activeFolder.includeInFlashcards
                                              ? 'Carpeta incluida en generación de Flashcards'
                                              : 'Carpeta excluida de Flashcards',
                                          style: textTheme.bodySmall?.copyWith(
                                            color: k.inkPrimary,
                                          ),
                                        ),
                                      ),
                                      Switch(
                                        value: activeFolder.includeInFlashcards,
                                        onChanged: (_) =>
                                            _toggleFolderFlashcards(
                                              activeFolder,
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],

                              // Multi-select batch action bar
                              if (_editMode) ...[
                                const SizedBox(height: 10),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: k.accentSoft,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: k.accent.withValues(alpha: 0.35),
                                    ),
                                  ),
                                  child: Wrap(
                                    spacing: 10,
                                    runSpacing: 8,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      Text(
                                        '$selectedTotal seleccionado(s)',
                                        style: textTheme.labelLarge?.copyWith(
                                          color: k.accentInk,
                                        ),
                                      ),
                                      OutlinedButton(
                                        onPressed: () {
                                          setState(() {
                                            _selectedFolderIds.addAll(
                                              visibleFolders.map((f) => f.id),
                                            );
                                            _selectedNotebookIds.addAll(
                                              visibleNotebooks.map((n) => n.id),
                                            );
                                          });
                                        },
                                        child: const Text('Seleccionar todo'),
                                      ),
                                      if (_selectedFolderIds.isNotEmpty ||
                                          _selectedNotebookIds.isNotEmpty)
                                        OutlinedButton.icon(
                                          onPressed: () =>
                                              _generateFlashcardsNow(
                                                folderIds:
                                                    _selectedFolderIds.toList(),
                                                notebookIds:
                                                    _selectedNotebookIds
                                                        .toList(),
                                              ),
                                          icon: const Icon(
                                            CupertinoIcons.bolt_fill,
                                            size: 14,
                                          ),
                                          label: const Text('Flashcards'),
                                        ),
                                      FilledButton.icon(
                                        style: FilledButton.styleFrom(
                                          backgroundColor: k.danger,
                                        ),
                                        onPressed: selectedTotal == 0
                                            ? null
                                            : _deleteSelectedItems,
                                        icon: const Icon(
                                          CupertinoIcons.trash,
                                          size: 15,
                                        ),
                                        label: Text('Eliminar ($selectedTotal)'),
                                      ),
                                    ],
                                  ),
                                ),
                              ],

                              const SizedBox(height: 14),

                              // Semantic handwritten search bar
                              TextField(
                                controller: _searchCtrl,
                                onChanged: _onSearchChanged,
                                decoration: InputDecoration(
                                  prefixIcon: Icon(
                                    CupertinoIcons.search,
                                    size: 18,
                                    color: k.inkMuted,
                                  ),
                                  hintText:
                                      'Buscar teoremas, ecuaciones o apuntes manuscritos…',
                                  suffixIcon: _searchCtrl.text.isNotEmpty
                                      ? IconButton(
                                          onPressed: () {
                                            _searchCtrl.clear();
                                            _onSearchChanged('');
                                          },
                                          icon: const Icon(
                                            CupertinoIcons.xmark_circle_fill,
                                            size: 17,
                                          ),
                                        )
                                      : null,
                                ),
                              ),

                              if (_searching || _busy)
                                Padding(
                                  padding: const EdgeInsets.only(top: 10),
                                  child: LinearProgressIndicator(
                                    color: k.accent,
                                  ),
                                ),

                              if (_searchHits.isNotEmpty) ...[
                                const SizedBox(height: 12),
                                KandlySectionHeader(
                                  title:
                                      'Resultados semánticos (${_searchHits.length})',
                                ),
                                KandlyGroupedList(
                                  children: [
                                    for (final hit in _searchHits)
                                      ListTile(
                                        onTap: () {
                                          final bboxParam =
                                              hit.anchorBbox != null
                                                  ? '&bbox=${hit.anchorBbox!.toQueryParam()}'
                                                  : '';
                                          context.go(
                                            '/notebooks/${hit.notebookId}?page=${hit.pageIndex}$bboxParam',
                                          );
                                        },
                                        leading: SubjectDot(
                                          subjectArea: hit.subjectArea,
                                          showLabel: false,
                                        ),
                                        title: Text(
                                          '${hit.notebookTitle} · Pág. ${hit.pageIndex + 1}',
                                          style: textTheme.titleMedium,
                                        ),
                                        subtitle: Text(
                                          hit.snippet,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                  ],
                                ),
                              ],

                              if (activeFolder == null) ...[
                                const SizedBox(height: 12),
                                SingleChildScrollView(
                                  scrollDirection: Axis.horizontal,
                                  child: Row(
                                    children: [
                                      for (final subj in _subjects)
                                        Padding(
                                          padding: const EdgeInsets.only(
                                            right: 8,
                                          ),
                                          child: ChoiceChip(
                                            selected: _selectedSubject == subj,
                                            label: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                if (subj != 'all') ...[
                                                  SubjectDot(
                                                    subjectArea: subj,
                                                    showLabel: false,
                                                  ),
                                                  const SizedBox(width: 6),
                                                ],
                                                Text(
                                                  subj == 'all'
                                                      ? 'Todas'
                                                      : humanSubjectLabel(subj),
                                                ),
                                              ],
                                            ),
                                            onSelected: (_) {
                                              HapticFeedback.selectionClick();
                                              setState(
                                                () => _selectedSubject = subj,
                                              );
                                            },
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),

                  if (_loading)
                    const SliverFillRemaining(
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (visibleFolders.isEmpty && visibleNotebooks.isEmpty)
                    SliverToBoxAdapter(
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 620),
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(20, 28, 20, 140),
                            child: Container(
                              padding: const EdgeInsets.all(28),
                              decoration: BoxDecoration(
                                color: k.surfaceRaised,
                                borderRadius: BorderRadius.circular(22),
                                border: Border.all(color: k.borderSubtle),
                              ),
                              child: Column(
                                children: [
                                  Icon(
                                    CupertinoIcons.folder_open,
                                    size: 40,
                                    color: k.inkMuted,
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    activeFolder != null
                                        ? 'Esta carpeta aún está vacía'
                                        : 'Tu escritorio de cuadernos está listo',
                                    style: textTheme.titleLarge,
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Crea un cuaderno con el botón +, organiza tus materias en carpetas o importa .cnote y PDFs 100% offline.',
                                    textAlign: TextAlign.center,
                                    style: textTheme.bodyMedium,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    )
                  else
                    SliverToBoxAdapter(
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 1040),
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(20, 8, 20, 140),
                            child: LayoutBuilder(
                              builder: (context, constraints) {
                                final cols = constraints.maxWidth >= 820
                                    ? 4
                                    : (constraints.maxWidth >= 560 ? 3 : 2);
                                return Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    if (visibleFolders.isNotEmpty) ...[
                                      KandlySectionHeader(
                                        title:
                                            'Carpetas (${visibleFolders.length})',
                                      ),
                                      GridView.builder(
                                        shrinkWrap: true,
                                        physics:
                                            const NeverScrollableScrollPhysics(),
                                        itemCount: visibleFolders.length,
                                        gridDelegate:
                                            SliverGridDelegateWithFixedCrossAxisCount(
                                              crossAxisCount: cols,
                                              mainAxisSpacing: 16,
                                              crossAxisSpacing: 16,
                                              childAspectRatio: 0.92,
                                            ),
                                        itemBuilder: (_, idx) {
                                          final f = visibleFolders[idx];
                                          final selected = _selectedFolderIds
                                              .contains(f.id);
                                          return _CollaFolderCard(
                                            folder: f,
                                            dateLabel: _shortDate(f.updatedAt),
                                            editMode: _editMode,
                                            selected: selected,
                                            onTap: () {
                                              if (_editMode) {
                                                setState(() {
                                                  if (selected) {
                                                    _selectedFolderIds.remove(
                                                      f.id,
                                                    );
                                                  } else {
                                                    _selectedFolderIds.add(
                                                      f.id,
                                                    );
                                                  }
                                                });
                                              } else {
                                                setState(
                                                  () => _openFolderId = f.id,
                                                );
                                              }
                                            },
                                            onToggleFlashcards: () =>
                                                _toggleFolderFlashcards(f),
                                            onGenerateNow: () =>
                                                _generateFlashcardsNow(
                                                  folderIds: [f.id],
                                                ),
                                            onEdit: () =>
                                                _showCreateOrEditFolderDialog(
                                                  editing: f,
                                                ),
                                            onDelete: () async {
                                              await ref
                                                  .read(
                                                    notebookRepositoryProvider,
                                                  )
                                                  .deleteFolder(f.id);
                                              await _load();
                                            },
                                          );
                                        },
                                      ),
                                      const SizedBox(height: 22),
                                    ],

                                    if (visibleNotebooks.isNotEmpty) ...[
                                      KandlySectionHeader(
                                        title: activeFolder != null
                                            ? 'Cuadernos en ${activeFolder.name} (${visibleNotebooks.length})'
                                            : 'Cuadernos (${visibleNotebooks.length})',
                                      ),
                                      GridView.builder(
                                        shrinkWrap: true,
                                        physics:
                                            const NeverScrollableScrollPhysics(),
                                        itemCount: visibleNotebooks.length,
                                        gridDelegate:
                                            SliverGridDelegateWithFixedCrossAxisCount(
                                              crossAxisCount: cols,
                                              mainAxisSpacing: 16,
                                              crossAxisSpacing: 16,
                                              childAspectRatio: 0.78,
                                            ),
                                        itemBuilder: (_, idx) {
                                          final nb = visibleNotebooks[idx];
                                          final selected = _selectedNotebookIds
                                              .contains(nb.id);
                                          return _CollaNotebookCoverCard(
                                            notebook: nb,
                                            previewStrokes:
                                                _pageOnePreviews[nb.id] ??
                                                const [],
                                            dateLabel: _shortDate(nb.updatedAt),
                                            editMode: _editMode,
                                            selected: selected,
                                            onTap: () {
                                              if (_editMode) {
                                                setState(() {
                                                  if (selected) {
                                                    _selectedNotebookIds.remove(
                                                      nb.id,
                                                    );
                                                  } else {
                                                    _selectedNotebookIds.add(
                                                      nb.id,
                                                    );
                                                  }
                                                });
                                              } else {
                                                HapticFeedback.selectionClick();
                                                context.go(
                                                  '/notebooks/${nb.id}',
                                                );
                                              }
                                            },
                                            onGenerateFlashcards: () =>
                                                _generateFlashcardsNow(
                                                  notebookIds: [nb.id],
                                                ),
                                            onMoveFolder: () =>
                                                _moveNotebookToFolder(nb),
                                            onExport: () =>
                                                _exportNotebookQuick(nb),
                                            onDelete: () async {
                                              await ref
                                                  .read(
                                                    notebookRepositoryProvider,
                                                  )
                                                  .deleteNotebook(nb.id);
                                              await _load();
                                            },
                                          );
                                        },
                                      ),
                                    ],
                                  ],
                                );
                              },
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),

            // FLOATING LIQUID-GLASS BOTTOM ACTION PILL (CollaNote Screenshot 2 inspired!)
            if (!_editMode)
              Positioned(
                left: 16,
                right: 16,
                bottom: 18,
                child: Center(
                  child: KandlyGlassBar(
                    borderRadius: BorderRadius.circular(999),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _FloatingPillAction(
                            icon: CupertinoIcons.bolt_fill,
                            label: 'Nota rápida',
                            onTap: _busy ? null : _createQuickNote,
                          ),
                          const SizedBox(width: 8),
                          _FloatingPillAction(
                            icon: CupertinoIcons.doc_fill,
                            label: 'Anotar PDF',
                            onTap: _busy ? null : _importPdf,
                          ),
                          const SizedBox(width: 10),
                          // Elevated central '+' create button
                          Tooltip(
                            message: 'Nuevo cuaderno',
                            child: InkWell(
                              borderRadius: BorderRadius.circular(999),
                              onTap: _busy ? null : _showCreateNotebookModal,
                              child: Container(
                                width: 46,
                                height: 46,
                                decoration: BoxDecoration(
                                  color: k.accentCta,
                                  shape: BoxShape.circle,
                                  boxShadow: k.elevationCard,
                                ),
                                child: Icon(
                                  CupertinoIcons.add,
                                  color: k.onAccent,
                                  size: 24,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          _FloatingPillAction(
                            icon: CupertinoIcons.folder_badge_plus,
                            label: 'Nueva carpeta',
                            onTap: _busy
                                ? null
                                : () => _showCreateOrEditFolderDialog(),
                          ),
                          const SizedBox(width: 8),
                          _FloatingPillAction(
                            icon: CupertinoIcons.tray_arrow_down,
                            label: 'Importar .cnote',
                            onTap: _busy ? null : _importCnote,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _FloatingPillAction extends StatelessWidget {
  const _FloatingPillAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 20, color: k.accentInk),
            const SizedBox(height: 2),
            Text(
              label,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: k.inkPrimary,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CollaFolderCard extends StatelessWidget {
  const _CollaFolderCard({
    required this.folder,
    required this.dateLabel,
    required this.editMode,
    required this.selected,
    required this.onTap,
    required this.onToggleFlashcards,
    required this.onGenerateNow,
    required this.onEdit,
    required this.onDelete,
  });

  final NotebookFolder folder;
  final String dateLabel;
  final bool editMode;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onToggleFlashcards;
  final VoidCallback onGenerateNow;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    final textTheme = Theme.of(context).textTheme;
    final tint = parseHexColor(folder.coverColor, fallback: k.accent);

    return GestureDetector(
      onTap: onTap,
      child: Stack(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Folder tab silhouette on top-left
              Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  width: 68,
                  height: 14,
                  margin: const EdgeInsets.only(left: 10),
                  decoration: BoxDecoration(
                    color: tint.withValues(alpha: 0.78),
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(8),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: tint.withValues(alpha: k.isDark ? 0.38 : 0.22),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: selected
                          ? k.accent
                          : tint.withValues(alpha: 0.45),
                      width: selected ? 2.4 : 1.0,
                    ),
                    boxShadow: k.elevationCard,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: k.surfaceRaised.withValues(alpha: 0.86),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  '${folder.notebookCount} cuad.',
                                  style: textTheme.labelSmall?.copyWith(
                                    color: k.inkPrimary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              Tooltip(
                                message: folder.includeInFlashcards
                                    ? 'Incluida en Flashcards'
                                    : 'Excluida de Flashcards',
                                child: Container(
                                  padding: const EdgeInsets.all(5),
                                  decoration: BoxDecoration(
                                    color: folder.includeInFlashcards
                                        ? k.successSoft
                                        : k.surfaceSunken,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    CupertinoIcons.bolt_fill,
                                    size: 13,
                                    color: folder.includeInFlashcards
                                        ? k.success
                                        : k.inkMuted,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.fromLTRB(12, 8, 6, 10),
                        decoration: BoxDecoration(
                          color: k.surfaceRaised,
                          borderRadius: const BorderRadius.vertical(
                            bottom: Radius.circular(17),
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    dateLabel,
                                    style: textTheme.labelSmall?.copyWith(
                                      fontSize: 10.5,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    folder.name,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: textTheme.titleSmall?.copyWith(
                                      color: k.inkPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (!editMode)
                              PopupMenuButton<String>(
                                icon: Icon(
                                  CupertinoIcons.chevron_down,
                                  size: 15,
                                  color: k.inkMuted,
                                ),
                                onSelected: (action) {
                                  switch (action) {
                                    case 'toggle_fc':
                                      onToggleFlashcards();
                                    case 'gen_now':
                                      onGenerateNow();
                                    case 'edit':
                                      onEdit();
                                    case 'delete':
                                      onDelete();
                                  }
                                },
                                itemBuilder: (_) => [
                                  PopupMenuItem(
                                    value: 'toggle_fc',
                                    child: Text(
                                      folder.includeInFlashcards
                                          ? 'Excluir de Flashcards'
                                          : 'Incluir en Flashcards',
                                    ),
                                  ),
                                  const PopupMenuItem(
                                    value: 'gen_now',
                                    child: Text('Generar flashcards ahora'),
                                  ),
                                  const PopupMenuItem(
                                    value: 'edit',
                                    child: Text('Renombrar / Color'),
                                  ),
                                  const PopupMenuItem(
                                    value: 'delete',
                                    child: Text('Eliminar carpeta'),
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          if (editMode)
            Positioned(
              top: 22,
              right: 10,
              child: Icon(
                selected
                    ? CupertinoIcons.checkmark_circle_fill
                    : CupertinoIcons.circle,
                color: selected ? k.accent : k.inkMuted,
                size: 24,
              ),
            ),
        ],
      ),
    );
  }
}

class _CollaNotebookCoverCard extends StatelessWidget {
  const _CollaNotebookCoverCard({
    required this.notebook,
    this.previewStrokes = const [],
    required this.dateLabel,
    required this.editMode,
    required this.selected,
    required this.onTap,
    required this.onGenerateFlashcards,
    required this.onMoveFolder,
    required this.onExport,
    required this.onDelete,
  });

  final StudioNotebook notebook;
  final List<InkStroke> previewStrokes;
  final String dateLabel;
  final bool editMode;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onGenerateFlashcards;
  final VoidCallback onMoveFolder;
  final VoidCallback onExport;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    final textTheme = Theme.of(context).textTheme;
    final coverColor = parseHexColor(notebook.coverColor, fallback: k.accent);

    return GestureDetector(
      onTap: onTap,
      child: Stack(
        children: [
          Container(
            decoration: BoxDecoration(
              color: k.surfaceRaised,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: selected ? k.accent : k.borderSubtle,
                width: selected ? 2.4 : 1.0,
              ),
              boxShadow: k.elevationCard,
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(17),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: NotebookCoverArt(
                      color: coverColor,
                      style: notebook.coverStyle,
                      title: notebook.title,
                      subjectLabel: humanSubjectLabel(notebook.subjectArea),
                      previewStrokes: previewStrokes,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 8, 4, 10),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  SubjectDot(
                                    subjectArea: notebook.subjectArea,
                                    showLabel: false,
                                  ),
                                  const SizedBox(width: 5),
                                  Expanded(
                                    child: Text(
                                      '$dateLabel · ${notebook.pageCount} pág.',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: textTheme.labelSmall?.copyWith(
                                        fontSize: 10.5,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 3),
                              Text(
                                notebook.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: textTheme.titleSmall?.copyWith(
                                  color: k.inkPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (!editMode)
                          PopupMenuButton<String>(
                            icon: Icon(
                              CupertinoIcons.chevron_down,
                              size: 15,
                              color: k.inkMuted,
                            ),
                            onSelected: (action) {
                              switch (action) {
                                case 'flashcards':
                                  onGenerateFlashcards();
                                case 'move':
                                  onMoveFolder();
                                case 'export':
                                  onExport();
                                case 'delete':
                                  onDelete();
                              }
                            },
                            itemBuilder: (_) => const [
                              PopupMenuItem(
                                value: 'flashcards',
                                child: Text('Generar flashcards ahora'),
                              ),
                              PopupMenuItem(
                                value: 'move',
                                child: Text('Mover a carpeta…'),
                              ),
                              PopupMenuItem(
                                value: 'export',
                                child: Text('Exportar (.knote.json)'),
                              ),
                              PopupMenuItem(
                                value: 'delete',
                                child: Text('Eliminar cuaderno'),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (editMode)
            Positioned(
              top: 10,
              right: 10,
              child: Container(
                decoration: BoxDecoration(
                  color: k.surfaceRaised,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  selected
                      ? CupertinoIcons.checkmark_circle_fill
                      : CupertinoIcons.circle,
                  color: selected ? k.accent : k.inkMuted,
                  size: 24,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
