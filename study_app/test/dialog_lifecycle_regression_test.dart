import 'package:drift/native.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_app/app.dart';
import 'package:study_app/core/di/providers.dart';
import 'package:study_app/core/storage/app_database.dart';
import 'package:study_app/core/storage/graphic_cache_store.dart';
import 'package:study_app/core/storage/token_store.dart';
import 'package:study_app/core/theme/kandly_theme.dart';
import 'package:study_app/core/widgets/user_tag_dialog.dart';
import 'package:study_app/features/notebooks/data/notebook_repository.dart';
import 'package:study_app/features/notebooks/presentation/page_canvas_view.dart';
import 'package:study_app/features/session/domain/study_models.dart';

Future<
  ({
    SharedPreferences prefs,
    AppDatabase db,
    NotebookRepository repo,
  })
>
_setupHarness() async {
  SharedPreferences.setMockInitialValues({'kandly_onboarding_done': true});
  final prefs = await SharedPreferences.getInstance();
  final db = AppDatabase.forTesting(NativeDatabase.memory());
  final repo = NotebookRepository(
    db: db,
    client: MockClient((_) async => throw http.ClientException('Offline')),
    readConfig: () => const BackendConfig(),
  );
  return (prefs: prefs, db: db, repo: repo);
}

Widget _wrapApp({
  required SharedPreferences prefs,
  required AppDatabase db,
  required NotebookRepository repo,
}) {
  return ProviderScope(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      appDatabaseProvider.overrideWithValue(db),
      graphicCacheStoreProvider.overrideWithValue(GraphicCacheStore.create()),
      tokenStoreProvider.overrideWithValue(TokenStore()),
      initialBackendConfigProvider.overrideWithValue(const BackendConfig()),
      notebookRepositoryProvider.overrideWithValue(repo),
    ],
    child: const KandlyApp(),
  );
}

void main() {
  testWidgets(
    'NotebooksHomeScreen rename & folder dialogs dispose TextEditingControllers cleanly after exit transition',
    (tester) async {
      tester.view.physicalSize = const Size(1194, 834);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final h = await _setupHarness();
      addTearDown(h.db.close);
      await h.repo.createNotebook(title: 'Mi Cuaderno', subjectArea: '');

      await tester.pumpWidget(_wrapApp(prefs: h.prefs, db: h.db, repo: h.repo));
      await tester.pumpAndSettle();

      // Switch to Cuadernos tab.
      await tester.tap(find.text('Cuadernos').first);
      await tester.pumpAndSettle();

      // 1. Open "Cambiar nombre del cuaderno", edit, and save.
      await tester.tap(find.byType(PopupMenuButton<String>).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cambiar nombre'));
      await tester.pumpAndSettle();

      expect(find.text('Cambiar nombre del cuaderno'), findsOneWidget);
      await tester.enterText(find.byType(TextField).last, 'Cuaderno Renombrado');
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Cuaderno Renombrado'), findsWidgets);

      // 2. Open "Cambiar nombre del cuaderno" again and cancel.
      await tester.tap(find.byType(PopupMenuButton<String>).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cambiar nombre'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);

      // 3. Open "Nueva carpeta", create one, then open and cancel.
      await tester.tap(find.text('Nueva carpeta'));
      await tester.pumpAndSettle();
      expect(find.text('Nueva carpeta'), findsWidgets);
      await tester.enterText(find.byType(TextField).last, 'Física');
      await tester.tap(find.text('Crear carpeta'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Física'), findsOneWidget);

      await tester.tap(find.text('Nueva carpeta'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'showCreateUserTagDialog and resolveUserTagDisplay handle dialog exit and underscore input safely',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: MaterialApp(
            theme: ThemeData.light().copyWith(
              extensions: const [KandlyTheme.light],
            ),
            home: Consumer(
              builder: (context, ref, _) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () => showCreateUserTagDialog(context, ref),
                    child: const Text('Abrir etiqueta'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      // Safe resolution for edge-case strings like "_".
      final resolved = resolveUserTagDisplay(
        '___',
        const [],
        theme: KandlyTheme.light,
      );
      expect(resolved.label, isEmpty);

      // Create tag flow.
      await tester.tap(find.text('Abrir etiqueta'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Biología');
      await tester.tap(find.text('Crear etiqueta'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // Cancel tag flow.
      await tester.tap(find.text('Abrir etiqueta'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'NotebookEditorScreen text dialog, edit dialog, thumbnails sheet, orientation resize, and back navigation have zero framework errors',
    (tester) async {
      tester.view.physicalSize = const Size(1194, 834);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final h = await _setupHarness();
      addTearDown(h.db.close);
      await h.repo.createNotebook(title: 'Mi Cuaderno', subjectArea: '');

      await tester.pumpWidget(_wrapApp(prefs: h.prefs, db: h.db, repo: h.repo));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Cuadernos').first);
      await tester.pumpAndSettle();

      // Open notebook (title appears both on cover art and card footer).
      await tester.tap(find.text('Mi Cuaderno').last);
      await tester.pumpAndSettle();

      // Select text box tool and tap canvas with stylus to open "Caja de texto" dialog.
      await tester.tap(find.byTooltip('Caja de texto'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byType(PageCanvasView).first,
        kind: PointerDeviceKind.stylus,
      );
      await tester.pumpAndSettle();

      expect(find.text('Caja de texto'), findsOneWidget);
      await tester.enterText(find.byType(TextField).last, 'Nota de prueba');
      await tester.tap(find.text('Insertar'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Nota de prueba'), findsOneWidget);

      // Switch to Lazo so object interaction is enabled, then double-tap to edit.
      await tester.tap(find.byTooltip('Lazo'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Nota de prueba'));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(find.text('Nota de prueba'));
      await tester.pumpAndSettle();
      expect(find.text('Editar texto'), findsOneWidget);
      await tester.enterText(find.byType(TextField).last, 'Nota editada');
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Nota editada'), findsOneWidget);

      // Open and close thumbnails sheet.
      await tester.tap(find.byTooltip('Miniaturas y plantillas de página'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Nueva hoja'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // Resize between landscape and portrait.
      tester.view.physicalSize = const Size(834, 1194);
      await tester.pumpAndSettle();
      tester.view.physicalSize = const Size(1194, 834);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // Navigate back to Cuadernos.
      await tester.tap(find.byTooltip('Volver a Cuadernos'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Cuadernos'), findsWidgets);
    },
  );
}
