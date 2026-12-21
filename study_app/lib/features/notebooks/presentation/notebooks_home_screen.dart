import 'dart:async';
import 'dart:math' as math;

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
import '../../../core/widgets/kandly_stationery_decor.dart';
import '../../../core/widgets/subject_dot.dart';
import '../../../core/widgets/user_tag_dialog.dart';
import '../data/notebook_exporter.dart';
import '../data/notebook_repository.dart';
import '../domain/notebook_models.dart';
import 'new_notebook_modal.dart';
import 'pencil_title_input.dart';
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
    if (!mounted) return;
    setState(() => _loading = true);
    try {
      final repo = ref.read(notebookRepositoryProvider);
      final googleAuth = ref.read(googleAuthProvider);
      if (googleAuth.isSignedIn &&
          ref.read(googleAuthProvider.notifier).driveSyncEnabled) {
        try {
          await ref.read(smartSyncProvider.notifier).syncNow();
        } catch (_) {}
      }
      try {
        await repo.flushPendingOps();
      } catch (_) {}

      final results = await Future.wait<Object>([
        repo.listNotebooks(),
        repo.listFolders(),
      ]);
      final res =
          results[0] as ({List<StudioNotebook> notebooks, StudioTransport transport});
      final folders = results[1] as List<NotebookFolder>;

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
        if (_openFolderId != null &&
            !_folders.any((f) => f.id == _openFolderId)) {
          _openFolderId = null;
        }
      });
    } catch (_) {
      // Never leave the screen stuck on a loading spinner.
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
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
            (_selectedSubject == 'all' ? '' : _selectedSubject),
        folderId: f?.id,
        folderName: f?.name ?? '',
        coverColor: f?.coverColor ?? '#E07A5F',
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
    final initialSubject = editing?.subjectArea ??
        (_selectedSubject == 'all' ? '' : _selectedSubject);
    final initialColor = editing?.coverColor ?? '#6B9AC4';
    final initialIncludeFc = editing?.includeInFlashcards ?? true;
    final userTags = ref.read(userTagsProvider);

    final result = await showDialog<_FolderEditorResult>(
      context: context,
      builder: (_) => _FolderEditorDialog(
        editing: editing,
        initialSubject: initialSubject,
        initialColor: initialColor,
        initialIncludeInFlashcards: initialIncludeFc,
        userTags: userTags,
      ),
    );
    if (result == null || result.name.isEmpty || !mounted) return;

    final repo = ref.read(notebookRepositoryProvider);
    if (editing == null) {
      await repo.createFolder(
        name: result.name,
        subjectArea: result.subjectArea,
        coverColor: result.coverColor,
        includeInFlashcards: result.includeInFlashcards,
      );
    } else {
      await repo.updateFolder(
        editing.copyWith(
          name: result.name,
          subjectArea: result.subjectArea,
          coverColor: result.coverColor,
          includeInFlashcards: result.includeInFlashcards,
        ),
      );
    }
    if (!mounted) return;
    await _load();
  }

  Future<void> _toggleFolderFlashcards(NotebookFolder folder) async {
    await ref.read(notebookRepositoryProvider).updateFolder(
      folder.copyWith(includeInFlashcards: !folder.includeInFlashcards),
    );
    if (!mounted) return;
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

  Future<void> _renameNotebook(StudioNotebook nb) async {
    final nextTitle = await showDialog<String>(
      context: context,
      builder: (_) => _RenameNotebookDialog(initialTitle: nb.title),
    );
    if (nextTitle == null ||
        nextTitle.isEmpty ||
        nextTitle == nb.title ||
        !mounted) {
      return;
    }
    await ref
        .read(notebookRepositoryProvider)
        .updateNotebookMetadata(nb.copyWith(title: nextTitle));
    if (!mounted) return;
    await _load();
  }

  Future<void> _toggleNotebookFlashcards(StudioNotebook nb) async {
    final nextVal = !nb.includeInFlashcards;
    await ref
        .read(notebookRepositoryProvider)
        .updateNotebookMetadata(nb.copyWith(includeInFlashcards: nextVal));
    if (!mounted) return;
    await _load();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            nextVal
                ? '"${nb.title}" incluido en generación de flashcards.'
                : '"${nb.title}" excluido de generación de flashcards.',
          ),
        ),
      );
    }
  }

  Future<void> _showNotebookFlashcardsSheet(StudioNotebook nb) async {
    final k = context.kandly;
    final textTheme = Theme.of(context).textTheme;
    final db = ref.read(appDatabaseProvider);
    final allCards = await db.loadAllCards();
    final associated = allCards.where((c) => c.notebookId == nb.id).toList();
    if (!mounted) return;

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: k.surfaceRaised,
      isScrollControlled: true,
      shape: const ContinuousRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(ctx).height * 0.7,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(CupertinoIcons.bolt_fill, size: 18, color: k.accentInk),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Flashcards de "${nb.title}" (${associated.length})',
                        style: textTheme.titleMedium,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (associated.isNotEmpty)
                      TextButton(
                        onPressed: () {
                          Navigator.of(ctx).pop();
                          context.go('/library?notebookId=${nb.id}');
                        },
                        child: const Text('Ver en Biblioteca'),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                if (associated.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    child: Column(
                      children: [
                        Text(
                          'Este cuaderno aún no tiene flashcards asociadas.',
                          style: textTheme.bodyMedium?.copyWith(
                            color: k.inkSecondary,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 12),
                        FilledButton.icon(
                          onPressed: () {
                            Navigator.of(ctx).pop();
                            _generateFlashcardsNow(notebookIds: [nb.id]);
                          },
                          icon: const Icon(CupertinoIcons.sparkles, size: 15),
                          label: const Text('Generar flashcards ahora'),
                        ),
                      ],
                    ),
                  )
                else
                  Flexible(
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: associated.length,
                      separatorBuilder: (_, _) =>
                          Divider(height: 1, color: k.borderSubtle),
                      itemBuilder: (_, idx) {
                        final card = associated[idx];
                        return ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 4,
                          ),
                          title: Text(
                            card.title,
                            style: textTheme.titleSmall,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text(
                            '${humanArchetypeLabel(card.archetype)} · ${card.reps} repaso(s) · ${formatDueShort(card.due)}',
                            style: textTheme.bodySmall,
                          ),
                          trailing: FilledButton.tonal(
                            onPressed: () {
                              Navigator.of(ctx).pop();
                              context.go('/session', extra: card.id);
                            },
                            child: const Text('Repasar'),
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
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
    if (!mounted) return;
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
          (_selectedSubject == 'all' ? '' : _selectedSubject);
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

    final userTags = ref.watch(userTagsProvider);
    final filterOptions = <({String key, String label, Color? color})>[
      (key: 'all', label: 'Todas', color: null),
      for (final tag in userTags)
        (
          key: tag.id,
          label: tag.name,
          color: parseUserTagColor(tag.colorHex),
        ),
    ];
    for (final nb in _notebooks) {
      final raw = nb.subjectArea.trim();
      final resolved = resolveUserTagDisplay(raw, userTags, theme: k);
      if (resolved.label.isNotEmpty &&
          !filterOptions.any(
            (o) =>
                o.key == raw ||
                o.label.toLowerCase() == resolved.label.toLowerCase(),
          )) {
        filterOptions.add((
          key: raw,
          label: resolved.label,
          color: resolved.color,
        ));
      }
    }

    bool matchesSelectedTag(String rawArea) {
      if (_selectedSubject == 'all') return true;
      if (rawArea == _selectedSubject) return true;
      final selTag =
          userTags.where((t) => t.id == _selectedSubject).firstOrNull;
      return selTag != null &&
          rawArea.trim().toLowerCase() == selTag.name.toLowerCase();
    }

    final visibleFolders = activeFolder == null
        ? _folders.where((f) => matchesSelectedTag(f.subjectArea)).toList()
        : const <NotebookFolder>[];

    final visibleNotebooks = _notebooks.where((n) {
      if (activeFolder != null) {
        return n.folderId == activeFolder.id;
      }
      if (!matchesSelectedTag(n.subjectArea)) {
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

    final subtitleLabel = () {
      if (activeFolder != null) {
        final count = visibleNotebooks.length;
        return count == 0
            ? 'Carpeta vacía'
            : count == 1
                ? '1 cuaderno en esta carpeta'
                : '$count cuadernos en esta carpeta';
      }
      final fCount = _folders.length;
      final nCount = _notebooks.length;
      if (fCount == 0 && nCount == 0) {
        return 'Tu escritorio de apuntes';
      }
      final parts = <String>[];
      if (fCount > 0) {
        parts.add(fCount == 1 ? '1 carpeta' : '$fCount carpetas');
      }
      if (nCount > 0) {
        parts.add(nCount == 1 ? '1 cuaderno' : '$nCount cuadernos');
      }
      return parts.join(' · ');
    }();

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
                                                subtitleLabel,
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
                                                  BorderRadius.circular(14),
                                              border: Border.all(
                                                color: k.borderSubtle,
                                              ),
                                              boxShadow: k.elevationSoft,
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
                                                  color: k.inkSecondary,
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
                                        style: IconButton.styleFrom(
                                          minimumSize: const Size(40, 40),
                                          backgroundColor: k.surfaceRaised,
                                          side: BorderSide(color: k.borderSubtle),
                                          shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(14),
                                          ),
                                        ),
                                        icon: Icon(
                                          CupertinoIcons.refresh,
                                          size: 17,
                                          color: k.inkSecondary,
                                        ),
                                      ),
                                      const KandlyCompactHeaderActions(),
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
                                      'Buscar en tus apuntes manuscritos…',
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
                                      for (final opt in filterOptions)
                                        Padding(
                                          padding: const EdgeInsets.only(
                                            right: 8,
                                          ),
                                          child: ChoiceChip(
                                            selected:
                                                _selectedSubject == opt.key,
                                            label: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                if (opt.color != null) ...[
                                                  Container(
                                                    width: 8,
                                                    height: 8,
                                                    decoration: BoxDecoration(
                                                      color: opt.color,
                                                      shape: BoxShape.circle,
                                                    ),
                                                  ),
                                                  const SizedBox(width: 6),
                                                ],
                                                Text(opt.label),
                                              ],
                                            ),
                                            onSelected: (_) {
                                              HapticFeedback.selectionClick();
                                              setState(
                                                () =>
                                                    _selectedSubject = opt.key,
                                              );
                                            },
                                          ),
                                        ),
                                      ActionChip(
                                        avatar: const Icon(
                                          CupertinoIcons.add,
                                          size: 14,
                                        ),
                                        label: const Text('Etiqueta'),
                                        onPressed: () async {
                                          final created =
                                              await showCreateUserTagDialog(
                                            context,
                                            ref,
                                          );
                                          if (created != null && mounted) {
                                            setState(
                                              () => _selectedSubject =
                                                  created.id,
                                            );
                                          }
                                        },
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
                                              if (!mounted) return;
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
                                            onRename: () => _renameNotebook(nb),
                                            onViewFlashcards: () =>
                                                _showNotebookFlashcardsSheet(nb),
                                            onToggleIncludeFlashcards: () =>
                                                _toggleNotebookFlashcards(nb),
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
                                              if (!mounted) return;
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

            // FLOATING COZY STATIONERY BOTTOM ACTION PILL
            if (!_editMode)
              Positioned(
                left: 16,
                right: 16,
                bottom: 16,
                child: Center(
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      boxShadow: k.elevationFloating,
                    ),
                    child: KandlyGlassBar(
                      borderRadius: BorderRadius.circular(999),
                      topBorder: true,
                      bottomBorder: true,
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
                              badgeColor: k.accentSoft.withValues(alpha: 0.65),
                              iconColor: k.accentInk,
                              onTap: _busy ? null : _createQuickNote,
                            ),
                            const SizedBox(width: 6),
                            _FloatingPillAction(
                              icon: CupertinoIcons.doc_fill,
                              label: 'Anotar PDF',
                              badgeColor: k.accentSoft.withValues(alpha: 0.65),
                              iconColor: k.accentInk,
                              onTap: _busy ? null : _importPdf,
                            ),
                            const SizedBox(width: 10),
                            // Tactile chunky central '+' create button
                            Tooltip(
                              message: 'Nuevo cuaderno',
                              child: InkWell(
                                borderRadius: BorderRadius.circular(999),
                                onTap: _busy ? null : _showCreateNotebookModal,
                                child: Container(
                                  width: 50,
                                  height: 50,
                                  margin: const EdgeInsets.only(bottom: 3),
                                  decoration: BoxDecoration(
                                    color: k.accentCta,
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(
                                        color: k.ctaDepth,
                                        offset: const Offset(0, 3.5),
                                        blurRadius: 0,
                                      ),
                                    ],
                                  ),
                                  child: Icon(
                                    CupertinoIcons.add,
                                    color: k.onAccent,
                                    size: 26,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            _FloatingPillAction(
                              icon: CupertinoIcons.folder_badge_plus,
                              label: 'Nueva carpeta',
                              badgeColor: k.accentSoft.withValues(alpha: 0.65),
                              iconColor: k.accentInk,
                              onTap: _busy
                                  ? null
                                  : () => _showCreateOrEditFolderDialog(),
                            ),
                            const SizedBox(width: 6),
                            _FloatingPillAction(
                              icon: CupertinoIcons.tray_arrow_down,
                              label: 'Importar .cnote',
                              badgeColor: k.accentSoft.withValues(alpha: 0.65),
                              iconColor: k.accentInk,
                              onTap: _busy ? null : _importCnote,
                            ),
                          ],
                        ),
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
    required this.badgeColor,
    required this.iconColor,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color badgeColor;
  final Color iconColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            PastelIconBadge(
              icon: icon,
              backgroundColor: badgeColor,
              iconColor: iconColor,
              size: 30,
              iconSize: 15,
              radius: 10,
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: k.inkPrimary,
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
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
              // Tactile stationery folder tab with peeking cream sheet
              SizedBox(
                height: 18,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned(
                      left: 12,
                      top: 0,
                      bottom: 0,
                      width: 72,
                      child: Container(
                        decoration: BoxDecoration(
                          color: tint.withValues(alpha: 0.88),
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(10),
                          ),
                        ),
                      ),
                    ),
                    // Subtle peeking cream paper sheet inside the folder
                    Positioned(
                      left: 24,
                      right: 18,
                      top: 6,
                      bottom: -4,
                      child: Container(
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFFCF6),
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(8),
                          ),
                          border: Border.all(
                            color: Colors.black.withValues(alpha: 0.08),
                            width: 0.8,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: tint.withValues(alpha: k.isDark ? 0.42 : 0.28),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: selected
                          ? k.accent
                          : tint.withValues(alpha: 0.55),
                      width: selected ? 2.4 : 1.2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: tint.withValues(alpha: k.isDark ? 0.22 : 0.16),
                        offset: const Offset(0, 3),
                        blurRadius: 0,
                      ),
                      ...k.elevationSoft,
                    ],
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
    required this.onRename,
    required this.onViewFlashcards,
    required this.onToggleIncludeFlashcards,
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
  final VoidCallback onRename;
  final VoidCallback onViewFlashcards;
  final VoidCallback onToggleIncludeFlashcards;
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
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(5),
                bottomLeft: Radius.circular(5),
                topRight: Radius.circular(14),
                bottomRight: Radius.circular(14),
              ),
              border: Border.all(
                color: selected ? k.accent : k.borderSubtle,
                width: selected ? 2.2 : 1.0,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 12,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(4),
                bottomLeft: Radius.circular(4),
                topRight: Radius.circular(13),
                bottomRight: Radius.circular(13),
              ),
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
                                  if (humanSubjectLabel(notebook.subjectArea)
                                      .isNotEmpty)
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
                                  if (!notebook.includeInFlashcards)
                                    Tooltip(
                                      message: 'Excluido de flashcards',
                                      child: Icon(
                                        CupertinoIcons.bolt_slash_fill,
                                        size: 12,
                                        color: k.inkMuted,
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
                                case 'rename':
                                  onRename();
                                case 'view_fc':
                                  onViewFlashcards();
                                case 'toggle_fc':
                                  onToggleIncludeFlashcards();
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
                            itemBuilder: (_) => [
                              const PopupMenuItem(
                                value: 'rename',
                                child: Text('Cambiar nombre'),
                              ),
                              const PopupMenuItem(
                                value: 'view_fc',
                                child: Text('Ver flashcards asociadas'),
                              ),
                              PopupMenuItem(
                                value: 'toggle_fc',
                                child: Text(
                                  notebook.includeInFlashcards
                                      ? 'Excluir de flashcards'
                                      : 'Incluir en flashcards',
                                ),
                              ),
                              const PopupMenuItem(
                                value: 'flashcards',
                                child: Text('Generar flashcards ahora'),
                              ),
                              const PopupMenuItem(
                                value: 'move',
                                child: Text('Mover a carpeta…'),
                              ),
                              const PopupMenuItem(
                                value: 'export',
                                child: Text('Exportar (.knote.json)'),
                              ),
                              const PopupMenuItem(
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


typedef _FolderEditorResult = ({
  String name,
  String subjectArea,
  String coverColor,
  bool includeInFlashcards,
});

class _FolderEditorDialog extends StatefulWidget {
  const _FolderEditorDialog({
    required this.editing,
    required this.initialSubject,
    required this.initialColor,
    required this.initialIncludeInFlashcards,
    required this.userTags,
  });

  final NotebookFolder? editing;
  final String initialSubject;
  final String initialColor;
  final bool initialIncludeInFlashcards;
  final List<UserTag> userTags;

  @override
  State<_FolderEditorDialog> createState() => _FolderEditorDialogState();
}

class _FolderEditorDialogState extends State<_FolderEditorDialog> {
  late final TextEditingController _nameCtrl;
  late String _subject;
  late String _color;
  late bool _includeFc;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.editing?.name ?? '');
    _subject = widget.initialSubject;
    _color = widget.initialColor;
    _includeFc = widget.initialIncludeInFlashcards;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    Navigator.of(context).pop((
      name: _nameCtrl.text.trim(),
      subjectArea: _subject,
      coverColor: _color,
      includeInFlashcards: _includeFc,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    return AlertDialog(
      backgroundColor: k.surfaceRaised,
      shape: ContinuousRectangleBorder(
        borderRadius: BorderRadius.circular(28),
      ),
      title: Text(widget.editing == null ? 'Nueva carpeta' : 'Editar carpeta'),
      content: SizedBox(
        width: math.min(MediaQuery.sizeOf(context).width - 64, 560),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PencilSideBySideTitleInput(
                controller: _nameCtrl,
                labelText: 'Nombre de la carpeta',
                hintText: 'Ej. Semestre 2026, Física…',
                onSubmitted: _submit,
              ),
              const SizedBox(height: 14),
              Text('Color', style: Theme.of(context).textTheme.labelMedium),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final hex in kEditorialCoverPalette.take(10))
                    GestureDetector(
                      onTap: () => setState(() => _color = hex),
                      child: Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: parseHexColor(hex),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: _color == hex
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
              Text(
                'Etiqueta (opcional)',
                style: Theme.of(context).textTheme.labelMedium,
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  ChoiceChip(
                    label: const Text('Sin etiqueta'),
                    selected: _subject.trim().isEmpty,
                    onSelected: (_) => setState(() => _subject = ''),
                  ),
                  for (final tag in widget.userTags)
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
                ],
              ),
              const SizedBox(height: 12),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Incluir en Flashcards'),
                subtitle: const Text(
                  'Generar tarjetas desde los cuadernos de esta carpeta.',
                ),
                value: _includeFc,
                onChanged: (v) => setState(() => _includeFc = v),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _submit,
          child: Text(widget.editing == null ? 'Crear carpeta' : 'Guardar'),
        ),
      ],
    );
  }
}

class _RenameNotebookDialog extends StatefulWidget {
  const _RenameNotebookDialog({required this.initialTitle});

  final String initialTitle;

  @override
  State<_RenameNotebookDialog> createState() => _RenameNotebookDialogState();
}

class _RenameNotebookDialogState extends State<_RenameNotebookDialog> {
  late final TextEditingController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.initialTitle);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    return AlertDialog(
      backgroundColor: k.surfaceRaised,
      shape: ContinuousRectangleBorder(
        borderRadius: BorderRadius.circular(28),
      ),
      title: const Text('Cambiar nombre del cuaderno'),
      content: SizedBox(
        width: math.min(MediaQuery.sizeOf(context).width - 64, 540),
        child: PencilSideBySideTitleInput(
          controller: _ctrl,
          labelText: 'Título del cuaderno',
          hintText: 'Nuevo nombre…',
          onSubmitted: () => Navigator.of(context).pop(_ctrl.text.trim()),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_ctrl.text.trim()),
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}
