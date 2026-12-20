import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../features/home/presentation/home_screen.dart';
import '../../features/library/presentation/library_screen.dart';
import '../../features/notebooks/domain/notebook_models.dart';
import '../../features/notebooks/presentation/notebook_editor_screen.dart';
import '../../features/notebooks/presentation/notebooks_home_screen.dart';
import '../../features/review/presentation/session_summary_screen.dart';
import '../../features/session/domain/study_models.dart';
import '../../features/session/presentation/study_session_screen.dart';
import '../../features/settings/presentation/settings_screen.dart';
import '../../features/tutorial/tutorial_screen.dart';

GoRouter createAppRouter({GlobalKey<NavigatorState>? navigatorKey}) {
  return GoRouter(
    navigatorKey: navigatorKey,
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => const HomeScreen(),
      ),
      GoRoute(
        path: '/notebooks',
        builder: (context, state) => const NotebooksHomeScreen(),
      ),
      GoRoute(
        path: '/notebooks/:notebookId',
        builder: (context, state) {
          final notebookId = state.pathParameters['notebookId'] ?? '';
          final pageParam = int.tryParse(
            state.uri.queryParameters['page'] ?? '',
          );
          final bboxParam = AnchorBBox.parseQueryParam(
            state.uri.queryParameters['bbox'],
          );
          return NotebookEditorScreen(
            notebookId: notebookId,
            initialPageIndex: pageParam,
            focusBbox: bboxParam,
          );
        },
      ),
      GoRoute(
        path: '/session',
        builder: (context, state) {
          final focusCardId = state.extra as String?;
          return StudySessionScreen(focusCardId: focusCardId);
        },
      ),
      GoRoute(
        path: '/session/summary',
        builder: (context, state) {
          final outcome = state.extra as SessionOutcome?;
          return SessionSummaryScreen(outcome: outcome);
        },
      ),
      GoRoute(
        path: '/library',
        builder: (context, state) => LibraryScreen(
          initialNotebookId: state.uri.queryParameters['notebookId'],
        ),
      ),
      GoRoute(
        path: '/settings',
        builder: (context, state) => const SettingsScreen(),
      ),
      GoRoute(
        path: '/tutorial',
        builder: (context, state) => const TutorialScreen(),
      ),
    ],
  );
}
