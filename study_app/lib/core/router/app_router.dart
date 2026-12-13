import 'package:go_router/go_router.dart';

import '../../features/home/presentation/home_screen.dart';
import '../../features/library/presentation/library_screen.dart';
import '../../features/review/presentation/session_summary_screen.dart';
import '../../features/session/domain/study_models.dart';
import '../../features/session/presentation/study_session_screen.dart';
import '../../features/settings/presentation/settings_screen.dart';

GoRouter createAppRouter() {
  return GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => const HomeScreen(),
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
        builder: (context, state) => const LibraryScreen(),
      ),
      GoRoute(
        path: '/settings',
        builder: (context, state) => const SettingsScreen(),
      ),
    ],
  );
}
