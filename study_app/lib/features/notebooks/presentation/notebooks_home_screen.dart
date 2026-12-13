import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/providers.dart';
import '../../../core/platform/file_picker_helper.dart';
import '../../../core/theme/kandly_theme.dart';
import '../../../core/utils/discipline_labels.dart';
import '../../../core/widgets/kandly_adaptive_scaffold.dart';
import '../../../core/widgets/kandly_grouped_list.dart';
import '../../../core/widgets/subject_dot.dart';
import '../data/notebook_repository.dart';
import '../domain/notebook_models.dart';

class NotebooksHomeScreen extends ConsumerStatefulWidget {
  const NotebooksHomeScreen({super.key});

  @override
  ConsumerState<NotebooksHomeScreen> createState() =>
      _NotebooksHomeScreenState();
}

class _NotebooksHomeScreenState extends ConsumerState<NotebooksHomeScreen> {
  final _searchCtrl = TextEditingController();
  Timer? _searchDebounce;

  List<StudioNotebook> _notebooks = const [];
  StudioTransport _transport = StudioTransport.offline;
  int _pendingOps = 0;
  bool _loading = true;
  bool _importing = false;
  String _selectedSubject = 'all';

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
    await repo.flushPendingOps();
    final res = await repo.listNotebooks();
    final pending = await repo.pendingOpsCount();
    if (!mounted) return;
    setState(() {
      _notebooks = res.notebooks;
      _transport = res.transport;
      _pendingOps = pending;
      _loading = false;
    });
  }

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

  Future<void> _showCreateNotebookDialog() async {
    final k = context.kandly;
    final titleCtrl = TextEditingController();
    var subject = _selectedSubject == 'all' ? 'mathematics' : _selectedSubject;
    var language = 'es';
    var template = PaperTemplate.dotGrid;
    var orientation = PageOrientation.portrait;

    final created = await showModalBottomSheet<StudioNotebook>(
      context: context,
      backgroundColor: k.surfaceRaised,
      isScrollControlled: true,
      shape: const ContinuousRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final bottomInset = MediaQuery.viewInsetsOf(ctx).bottom;
          return Padding(
            padding: EdgeInsets.fromLTRB(24, 16, 24, 24 + bottomInset),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 38,
                      height: 4,
                      decoration: BoxDecoration(
                        color: k.borderStrong,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Nuevo cuaderno Tamaño Carta',
                    style: Theme.of(ctx).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: titleCtrl,
                    autofocus: true,
                    decoration: const InputDecoration(
                      labelText: 'Título del cuaderno',
                      hintText: 'Ej. Mecánica Cuántica II · Apuntes',
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text('Materia', style: Theme.of(ctx).textTheme.labelMedium),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final s in _subjects.where((e) => e != 'all'))
                        ChoiceChip(
                          label: Text(humanSubjectLabel(s)),
                          selected: subject == s,
                          onSelected: (_) => setSheetState(() => subject = s),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Plantilla de papel',
                    style: Theme.of(ctx).textTheme.labelMedium,
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final t in PaperTemplate.values)
                        ChoiceChip(
                          label: Text(t.label),
                          selected: template == t,
                          onSelected: (_) => setSheetState(() => template = t),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      ChoiceChip(
                        label: const Text('Vertical (8.5×11")'),
                        selected: orientation == PageOrientation.portrait,
                        onSelected: (_) => setSheetState(
                          () => orientation = PageOrientation.portrait,
                        ),
                      ),
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: const Text('Horizontal (11×8.5")'),
                        selected: orientation == PageOrientation.landscape,
                        onSelected: (_) => setSheetState(
                          () => orientation = PageOrientation.landscape,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      ChoiceChip(
                        label: const Text('Español'),
                        selected: language == 'es',
                        onSelected: (_) => setSheetState(() => language = 'es'),
                      ),
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: const Text('English'),
                        selected: language == 'en',
                        onSelected: (_) => setSheetState(() => language = 'en'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: () async {
                      final title = titleCtrl.text.trim();
                      if (title.isEmpty) return;
                      HapticFeedback.lightImpact();
                      final doc = await ref
                          .read(notebookRepositoryProvider)
                          .createNotebook(
                            title: title,
                            subjectArea: subject,
                            language: language,
                            defaultTemplate: template,
                            orientation: orientation,
                          );
                      if (ctx.mounted) Navigator.of(ctx).pop(doc);
                    },
                    child: const Text('Crear y abrir'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
    titleCtrl.dispose();

    if (created != null && mounted) {
      await _load();
      if (mounted) {
        context.go('/notebooks/${created.id}');
      }
    }
  }

  Future<void> _importCnote() async {
    final picked = await pickFileBytes(extensions: ['.cnote', '.zip']);
    if (picked == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Usa Safari/Web para elegir el archivo .cnote o ejecuta `studio_worker import-cnote <archivo>` en tu Mac.',
            ),
          ),
        );
      }
      return;
    }
    setState(() => _importing = true);
    try {
      final doc = await ref
          .read(notebookRepositoryProvider)
          .importCnote(bytes: picked.bytes, filename: picked.name);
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
      if (mounted) setState(() => _importing = false);
    }
  }

  Future<void> _importPdf() async {
    final picked = await pickFileBytes(extensions: ['.pdf']);
    if (picked == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'También puedes soltar cualquier PDF en vault/notebooks/<Materia>/readings/ desde Finder.',
            ),
          ),
        );
      }
      return;
    }
    setState(() => _importing = true);
    try {
      final subj = _selectedSubject == 'all' ? 'mathematics' : _selectedSubject;
      final doc = await ref
          .read(notebookRepositoryProvider)
          .importPdf(
            bytes: picked.bytes,
            filename: picked.name,
            subjectArea: subj,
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
      if (mounted) setState(() => _importing = false);
    }
  }

  Future<void> _scanFinderReadings() async {
    try {
      final count = await ref
          .read(notebookRepositoryProvider)
          .triggerFinderReadingsScan();
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              count > 0
                  ? '$count lectura(s) PDF importadas desde Finder.'
                  : 'Bóveda de lecturas al día.',
            ),
          ),
        );
      }
    } catch (_) {
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    final textTheme = Theme.of(context).textTheme;
    final filtered = _selectedSubject == 'all'
        ? _notebooks
        : _notebooks
            .where((n) => n.subjectArea == _selectedSubject)
            .toList();

    final grouped = <String, List<StudioNotebook>>{};
    for (final nb in filtered) {
      grouped.putIfAbsent(nb.subjectArea, () => []).add(nb);
    }

    final transportLabel = switch (_transport) {
      StudioTransport.localMacLan => 'Mac LAN',
      StudioTransport.supabaseCloud => 'Nube 24/7',
      StudioTransport.offline => 'Sin conexión',
    };

    return KandlyAdaptiveScaffold(
      activeTab: KandlyNavTab.notebooks,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 920),
            child: RefreshIndicator(
              onRefresh: _load,
              color: k.accent,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Cuadernos', style: textTheme.displayLarge),
                            const SizedBox(height: 4),
                            Text(
                              'Tamaño Carta · Sincronización $transportLabel'
                              '${_pendingOps > 0 ? " · $_pendingOps cambios pendientes" : ""}',
                              style: textTheme.bodySmall?.copyWith(
                                color: k.inkSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (_transport == StudioTransport.localMacLan)
                        IconButton(
                          tooltip: 'Detectar lecturas PDF de Finder',
                          onPressed: _scanFinderReadings,
                          icon: Icon(
                            CupertinoIcons.folder_badge_plus,
                            color: k.inkSecondary,
                          ),
                        ),
                      IconButton(
                        tooltip: 'Sincronizar ahora',
                        onPressed: _load,
                        icon: Icon(
                          CupertinoIcons.refresh,
                          color: k.inkSecondary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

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

                  if (_searching)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: LinearProgressIndicator(color: k.accent),
                    ),

                  if (_searchHits.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    KandlySectionHeader(
                      title: 'Resultados semánticos (${_searchHits.length})',
                    ),
                    KandlyGroupedList(
                      children: [
                        for (final hit in _searchHits)
                          ListTile(
                            onTap: () {
                              final bboxParam = hit.anchorBbox != null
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
                              style: textTheme.bodySmall?.copyWith(
                                color: k.inkSecondary,
                              ),
                            ),
                            trailing: Icon(
                              CupertinoIcons.chevron_right,
                              size: 16,
                              color: k.inkMuted,
                            ),
                          ),
                      ],
                    ),
                  ],

                  const SizedBox(height: 16),

                  // Action buttons: Create, Import .cnote, Import PDF
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      FilledButton.icon(
                        onPressed: _importing ? null : _showCreateNotebookDialog,
                        icon: const Icon(CupertinoIcons.add, size: 16),
                        label: const Text('Nuevo cuaderno'),
                      ),
                      OutlinedButton.icon(
                        onPressed: _importing ? null : _importCnote,
                        icon: const Icon(
                          CupertinoIcons.tray_arrow_down,
                          size: 16,
                        ),
                        label: const Text('Importar .cnote'),
                      ),
                      OutlinedButton.icon(
                        onPressed: _importing ? null : _importPdf,
                        icon: const Icon(CupertinoIcons.doc_fill, size: 16),
                        label: const Text('Anotar PDF'),
                      ),
                    ],
                  ),
                  if (_importing) ...[
                    const SizedBox(height: 12),
                    LinearProgressIndicator(color: k.accent),
                  ],

                  const SizedBox(height: 16),

                  // Subject filter bar
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final subj in _subjects)
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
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
                                setState(() => _selectedSubject = subj);
                              },
                            ),
                          ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 18),

                  if (_loading)
                    Padding(
                      padding: const EdgeInsets.all(40),
                      child: Center(
                        child: CircularProgressIndicator(color: k.accent),
                      ),
                    )
                  else if (filtered.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(28),
                      decoration: BoxDecoration(
                        color: k.surfaceRaised,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: k.borderSubtle),
                      ),
                      child: Column(
                        children: [
                          Icon(
                            CupertinoIcons.doc_richtext,
                            size: 36,
                            color: k.inkMuted,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Tu escritorio de cuadernos está listo',
                            style: textTheme.titleMedium,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Crea un cuaderno Tamaño Carta con Apple Pencil, importa tus apuntes de CollaNote (.cnote) o abre un PDF para anotar encima.',
                            textAlign: TextAlign.center,
                            style: textTheme.bodySmall?.copyWith(
                              color: k.inkSecondary,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    for (final entry in grouped.entries) ...[
                      KandlySectionHeader(
                        title: humanSubjectLabel(entry.key),
                      ),
                      KandlyGroupedList(
                        children: [
                          for (final nb in entry.value)
                            ListTile(
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 8,
                              ),
                              onTap: () {
                                HapticFeedback.selectionClick();
                                context.go('/notebooks/${nb.id}');
                              },
                              leading: Container(
                                width: 42,
                                height: 52,
                                decoration: BoxDecoration(
                                  color: k.accentSoft,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: k.accent.withValues(alpha: 0.35),
                                  ),
                                ),
                                child: Icon(
                                  nb.sourceType == 'pdf_reading'
                                      ? CupertinoIcons.doc_richtext
                                      : CupertinoIcons.book_fill,
                                  size: 20,
                                  color: k.accentInk,
                                ),
                              ),
                              title: Text(
                                nb.title,
                                style: textTheme.titleMedium,
                              ),
                              subtitle: Wrap(
                                spacing: 8,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  SubjectDot(subjectArea: nb.subjectArea),
                                  Text(
                                    '· ${nb.pageCount} pág. · ${nb.defaultTemplate.label}',
                                    style: textTheme.bodySmall?.copyWith(
                                      color: k.inkSecondary,
                                    ),
                                  ),
                                ],
                              ),
                              trailing: PopupMenuButton<String>(
                                icon: Icon(
                                  CupertinoIcons.ellipsis,
                                  size: 18,
                                  color: k.inkMuted,
                                ),
                                onSelected: (action) async {
                                  if (action == 'open') {
                                    context.go('/notebooks/${nb.id}');
                                  } else if (action == 'delete') {
                                    await ref
                                        .read(notebookRepositoryProvider)
                                        .deleteNotebook(nb.id);
                                    await _load();
                                  }
                                },
                                itemBuilder: (_) => const [
                                  PopupMenuItem(
                                    value: 'open',
                                    child: Text('Abrir cuaderno'),
                                  ),
                                  PopupMenuItem(
                                    value: 'delete',
                                    child: Text('Eliminar cuaderno'),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 16),
                    ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
