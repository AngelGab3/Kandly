import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/appearance_prefs.dart';
import '../../../core/theme/kandly_theme.dart';
import '../../../core/utils/discipline_labels.dart';
import '../../../core/widgets/kandly_adaptive_scaffold.dart';
import '../../../core/widgets/kandly_stationery_decor.dart';
import '../../../core/widgets/subject_dot.dart';
import '../../../core/widgets/user_tag_dialog.dart';
import 'library_card_sheet.dart';

class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key, this.initialNotebookId});

  final String? initialNotebookId;

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen> {
  String _query = '';
  String _subjectFilter = 'all';
  String? _notebookFilterId;
  bool _editMode = false;
  bool _busy = false;
  final Set<String> _selectedCardIds = <String>{};

  @override
  void initState() {
    super.initState();
    _notebookFilterId = widget.initialNotebookId;
  }

  Future<void> _deleteSelectedCards() async {
    if (_selectedCardIds.isEmpty) return;
    final count = _selectedCardIds.length;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Eliminar $count flashcard(s)'),
        content: const Text(
          'Las flashcards seleccionadas se eliminarán de tu biblioteca y cola FSRS.',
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
      await ref
          .read(backendRepositoryProvider)
          .deleteCards(_selectedCardIds.toList());
      setState(() {
        _selectedCardIds.clear();
        _editMode = false;
      });
      ref.invalidate(libraryCardsProvider);
      ref.invalidate(homeMetricsProvider);
      ref.invalidate(dueCardsPreviewProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$count flashcard(s) eliminadas.')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _generateFlashcardsNow() async {
    setState(() => _busy = true);
    try {
      final graphicTheme = ref.read(effectiveGraphicsThemeIdProvider).wire;
      final res = await ref
          .read(notebookRepositoryProvider)
          .generateFlashcardsNow(themeMode: graphicTheme);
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

  @override
  Widget build(BuildContext context) {
    final cardsAsync = ref.watch(libraryCardsProvider);
    final userTags = ref.watch(userTagsProvider);
    final k = context.kandly;
    final textTheme = Theme.of(context).textTheme;
    final compact = MediaQuery.sizeOf(context).width < 680;
    final hPad = compact ? 16.0 : 40.0;

    final allLoadedCards = cardsAsync.asData?.value.cards ?? const [];
    final filterOptions = <({String key, String label, Color? color})>[
      (key: 'all', label: 'Todas', color: null),
      for (final tag in userTags)
        (
          key: tag.id,
          label: tag.name,
          color: parseUserTagColor(tag.colorHex),
        ),
    ];
    for (final c in allLoadedCards) {
      final raw = c.subjectArea.trim();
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

    return KandlyAdaptiveScaffold(
      activeTab: KandlyNavTab.library,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 860),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    hPad,
                    compact ? 16 : 32,
                    hPad,
                    12,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Biblioteca',
                              style: textTheme.displayLarge,
                            ),
                          ),
                          if (!_editMode)
                            FilledButton.tonalIcon(
                              onPressed: _busy ? null : _generateFlashcardsNow,
                              style: FilledButton.styleFrom(
                                backgroundColor: k.accentSoft,
                                foregroundColor: k.accentInk,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              icon: Icon(
                                CupertinoIcons.bolt_fill,
                                size: 15,
                                color: k.accentInk,
                              ),
                              label: const Text('Generar ahora'),
                            ),
                          const SizedBox(width: 8),
                          TextButton(
                            onPressed: () {
                              HapticFeedback.selectionClick();
                              setState(() {
                                _editMode = !_editMode;
                                if (!_editMode) _selectedCardIds.clear();
                              });
                            },
                            child: Text(
                              _editMode ? 'Listo' : 'Editar',
                              style: textTheme.labelLarge?.copyWith(
                                color: k.accentInk,
                              ),
                            ),
                          ),
                          const KandlyCompactHeaderActions(),
                        ],
                      ),
                      if (_busy) ...[
                        const SizedBox(height: 8),
                        LinearProgressIndicator(color: k.accent),
                      ],
                      const SizedBox(height: 14),
                      TextField(
                        onChanged: (v) =>
                            setState(() => _query = v.trim().toLowerCase()),
                        style: textTheme.bodyLarge,
                        decoration: InputDecoration(
                          prefixIcon: Icon(
                            CupertinoIcons.search,
                            size: 18,
                            color: k.inkMuted,
                          ),
                          hintText: 'Buscar concepto, fórmula o cuaderno...',
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  height: 52,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: EdgeInsets.symmetric(horizontal: hPad, vertical: 4),
                    children: [
                      if (_notebookFilterId != null &&
                          _notebookFilterId!.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: InputChip(
                            label: const Text('Cuaderno filtrado'),
                            onDeleted: () =>
                                setState(() => _notebookFilterId = null),
                          ),
                        ),
                      for (final opt in filterOptions)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: _SubjectFilterPill(
                            subjectKey: opt.key,
                            label: opt.label,
                            customColor: opt.color,
                            selected: _subjectFilter == opt.key,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(() => _subjectFilter = opt.key);
                            },
                          ),
                        ),
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ActionChip(
                          avatar: const Icon(CupertinoIcons.add, size: 14),
                          label: const Text('Etiqueta'),
                          onPressed: () =>
                              showCreateUserTagDialog(context, ref),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: cardsAsync.when(
                    loading: () =>
                        const Center(child: CircularProgressIndicator()),
                    error: (e, _) => Center(
                      child: Text(
                        'Error al cargar conceptos: $e',
                        style: textTheme.bodyMedium,
                      ),
                    ),
                    data: (res) {
                      final filtered = res.cards.where((c) {
                        if (_notebookFilterId != null &&
                            _notebookFilterId!.isNotEmpty &&
                            c.notebookId != _notebookFilterId) {
                          return false;
                        }
                        if (_subjectFilter != 'all' &&
                            c.subjectArea != _subjectFilter) {
                          final selTag = userTags
                              .where((t) => t.id == _subjectFilter)
                              .firstOrNull;
                          final matchesByName = selTag != null &&
                              c.subjectArea.toLowerCase() ==
                                  selTag.name.toLowerCase();
                          if (!matchesByName) return false;
                        }
                        if (_query.isEmpty) return true;
                        return c.title.toLowerCase().contains(_query) ||
                            c.notebookTitle.toLowerCase().contains(_query) ||
                            c.promptLatex.toLowerCase().contains(_query);
                      }).toList();

                      if (filtered.isEmpty) {
                        return Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  CupertinoIcons.search,
                                  size: 32,
                                  color: k.inkMuted,
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  'Sin conceptos coincidentes.',
                                  style: textTheme.bodyMedium,
                                ),
                              ],
                            ),
                          ),
                        );
                      }

                      return Column(
                        children: [
                          if (_editMode)
                            Padding(
                              padding: EdgeInsets.fromLTRB(hPad, 0, hPad, 10),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: k.accentSoft,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Row(
                                  children: [
                                    Text(
                                      '${_selectedCardIds.length} seleccionada(s)',
                                      style: textTheme.labelLarge?.copyWith(
                                        color: k.accentInk,
                                      ),
                                    ),
                                    const Spacer(),
                                    TextButton(
                                      onPressed: () {
                                        setState(() {
                                          if (_selectedCardIds.length ==
                                              filtered.length) {
                                            _selectedCardIds.clear();
                                          } else {
                                            _selectedCardIds.addAll(
                                              filtered.map((c) => c.id),
                                            );
                                          }
                                        });
                                      },
                                      child: Text(
                                        _selectedCardIds.length ==
                                                filtered.length
                                            ? 'Ninguna'
                                            : 'Todas',
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    FilledButton.icon(
                                      style: FilledButton.styleFrom(
                                        backgroundColor: k.danger,
                                      ),
                                      onPressed: _selectedCardIds.isEmpty
                                          ? null
                                          : _deleteSelectedCards,
                                      icon: const Icon(
                                        CupertinoIcons.trash,
                                        size: 15,
                                      ),
                                      label: Text(
                                        'Eliminar (${_selectedCardIds.length})',
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          Expanded(
                            child: SingleChildScrollView(
                              padding: EdgeInsets.fromLTRB(hPad, 8, hPad, 32),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  for (var i = 0; i < filtered.length; i++)
                                    Padding(
                                      padding: const EdgeInsets.only(bottom: 12),
                                      child: () {
                                        final card = filtered[i];
                                        final tagInfo = resolveUserTagDisplay(
                                          card.subjectArea,
                                          userTags,
                                          theme: k,
                                        );
                                        final isSelected =
                                            _selectedCardIds.contains(card.id);
                                        final accentColor = tagInfo.color;
                                        return Container(
                                          decoration: BoxDecoration(
                                            color: isSelected
                                                ? k.accentSoft
                                                : k.surfaceRaised,
                                            borderRadius:
                                                BorderRadius.circular(22),
                                            border: Border.all(
                                              color: isSelected
                                                  ? k.accent
                                                  : k.borderSubtle,
                                              width: isSelected ? 1.8 : 1.1,
                                            ),
                                            boxShadow: k.elevationSoft,
                                          ),
                                          child: Material(
                                            color: Colors.transparent,
                                            borderRadius:
                                                BorderRadius.circular(22),
                                            clipBehavior: Clip.antiAlias,
                                            child: InkWell(
                                              onTap: () {
                                                if (_editMode) {
                                                  HapticFeedback
                                                      .selectionClick();
                                                  setState(() {
                                                    if (isSelected) {
                                                      _selectedCardIds
                                                          .remove(card.id);
                                                    } else {
                                                      _selectedCardIds
                                                          .add(card.id);
                                                    }
                                                  });
                                                } else {
                                                  showLibraryCardSheet(
                                                    context,
                                                    card,
                                                  );
                                                }
                                              },
                                              child: IntrinsicHeight(
                                                child: Row(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment
                                                          .stretch,
                                                  children: [
                                                    // Pastel stationery spine tab on left edge
                                                    Container(
                                                      width: 7,
                                                      color: accentColor
                                                          .withValues(
                                                            alpha: k.isDark
                                                                ? 0.85
                                                                : 0.72,
                                                          ),
                                                    ),
                                                    Expanded(
                                                      child: Padding(
                                                        padding:
                                                            const EdgeInsets
                                                                .symmetric(
                                                              horizontal: 16,
                                                              vertical: 14,
                                                            ),
                                                        child: Row(
                                                          children: [
                                                            if (_editMode) ...[
                                                              Icon(
                                                                isSelected
                                                                    ? CupertinoIcons
                                                                        .checkmark_circle_fill
                                                                    : CupertinoIcons
                                                                        .circle,
                                                                size: 22,
                                                                color: isSelected
                                                                    ? k.accent
                                                                    : k.inkMuted,
                                                              ),
                                                              const SizedBox(
                                                                width: 12,
                                                              ),
                                                            ],
                                                            Expanded(
                                                              child: Column(
                                                                crossAxisAlignment:
                                                                    CrossAxisAlignment
                                                                        .start,
                                                                mainAxisSize:
                                                                    MainAxisSize
                                                                        .min,
                                                                children: [
                                                                  Text(
                                                                    card.title,
                                                                    style: textTheme
                                                                        .titleMedium,
                                                                  ),
                                                                  const SizedBox(
                                                                    height: 7,
                                                                  ),
                                                                  Wrap(
                                                                    spacing: 7,
                                                                    runSpacing:
                                                                        3,
                                                                    crossAxisAlignment:
                                                                        WrapCrossAlignment
                                                                            .center,
                                                                    children: [
                                                                      if (tagInfo
                                                                          .label
                                                                          .isNotEmpty) ...[
                                                                        Row(
                                                                          mainAxisSize:
                                                                              MainAxisSize.min,
                                                                          children: [
                                                                            Container(
                                                                              width: 7,
                                                                              height: 7,
                                                                              decoration: BoxDecoration(
                                                                                color: accentColor,
                                                                                shape: BoxShape.circle,
                                                                              ),
                                                                            ),
                                                                            const SizedBox(width: 5),
                                                                            Text(
                                                                              tagInfo.label,
                                                                              style: textTheme.bodySmall?.copyWith(
                                                                                color: k.inkSecondary,
                                                                                fontWeight: FontWeight.w600,
                                                                              ),
                                                                            ),
                                                                          ],
                                                                        ),
                                                                        Text(
                                                                          '·',
                                                                          style: textTheme.bodySmall,
                                                                        ),
                                                                      ] else if (card
                                                                          .notebookTitle
                                                                          .isNotEmpty) ...[
                                                                        Text(
                                                                          card.notebookTitle,
                                                                          style: textTheme.bodySmall?.copyWith(
                                                                            color: k.inkSecondary,
                                                                            fontWeight: FontWeight.w600,
                                                                          ),
                                                                        ),
                                                                        Text(
                                                                          '·',
                                                                          style: textTheme.bodySmall,
                                                                        ),
                                                                      ],
                                                                      Text(
                                                                        humanArchetypeLabel(
                                                                          card.archetype,
                                                                        ),
                                                                        style: textTheme.bodySmall,
                                                                      ),
                                                                      Text(
                                                                        '·',
                                                                        style: textTheme.bodySmall,
                                                                      ),
                                                                      Text(
                                                                        '${card.reps} repasos · Próximo: ${formatDueShort(card.due)}',
                                                                        style: textTheme
                                                                            .bodySmall
                                                                            ?.copyWith(
                                                                              fontFeatures: const [
                                                                                FontFeature.tabularFigures(),
                                                                              ],
                                                                            ),
                                                                      ),
                                                                    ],
                                                                  ),
                                                                ],
                                                              ),
                                                            ),
                                                            if (!_editMode) ...[
                                                              const SizedBox(
                                                                width: 10,
                                                              ),
                                                              if (card.effectiveBackGraphicUrl !=
                                                                      null ||
                                                                  card.effectiveFrontGraphicUrl !=
                                                                      null)
                                                                Padding(
                                                                  padding:
                                                                      const EdgeInsets
                                                                          .only(
                                                                        right:
                                                                            8,
                                                                      ),
                                                                  child:
                                                                      PastelIconBadge(
                                                                    icon: CupertinoIcons
                                                                        .chart_bar_square,
                                                                    backgroundColor:
                                                                        k.surfaceSunken,
                                                                    iconColor:
                                                                        k.inkSecondary,
                                                                    size: 30,
                                                                    iconSize:
                                                                        15,
                                                                    radius: 10,
                                                                  ),
                                                                ),
                                                              Icon(
                                                                CupertinoIcons
                                                                    .chevron_right,
                                                                size: 16,
                                                                color:
                                                                    k.inkMuted,
                                                              ),
                                                            ],
                                                          ],
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ),
                                        );
                                      }(),
                                    ),
                                ],
                              ),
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
        ),
      ),
    );
  }
}

class _SubjectFilterPill extends StatelessWidget {
  const _SubjectFilterPill({
    required this.subjectKey,
    required this.label,
    required this.selected,
    required this.onTap,
    this.customColor,
  });

  final String subjectKey;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color? customColor;

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;

    return Semantics(
      button: true,
      selected: selected,
      label: 'Filtrar por $label',
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? k.accentSoft : k.surfaceRaised,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: selected ? k.accent : k.borderSubtle,
              width: selected ? 1.6 : 1.1,
            ),
            boxShadow: selected ? null : k.elevationSoft,
          ),
          alignment: Alignment.center,
          child: subjectKey == 'all'
              ? Text(
                  label,
                  style: TextStyle(
                    fontFamily: AppTheme.fontDisplay,
                    fontSize: 13.5,
                    color: selected ? k.accentInk : k.inkSecondary,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w700,
                  ),
                )
              : SubjectDot(
                  subjectArea: subjectKey,
                  customColor: customColor,
                  textStyle: TextStyle(
                    fontFamily: AppTheme.fontDisplay,
                    fontSize: 13.5,
                    color: selected ? k.accentInk : k.inkSecondary,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w700,
                  ),
                ),
        ),
      ),
    );
  }
}
