import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_app/core/di/providers.dart';
import 'package:study_app/core/storage/app_database.dart';
import 'package:study_app/core/theme/app_theme.dart';
import 'package:study_app/core/theme/kandly_theme.dart';
import 'package:study_app/features/home/presentation/home_screen.dart';
import 'package:study_app/features/notebooks/domain/notebook_models.dart';
import 'package:study_app/features/notebooks/presentation/notebooks_home_screen.dart';
import 'package:study_app/features/session/domain/backend_repository.dart';
import 'package:study_app/features/session/domain/study_models.dart';
import 'package:study_app/features/settings/presentation/settings_screen.dart';

Future<void> _loadBundledFontFamily(String family, List<String> paths) async {
  final loader = FontLoader(family);
  for (final rel in paths) {
    final bytes = File(rel).readAsBytesSync();
    loader.addFont(Future.value(ByteData.sublistView(bytes)));
  }
  await loader.load();
}

class _PreviewRepo implements BackendRepository {
  @override
  BackendConfig get config => const BackendConfig();

  @override
  Future<void> updateConfig(BackendConfig newConfig) async {}

  @override
  Future<bool> checkHealth() async => true;

  @override
  Future<HomeMetrics> fetchHomeMetrics() async => const HomeMetrics(
        dueCount: 4,
        backlogCount: 12,
        streakDays: 9,
        calibrationAccuracyC3: 0.86,
        pendingHypercorrections: 1,
      );

  @override
  Future<FetchCardsResult> fetchDueCards() async => const FetchCardsResult(
        cards: [
          StudyCard(
            id: 'c1',
            title: 'Transformaciones Ortogonales',
            archetype: 'formal_proof_derivation',
            language: 'es',
            subjectArea: 'mathematics',
            notebookTitle: 'Álgebra Lineal',
            promptLatex:
                'Demuestra que toda matriz ortogonal preserva la norma euclidiana.',
            lapses: 1,
          ),
          StudyCard(
            id: 'c2',
            title: 'Principio de Incertidumbre',
            archetype: 'visual_prediction',
            language: 'es',
            subjectArea: 'physics',
            notebookTitle: 'Cuántica I',
            promptLatex:
                'Explica qué ocurre con la dispersión en momento al localizar un paquete.',
            lapses: 0,
          ),
          StudyCard(
            id: 'c3',
            title: 'Teorema de Bayes',
            archetype: 'concept',
            language: 'es',
            subjectArea: 'computerScience',
            notebookTitle: 'Probabilidad',
            promptLatex:
                'Formula cómo se actualiza una creencia a priori al observar evidencia.',
            lapses: 0,
          ),
        ],
        isOffline: false,
      );

  @override
  Future<FetchCardsResult> fetchAllCards() => fetchDueCards();

  @override
  Future<Uint8List?> fetchGraphicBytes(String urlOrStoragePath) async => null;

  @override
  Future<PencilRecognitionResult> recognizePencil({
    required Uint8List pngBytes,
    String contextHint = '',
    String? cardId,
    List<Map<String, dynamic>>? strokesJson,
  }) =>
      throw UnimplementedError();

  @override
  Future<EvaluationResult> evaluateAnswer({
    required String cardId,
    required int confidenceLevel,
    required int attemptCount,
    String studentText = '',
    String scratchpadLatex = '',
    Uint8List? audioBytes,
    String? audioMimeType,
    String? priorSocraticQuestion,
  }) =>
      throw UnimplementedError();

  @override
  Future<OverrideRatingResult> overrideRating({
    required String cardId,
    required int rating,
    String? reviewLogId,
  }) =>
      throw UnimplementedError();

  @override
  Future<BackendConfig> signInSupabase({
    required String supabaseUrl,
    required String anonKey,
    required String email,
    required String password,
  }) =>
      throw UnimplementedError();

  @override
  Future<int> flushPendingQueue() async => 0;

  @override
  Future<int> pendingQueueCount() async => 0;

  @override
  Future<int> deleteCards(List<String> cardIds) async => cardIds.length;
}

Future<AppDatabase> _seededDb() async {
  final db = AppDatabase.forTesting(NativeDatabase.memory());
  await db.upsertLocalFolder(
    const NotebookFolder(
      id: 'f-math',
      name: 'Matemáticas',
      subjectArea: 'mathematics',
      coverColor: '#84C3A3',
      notebookCount: 2,
      createdAt: '2026-12-01T10:00:00Z',
      updatedAt: '2026-12-15T10:00:00Z',
    ),
  );
  await db.upsertLocalFolder(
    const NotebookFolder(
      id: 'f-phys',
      name: 'Física Cuántica',
      subjectArea: 'physics',
      coverColor: '#EE8A72',
      notebookCount: 1,
      createdAt: '2026-12-02T10:00:00Z',
      updatedAt: '2026-12-16T10:00:00Z',
    ),
  );
  await db.upsertLocalNotebook(
    const StudioNotebook(
      id: 'nb-1',
      title: 'Álgebra Lineal',
      subjectArea: 'mathematics',
      coverColor: '#84C3A3',
      coverStyle: NotebookCoverStyle.minimal,
      folderId: 'f-math',
      folderName: 'Matemáticas',
      pageCount: 14,
      updatedAt: '2026-12-18T10:00:00Z',
    ),
  );
  await db.upsertLocalNotebook(
    const StudioNotebook(
      id: 'nb-2',
      title: 'Apuntes Cuántica',
      subjectArea: 'physics',
      coverColor: '#EE8A72',
      coverStyle: NotebookCoverStyle.classic,
      folderId: 'f-phys',
      folderName: 'Física Cuántica',
      pageCount: 9,
      updatedAt: '2026-12-19T10:00:00Z',
    ),
  );
  await db.upsertLocalNotebook(
    const StudioNotebook(
      id: 'nb-3',
      title: 'Algoritmos',
      subjectArea: 'computerScience',
      coverColor: '#A594F0',
      coverStyle: NotebookCoverStyle.geometric,
      pageCount: 21,
      updatedAt: '2026-12-20T10:00:00Z',
    ),
  );
  return db;
}

Widget _appShell({
  required SharedPreferences prefs,
  required AppDatabase db,
  required KandlyThemeId themeId,
  required String initialLocation,
}) {
  final router = GoRouter(
    initialLocation: initialLocation,
    routes: [
      GoRoute(path: '/', builder: (_, _) => const HomeScreen()),
      GoRoute(
        path: '/notebooks',
        builder: (_, _) => const NotebooksHomeScreen(),
      ),
      GoRoute(path: '/settings', builder: (_, _) => const SettingsScreen()),
    ],
  );
  return ProviderScope(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      appDatabaseProvider.overrideWithValue(db),
      backendRepositoryProvider.overrideWithValue(_PreviewRepo()),
    ],
    child: MaterialApp.router(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.forThemeId(themeId),
      routerConfig: router,
    ),
  );
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _loadBundledFontFamily('Nunito', [
      'assets/fonts/Nunito-Regular.ttf',
      'assets/fonts/Nunito-Medium.ttf',
      'assets/fonts/Nunito-SemiBold.ttf',
      'assets/fonts/Nunito-Bold.ttf',
      'assets/fonts/Nunito-ExtraBold.ttf',
    ]);
    await _loadBundledFontFamily('PlusJakartaSans', [
      'assets/fonts/PlusJakartaSans-Regular.ttf',
      'assets/fonts/PlusJakartaSans-Medium.ttf',
      'assets/fonts/PlusJakartaSans-SemiBold.ttf',
      'assets/fonts/PlusJakartaSans-Bold.ttf',
    ]);
    await _loadBundledFontFamily('JetBrainsMono', [
      'assets/fonts/JetBrainsMono-Regular.ttf',
      'assets/fonts/JetBrainsMono-Medium.ttf',
      'assets/fonts/JetBrainsMono-SemiBold.ttf',
    ]);
    final cupertinoBytes = await rootBundle.load(
      'packages/cupertino_icons/assets/CupertinoIcons.ttf',
    );
    final cupertinoLoader = FontLoader('packages/cupertino_icons/CupertinoIcons')
      ..addFont(Future.value(cupertinoBytes));
    await cupertinoLoader.load();
  });

  Future<void> precacheLogo(WidgetTester tester) async {
    await tester.runAsync(() async {
      final ctx = tester.element(find.byType(MaterialApp));
      await precacheImage(
        const AssetImage('assets/branding/kandly_logo.png'),
        ctx,
      );
    });
    await tester.pumpAndSettle();
  }

  testWidgets('HomeScreen golden in Durazno Crema', (tester) async {
    tester.view.physicalSize = const Size(1280, 920);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    SharedPreferences.setMockInitialValues({
      'kandly_onboarding_completed_v2': true,
      'kandly_theme_id_v2': 'paper',
    });
    final prefs = await SharedPreferences.getInstance();
    final db = await _seededDb();
    addTearDown(db.close);

    await tester.pumpWidget(
      _appShell(
        prefs: prefs,
        db: db,
        themeId: KandlyThemeId.paperLight,
        initialLocation: '/',
      ),
    );
    await precacheLogo(tester);

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('pngs/screen_home_durazno.png'),
    );
  });

  testWidgets('HomeScreen golden in Cacao Nocturno', (tester) async {
    tester.view.physicalSize = const Size(1280, 920);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    SharedPreferences.setMockInitialValues({
      'kandly_onboarding_completed_v2': true,
      'kandly_theme_id_v2': 'ink',
    });
    final prefs = await SharedPreferences.getInstance();
    final db = await _seededDb();
    addTearDown(db.close);

    await tester.pumpWidget(
      _appShell(
        prefs: prefs,
        db: db,
        themeId: KandlyThemeId.inkDark,
        initialLocation: '/',
      ),
    );
    await precacheLogo(tester);

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('pngs/screen_home_cacao.png'),
    );
  });

  testWidgets('NotebooksHomeScreen golden in Durazno Crema', (tester) async {
    tester.view.physicalSize = const Size(1280, 860);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    SharedPreferences.setMockInitialValues({
      'kandly_theme_id_v2': 'paper',
    });
    final prefs = await SharedPreferences.getInstance();
    final db = await _seededDb();
    addTearDown(db.close);

    await tester.pumpWidget(
      _appShell(
        prefs: prefs,
        db: db,
        themeId: KandlyThemeId.paperLight,
        initialLocation: '/notebooks',
      ),
    );
    await precacheLogo(tester);

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('pngs/screen_notebooks_durazno.png'),
    );
  });

  testWidgets('SettingsScreen theme gallery golden', (tester) async {
    tester.view.physicalSize = const Size(1280, 860);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    SharedPreferences.setMockInitialValues({
      'kandly_theme_id_v2': 'paper',
    });
    final prefs = await SharedPreferences.getInstance();
    final db = await _seededDb();
    addTearDown(db.close);

    await tester.pumpWidget(
      _appShell(
        prefs: prefs,
        db: db,
        themeId: KandlyThemeId.paperLight,
        initialLocation: '/settings',
      ),
    );
    await precacheLogo(tester);

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('pngs/screen_settings_themes.png'),
    );
  });
}
