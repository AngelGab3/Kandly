import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_app/core/di/providers.dart';
import 'package:study_app/core/platform/mac_local_discovery.dart';
import 'package:study_app/core/theme/app_theme.dart';
import 'package:study_app/core/theme/appearance_prefs.dart';
import 'package:study_app/core/utils/discipline_labels.dart';
import 'package:study_app/core/widgets/kandly_adaptive_scaffold.dart';
import 'package:study_app/features/home/presentation/home_due_carousel.dart';
import 'package:study_app/features/notebooks/data/notebook_repository.dart';
import 'package:study_app/features/notebooks/domain/notebook_models.dart';
import 'package:study_app/features/notebooks/presentation/split_latex_editor_dialog.dart';
import 'package:study_app/features/session/domain/study_models.dart';

void main() {
  group('Kandly Cozy & Local-First Upgrade', () {
    test('UserTagsNotifier persists custom tags and humanSubjectLabel leaves untagged blank', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(container.dispose);

      expect(container.read(userTagsProvider), isEmpty);
      expect(humanSubjectLabel(''), isEmpty);
      expect(humanSubjectLabel('interdisciplinary'), isEmpty);
      expect(humanSubjectLabel('Biología Celular'), 'Biología Celular');

      final added = await container
          .read(userTagsProvider.notifier)
          .addTag(name: 'Anatomía', colorHex: kCozyTagPalette.first);
      expect(added.name, 'Anatomía');
      expect(container.read(userTagsProvider).length, 1);

      // Re-reading from a fresh container restores persisted custom tags
      final container2 = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(container2.dispose);
      expect(container2.read(userTagsProvider).single.name, 'Anatomía');

      await container2.read(userTagsProvider.notifier).deleteTag(added.id);
      expect(container2.read(userTagsProvider), isEmpty);
    });

    testWidgets('KandlyAdaptiveScaffold displays Kandly brand without ATELIER EDITORIAL', (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => const KandlyAdaptiveScaffold(
              activeTab: KandlyNavTab.home,
              body: SizedBox.shrink(),
            ),
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: MaterialApp.router(
            theme: AppTheme.light(),
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Kandly'), findsOneWidget);
      expect(find.textContaining('ATELIER'), findsNothing);
    });

    testWidgets('HomeDueCarousel renders horizontal pending flashcards with priority badge and Repasar CTA', (tester) async {
      tester.view.physicalSize = const Size(1024, 700);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      const cards = [
        StudyCard(
          id: 'c1',
          title: 'Ciclo de Krebs',
          archetype: 'concept',
          language: 'es',
          subjectArea: 'Bioquímica',
          notebookTitle: 'Fisiología I',
          promptLatex: 'Describe la enzima limitante del ciclo.',
          lapses: 2,
        ),
        StudyCard(
          id: 'c2',
          title: 'Segunda Ley de Newton',
          archetype: 'concept',
          language: 'es',
          subjectArea: '',
          notebookTitle: 'Mecánica',
          promptLatex: r'F = m \cdot a',
          lapses: 0,
        ),
      ];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const Scaffold(
              body: Padding(
                padding: EdgeInsets.all(16),
                child: HomeDueCarousel(cards: cards),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Pendientes (2)'), findsOneWidget);
      expect(find.text('Ciclo de Krebs'), findsOneWidget);
      expect(find.text('Prioritaria'), findsOneWidget);
      expect(find.text('Para hoy'), findsOneWidget);
      expect(find.text('Repasar'), findsNWidgets(2));
    });

    test('isDuplicateStudyCard detects normalized exact and near-duplicate flashcards', () {
      const existing = [
        StudyCard(
          id: 'ex-1',
          title: 'Teorema Fundamental del Cálculo',
          archetype: 'theorem',
          language: 'es',
          promptLatex: 'Relaciona la derivada con la integral definida en un intervalo.',
        ),
      ];

      const exactDup = StudyCard(
        id: 'c-1',
        title: 'teorema fundamental del calculo',
        archetype: 'theorem',
        language: 'es',
        promptLatex: 'Otro enunciado',
      );
      const nearDup = StudyCard(
        id: 'c-2',
        title: 'Teorema Fundamental del Cálculo Integral',
        archetype: 'theorem',
        language: 'es',
        promptLatex: 'Explica derivada integral definida en un intervalo dado.',
      );
      const distinct = StudyCard(
        id: 'c-3',
        title: 'Transformada de Fourier',
        archetype: 'definition',
        language: 'es',
        promptLatex: 'Descompone señales temporales en frecuencias complejas.',
      );

      expect(isDuplicateStudyCard(exactDup, existing), isTrue);
      expect(isDuplicateStudyCard(nearDup, existing), isTrue);
      expect(isDuplicateStudyCard(distinct, existing), isFalse);
    });

    test('InkToolKind includes pencil, dottedPen, dashedPen, and outlinePen with JSON round-trip', () {
      for (final kind in const [
        InkToolKind.pencil,
        InkToolKind.dottedPen,
        InkToolKind.dashedPen,
        InkToolKind.outlinePen,
      ]) {
        expect(InkToolKind.fromWire(kind.wire), kind);
        final stroke = InkStroke(
          id: 'st-${kind.wire}',
          tool: kind,
          colorArgb: 0xFF1A1816,
          baseWidth: 2.5,
          points: const [
            InkPoint(x: 10, y: 20, pressure: 0.7),
            InkPoint(x: 40, y: 55, pressure: 0.8),
          ],
        );
        final restored = InkStroke.fromJson(stroke.toJson());
        expect(restored.tool, kind);
        expect(restored.points.length, 2);
      }
    });

    test('parseKandlyQrPayload parses deep links, HTTP URLs, and rejects invalid inputs', () {
      expect(
        parseKandlyQrPayload('kandly://connect?url=http://192.168.1.42:8765'),
        'http://192.168.1.42:8765',
      );
      expect(
        parseKandlyQrPayload('http://192.168.1.42:8765/'),
        'http://192.168.1.42:8765',
      );
      expect(
        parseKandlyQrPayload('192.168.1.42:8765'),
        'http://192.168.1.42:8765',
      );
      expect(parseKandlyQrPayload(''), isNull);
      expect(parseKandlyQrPayload('javascript:alert(1)'), isNull);
    });

    testWidgets('SplitLatexEditorDialog renders left Apple Pencil pad with eraser and right live LaTeX editor', (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      String? dialogResult;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: FilledButton(
                    onPressed: () async {
                      dialogResult = await showSplitLatexEditorDialog(
                        context,
                        initialLatex: r'E = mc^2',
                      );
                    },
                    child: const Text('Abrir LaTeX'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Abrir LaTeX'));
      await tester.pumpAndSettle();

      expect(find.text('Insertar ecuación LaTeX'), findsOneWidget);
      expect(find.text('Escribe tu ecuación'), findsOneWidget);
      expect(find.text('Pluma'), findsOneWidget);
      expect(find.text('Borrador'), findsOneWidget);
      expect(find.text('Código LaTeX (editable)'), findsOneWidget);

      await tester.tap(find.text('Borrador'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byType(TextField),
        r'\int_0^1 x^2\,dx = \frac{1}{3}',
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Insertar ecuación'));
      await tester.pumpAndSettle();

      expect(dialogResult, r'\int_0^1 x^2\,dx = \frac{1}{3}');
    });
  });
}
