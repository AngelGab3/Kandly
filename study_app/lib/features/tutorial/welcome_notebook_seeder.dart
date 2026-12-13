import 'dart:math' as math;

import '../../../core/storage/app_database.dart';
import '../notebooks/data/notebook_repository.dart';
import '../notebooks/domain/notebook_models.dart';

/// Seeds an interactive "Cuaderno de Bienvenida" preloaded with sample handwritten strokes,
/// rendered LaTeX equations, a Socratic marginal note, and a ready-to-view Structured Editorial
/// Document so new users and friends can immediately test every Kandly Studio v2 tool.
class WelcomeNotebookSeeder {
  static const String welcomeNotebookId = '00000000-0000-4000-8000-000000000001';
  static const String welcomePageId = '00000000-0000-4000-8000-000000000011';

  static Future<StudioNotebook> ensureWelcomeNotebook(AppDatabase db) async {
    final existing = await db.loadLocalNotebookDocument(welcomeNotebookId);
    if (existing != null) return existing;
    final nb = buildWelcomeNotebook();
    await db.upsertLocalNotebook(nb);
    return nb;
  }

  static StudioNotebook buildWelcomeNotebook() {
    final nowIso = DateTime.now().toUtc().toIso8601String();

    // Sample handwritten wave + circle strokes so friends can test Lasso, Eraser & Auto-Shape immediately
    final wavePts = <InkPoint>[
      for (var i = 0; i <= 42; i++)
        InkPoint(
          x: 90.0 + i * 10.5,
          y: 340.0 + 28.0 * math.sin(i * 0.32),
          pressure: 0.9 + 0.2 * math.sin(i * 0.25),
          timestampMs: i * 12,
        ),
    ];
    final highlightPts = <InkPoint>[
      const InkPoint(x: 84, y: 128, pressure: 1.0, timestampMs: 0),
      const InkPoint(x: 520, y: 128, pressure: 1.0, timestampMs: 120),
    ];
    final circlePts = <InkPoint>[
      for (var i = 0; i <= 36; i++)
        InkPoint(
          x: 210.0 + 54.0 * math.cos(2 * math.pi * i / 36),
          y: 520.0 + 54.0 * math.sin(2 * math.pi * i / 36),
          pressure: 1.0,
          timestampMs: i * 10,
        ),
    ];

    final strokes = <InkStroke>[
      InkStroke(
        id: 'welcome_hl_1',
        tool: InkToolKind.highlighter,
        colorArgb: 0xFFF2C94C,
        baseWidth: 7.0,
        opacity: 0.36,
        isStraightLine: true,
        points: highlightPts,
      ),
      InkStroke(
        id: 'welcome_wave_1',
        tool: InkToolKind.fountainPen,
        colorArgb: 0xFF1B365D,
        baseWidth: 2.8,
        points: wavePts,
      ),
      InkStroke(
        id: 'welcome_circle_1',
        tool: InkToolKind.fountainPen,
        colorArgb: 0xFFE65C00,
        baseWidth: 2.6,
        points: circlePts,
      ),
    ];

    final objects = <CanvasObject>[
      const CanvasObject(
        id: 'welcome_obj_title',
        pageId: welcomePageId,
        objectType: CanvasObjectType.text,
        x: 78,
        y: 88,
        width: 470,
        height: 76,
        data: {
          'text':
              '¡Bienvenido a Kandly Studio v2!\nPrueba escribir con Apple Pencil (la hoja no se moverá), rodea la onda con el Lazo Libre o alterna a "Documento" arriba.',
        },
      ),
      const CanvasObject(
        id: 'welcome_obj_latex',
        pageId: welcomePageId,
        objectType: CanvasObjectType.latex,
        x: 84,
        y: 210,
        width: 390,
        height: 70,
        data: {
          'latex': r'\int_{\partial \Omega} \omega = \int_{\Omega} \mathrm{d}\omega',
        },
      ),
      const CanvasObject(
        id: 'welcome_obj_note',
        pageId: welcomePageId,
        objectType: CanvasObjectType.socraticNote,
        x: 548,
        y: 204,
        width: 236,
        height: 184,
        data: {
          'verdict': 'sound',
          'marginal_note':
              'El Teorema de Stokes generalizado unifica Green, Gauss y el Teorema Fundamental del Cálculo.',
          'socratic_question':
              '¿Qué orientación debe inducirse en la frontera ∂Ω para preservar el signo?',
        },
      ),
    ];

    const sampleStructuredDoc = r'''# Cuaderno de Bienvenida · Kandly Studio v2

> **Definición (Variedad con frontera orientada):** Sea $\Omega$ una variedad diferenciable orientada de dimensión $n$ con frontera suave $\partial \Omega$ equipada con la orientación inducida por la normal saliente.

> **Teorema (Teorema de Stokes Generalizado):** Para toda $(n-1)$-forma diferencial $\omega$ de clase $C^1$ con soporte compacto en $\Omega$, se cumple:

$$\int_{\partial \Omega} \omega = \int_{\Omega} \mathrm{d}\omega$$

## Cómo sacar el máximo provecho en 60 segundos

- **Apple Pencil sin deslizamientos:** Escribe libremente; el lápiz nunca moverá la hoja. Usa 1 o 2 dedos para desplazar y hacer zoom.
- **Lazo Libre real:** Rodea trazos con la forma que quieras; el contorno libre se conserva para moverlos o aplicar **Lazo Cognitivo** (OCR → LaTeX, Auditar, Destilar Flashcard).
- **Documento Editorial:** Pulsa **Convertir esta página** arriba para transformar apuntes manuscritos en tipografía limpia, ecuaciones LaTeX y diagramas exportables a `.pdf`, `.md` o `.tex`.
''';

    final page = NotebookPage(
      id: welcomePageId,
      notebookId: welcomeNotebookId,
      pageIndex: 0,
      orientation: PageOrientation.portrait,
      template: PaperTemplate.dotGrid,
      ocrMarkdown:
          'Teorema de Stokes generalizado: integral sobre frontera dOmega de omega igual a integral sobre Omega de d omega.',
      structuredDocMarkdown: sampleStructuredDoc,
      strokes: strokes,
      objects: objects,
      updatedAt: nowIso,
    );

    return StudioNotebook(
      id: welcomeNotebookId,
      title: 'Cuaderno de Bienvenida',
      subjectArea: 'interdisciplinary',
      language: 'es',
      sourceType: 'kandly_native',
      coverColor: '#2563EB',
      coverStyle: NotebookCoverStyle.editorial,
      includeInFlashcards: true,
      structuredDocMarkdown: sampleStructuredDoc,
      defaultTemplate: PaperTemplate.dotGrid,
      pageCount: 1,
      updatedAt: nowIso,
      pages: [page],
    );
  }

  static Future<StudioNotebook> recreateFreshWelcomeNotebook(
    NotebookRepository repo,
    AppDatabase db,
  ) async {
    final nb = buildWelcomeNotebook();
    await db.upsertLocalNotebook(nb);
    return nb;
  }
}
