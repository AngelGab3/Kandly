import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/kandly_theme.dart';
import '../../../core/utils/discipline_labels.dart';
import '../../../core/widgets/kandly_grouped_list.dart';
import '../../../core/widgets/kandly_stationery_decor.dart';
import '../../notebooks/domain/notebook_models.dart';
import '../../notebooks/presentation/new_notebook_modal.dart';

/// Loads up to 6 recent notebooks (preferring live Mac LAN when connected,
/// falling back safely to local Drift in offline mode and widget tests).
final homeRecentNotebooksProvider =
    FutureProvider.autoDispose<List<StudioNotebook>>((ref) async {
  try {
    final res = await ref.watch(notebookRepositoryProvider).listNotebooks();
    return res.notebooks.take(6).toList();
  } catch (_) {
    try {
      final db = ref.watch(appDatabaseProvider);
      final list = await db.loadLocalNotebooks();
      return list.take(6).toList();
    } catch (_) {
      return const [];
    }
  }
});

/// Horizontal cozy shelf of recent notebooks integrated directly into Hoy.
class HomeRecentNotebooksShelf extends ConsumerWidget {
  const HomeRecentNotebooksShelf({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notebooksAsync = ref.watch(homeRecentNotebooksProvider);
    final notebooks = notebooksAsync.asData?.value ?? const [];
    final textScale = MediaQuery.textScalerOf(context).scale(1.0).clamp(1.0, 1.4);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KandlySectionHeader(
          title: 'Cuadernos recientes',
          actionLabel: 'Ver todos',
          onAction: () => context.go('/notebooks'),
        ),
        SizedBox(
          height: (188 * textScale).roundToDouble(),
          child: ListView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            clipBehavior: Clip.none,
            children: [
              for (final nb in notebooks) ...[
                _RecentNotebookTile(notebook: nb),
                const SizedBox(width: 14),
              ],
              _OpenNotebooksTile(
                isEmpty: notebooks.isEmpty,
                onTap: () {
                  HapticFeedback.lightImpact();
                  context.go('/notebooks');
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _RecentNotebookTile extends StatelessWidget {
  const _RecentNotebookTile({required this.notebook});

  final StudioNotebook notebook;

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    final coverColor = parseHexColor(notebook.coverColor, fallback: k.accent);
    final subject = humanSubjectLabel(notebook.subjectArea);

    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        context.go('/notebooks/${notebook.id}');
      },
      child: Container(
        width: 140,
        decoration: BoxDecoration(
          color: k.surfaceRaised,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(5),
            bottomLeft: Radius.circular(5),
            topRight: Radius.circular(14),
            bottomRight: Radius.circular(14),
          ),
          border: Border.all(color: k.borderSubtle, width: 1.0),
          boxShadow: k.elevationSoft,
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
                  subjectLabel: subject,
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 7, 10, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      notebook.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: AppTheme.fontDisplay,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: k.inkPrimary,
                      ),
                    ),
                    Text(
                      '${notebook.pageCount} pág.',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: AppTheme.fontBody,
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: k.inkMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OpenNotebooksTile extends StatelessWidget {
  const _OpenNotebooksTile({
    required this.isEmpty,
    required this.onTap,
  });

  final bool isEmpty;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final k = context.kandly;
    final accentFg = k.accentInk;

    return SizedBox(
      width: isEmpty ? 280 : 148,
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: DashedStationeryBox(
          radius: 22,
          color: k.accent.withValues(alpha: 0.36),
          fillColor: k.accentSoft.withValues(alpha: k.isDark ? 0.32 : 0.45),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                PastelIconBadge(
                  icon: isEmpty
                      ? CupertinoIcons.doc_richtext
                      : CupertinoIcons.add,
                  backgroundColor: k.surfaceRaised,
                  iconColor: accentFg,
                  size: 40,
                  iconSize: 20,
                  radius: 14,
                ),
                const SizedBox(height: 8),
                Flexible(
                  child: Text(
                    isEmpty ? 'Tus apuntes y cuadernos' : 'Abrir escritorio',
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: AppTheme.fontDisplay,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: k.inkPrimary,
                    ),
                  ),
                ),
                const SizedBox(height: 3),
                Flexible(
                  child: Text(
                    isEmpty
                        ? 'Crea notas con Apple Pencil y organízalas en carpetas.'
                        : 'Ver o crear',
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: AppTheme.fontBody,
                      fontSize: 12,
                      height: 1.3,
                      color: k.inkSecondary,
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
