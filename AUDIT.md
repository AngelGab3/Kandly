# Kandly — Auditoría Técnica y Visual (Baseline)

**Fecha de auditoría:** 2026-12-12  
**Commit auditado:** `07b174c` (`main`, Hitos M1–M5 completados)  
**Alcance:** `study_app/` (Flutter), `studio_worker/` (Python), `supabase/` (Postgres + Edge Functions TS), `core_styles/` (TikZ/Matplotlib), `vault/` (solo lectura) y contraste contra `ARCHITECTURE_SPEC.md`, `README.md`, `config.yaml` y `models.yaml`.  
**Estado:** Solo lectura — no se modificó código de producción ni datos de `vault/`.

---

## 1. Métricas Base ("Antes")

| Dimensión | Métrica actual | Observación |
| :--- | :--- | :--- |
| **Líneas de código totales** | `9,263` LOC de producción (`studio_worker`: `4,418`, `study_app/lib`: `3,598`, `supabase`: `912`, `core_styles`: `335`) | Más `251` LOC en `study_app/test/` y `237` LOC en `vault/graphics/showcase/` (sin `.venv` ni `build/`) |
| **Archivo más largo (Flutter)** | `1,014` LOC (`study_app/lib/screens/study_session_screen.dart`) | Meta objetivo: widgets `< 200` LOC |
| **Archivo más largo (Python)** | `631` LOC (`studio_worker/db/local_vault.py`) | Seguido por `cli.py` (585), `collanote.py` (525), `pipeline.py` (442) |
| **Archivo más largo (Supabase)** | `323` LOC (`supabase/functions/evaluate-answer/index.ts`) | Sin validación `zod` ni tests |
| **Pruebas Python** | `0` archivos / `0` tests | 0 % cobertura; `pytest` no instalado |
| **Pruebas Deno / Supabase** | `0` archivos / `0` tests | Sin pruebas de paridad FSRS; `deno` no instalado localmente |
| **Pruebas Flutter** | `2` archivos / `4` tests (`latex_macros_test.dart`, `study_session_widget_test.dart`) | Pasan (`4/4` en 2 s limpiando variables proxy); `0` golden tests, `0` e2e |
| **`flutter analyze`** | `0` issues (`1.9 s`) | Con `flutter_lints: ^6.0.0` |
| **Herramientas Python QA** | Sin `pyproject.toml`, sin `ruff`, sin `mypy`, sin `uv` | `requirements.txt` es un freeze de `82` paquetes transitivos |
| **Artefactos `.pyc` en disco** | `26` archivos `.pyc` (`25` en `studio_worker/**/__pycache__` + `1` en `core_styles/__pycache__`) | No rastreados por git (`.gitignore` los cubre), pero presentes en árbol local |
| **CI / GitHub Actions** | Ninguno (`.github/workflows/` inexistente) | Sin verificación automática en push/PR |
| **Bundle Web (`main.dart.js`)** | `2.63 MB` (`2,627,313` bytes) | Servido por `BaseHTTPRequestHandler` HTTP/1.0 sin gzip/brotli ni cache headers |
| **Arranque Web (localhost)** | `DOMContentLoaded`: `20 ms`, `load`: `29.8 ms` (HTML); boot CanvasKit completo ~`1.8–2.5 s` | Medido vía Chrome DevTools Protocol contra `serve-local` |
| **Estado PWA / Lighthouse** | **Sin Service Worker activo** (`flutter_service_worker.js` se desregistra solo en Flutter 3.41), falta `<meta name="viewport">`, `orientation: portrait-primary` | `lighthouse` CLI no instalado localmente (se instalará/ejecutará en F1/F6 para puntaje numérico antes/después) |
| **Estado real de `vault/knowledge.sqlite`** | `2` notebooks, `2` note_pages, `6` concepts, `5` cards, **`6` fsrs_states**, `1` review_log | **1 fila huérfana** en `fsrs_states` (`bd22182e-3298-429e-bea4-870408403a98`) sin tarjeta en `cards` |

### Top 13 archivos por tamaño (LOC)

| Archivo | LOC | Problema principal |
| :--- | ---: | :--- |
| `study_app/lib/screens/study_session_screen.dart` | 1,014 | `StatefulWidget` monolítico (UI + red + estado + audio + rúbrica + FSRS) |
| `studio_worker/db/local_vault.py` | 631 | DDL, migraciones inline, NumPy cosine search, CRUD, analítica y Markdown en una sola clase |
| `studio_worker/cli.py` | 585 | `argparse` + 140 LOC de plantillas literales TikZ/Matplotlib incrustadas |
| `studio_worker/ingest/collanote.py` | 525 | Escaneo iCloud, decoder Protobuf, rasterizador PIL y PyMuPDF juntos |
| `study_app/lib/widgets/math_scratchpad.dart` | 461 | Canvas, red, debounce, UI y painter con `shouldRepaint => true` |
| `studio_worker/agents/pipeline.py` | 442 | Pipeline secuencial no reanudable con prompts hardcodeados y reparación LaTeX parcial |
| `study_app/lib/utils/latex_macros.dart` | 409 | Parser/sustituidor manual de símbolos Unicode en vez de renderizador LaTeX real |
| `study_app/lib/models/study_models.dart` | 324 | Modelos mutables/manuales sin `freezed` ni `json_serializable` |
| `supabase/functions/evaluate-answer/index.ts` | 323 | Sin `zod`, modelos hardcodeados, errores DB ignorados, bug WebM |
| `studio_worker/agents/router.py` | 323 | Retry con `time.sleep` bloqueante y sin logging estructurado |
| `study_app/lib/services/backend_service.dart` | 319 | Mezcla implementaciones Local y Supabase con `if (_config.mode == ...)` en cada método |
| `studio_worker/sync/supabase_sync.py` | 312 | Accede a `vault._conn`, bug `int(None)` en `step`, sobrescritura no idempotente |
| `studio_worker/api_server.py` | 305 | `BaseHTTPRequestHandler` manual, sin Pydantic/OpenAPI, CORS `*`, bug FSRS doble |

---

## 2. Hallazgos por Severidad

### Crítico (P0 — Bugs funcionales reales o fallos de arquitectura que rompen flujos)

1. **`GraphicZoomViewer` no puede renderizar SVGs — rompe todos los diagramas en modo Supabase Cloud**  
   - **Ubicación:** `study_app/lib/widgets/graphic_zoom_viewer.dart:102, 233`, `study_app/lib/models/study_models.dart:161-162`, `studio_worker/sync/supabase_sync.py:108-115`.  
   - **Evidencia:** `GraphicZoomViewer` dibuja los bytes recibidos exclusivamente con `Image.memory(bytes)` porque `flutter_svg` no está instalado. En modo local funciona solo porque `api_server.py` adjunta `front_png_url`/`back_png_url`; pero `supabase_sync.py` solo sube `.svg` al bucket `card-graphics`. Al usar Supabase 24/7, `Image.memory` falla al decodificar XML SVG.

2. **Divergencia empírica de FSRS entre Python (`py-fsrs 6.3.4`) y TypeScript (`fsrs.ts`) + crash en `sync-supabase` + esquema `step NOT NULL`**  
   - **Ubicación:** `studio_worker/pedagogy/fsrs_scheduler.py:26-53`, `supabase/functions/_shared/fsrs.ts:51-203`, `studio_worker/sync/supabase_sync.py:150`, `supabase/migrations/0001_initial_schema.sql:83`.  
   - **Verificación empírica ejecutada en esta auditoría** (tarjeta nueva y secuencias multi-paso, `t0 = 2026-12-12T12:00:00Z`, `desired_retention = 0.90`):
     - `New → Hard (2)`: `py-fsrs` programa `2026-12-12T12:05:30Z` (`+5m30s`, media de pasos 1m/10m); `fsrs.ts` programa `2026-12-12T12:01:00Z` (`+1m`).
     - `New → Easy (4)`: `py-fsrs` (con `enable_fuzzing=True` por defecto) fuzzifica el intervalo (`6–9 días`, `step: None`); `fsrs.ts` es determinista (`8 días`, `step: 0`).
     - **Secuencias multi-paso (`Learning step=1 → Hard`):** `py-fsrs 6.3.4` produce `S = 2.3065, D = 4.7529`, mientras `fsrs.ts` produce `S = 1.3334, D = 4.7586` (**divergencia del 42 % en estabilidad** y deriva en `nextDifficulty` por clamping distinto del objetivo de reversión a la media).
     - `lapses`: `fsrs_scheduler.py:51` incrementa `lapses` ante cualquier `rating == 1` incluso en `Learning`; `fsrs.ts:189` solo incrementa `lapses` en estado `Review`.
     - **Crash en producción en `supabase_sync.py:150` + restricción SQL:** `"step": int(sj.get("step", 0))` lanza `TypeError` porque `py-fsrs` serializa `"step": None` al graduar a `Review`. Además, `0001_initial_schema.sql:83` define `step int not null default 0`, por lo que alinear `step: null` en `Review` requiere `ALTER TABLE public.fsrs_states ALTER COLUMN step DROP NOT NULL` en la migración F1.

3. **Error PostgREST `PGRST201` (relación ambigua `cards → concepts`) rompe `fetchCards()` en Supabase Cloud**  
   - **Ubicación:** `study_app/lib/services/backend_service.dart:164-168`, `supabase/migrations/0001_initial_schema.sql:58-59`.  
   - **Evidencia:** La tabla `cards` tiene **dos** claves foráneas hacia `public.concepts(id)` (`concept_id` y `bridge_concept_id`), pero `backend_service.dart` consulta `?select=*,fsrs_states(*),concepts(subject_area,notebooks(title))` sin desambiguación (`concepts!cards_concept_id_fkey(...)`). PostgREST responde HTTP 300 `PGRST201`, impidiendo cargar tarjetas en modo Supabase 24/7.

4. **Doble avance FSRS al usar `overrideRating` en Local + funcionalidad inexistente en Supabase Cloud**  
   - **Ubicación:** `studio_worker/agents/evaluator.py:98-116`, `studio_worker/api_server.py:245-272`, `study_app/lib/services/backend_service.dart:298-318`.  
   - **Evidencia:** Cuando una evaluación se completa, `evaluator.py` ya aplica `apply_fsrs_review` y persiste `fsrs_states` + `review_logs` con `suggested_rating`. Si el estudiante ajusta manualmente el botón (`Again / Hard / Good / Easy`), `POST /cards/{id}/rate` vuelve a ejecutar `apply_fsrs_review` sobre el estado **ya actualizado**, incrementando `reps` dos veces y corrompiendo estabilidad/intervalo sin actualizar `review_logs`. En modo Supabase Cloud, `overrideRating()` retorna `null` sin hacer ninguna llamada.

5. **Almacenamiento de gráficos en base64 dentro de `SharedPreferences` (`localStorage` en Web)**  
   - **Ubicación:** `study_app/lib/services/local_cache.dart:58-70`.  
   - **Impacto:** En navegadores (Safari iPad / Chrome), `localStorage` tiene cuota estricta de ~5 MB. Cada PNG/SVG en base64 ocupa 33 % extra; con ~15–25 tarjetas se lanza `QuotaExceededError` y se corrompe el caché de configuración/tarjetas. Además, no existe base relacional `drift` ni cola `pending_sync_queue` para repasos offline.

6. **Grabación WebM incompatible con Groq Whisper en Edge Function `evaluate-answer`**  
   - **Ubicación:** `study_app/lib/services/voice_recorder_web.dart:14` y `supabase/functions/evaluate-answer/index.ts:36-40`.  
   - **Evidencia:** El navegador graba `audio/webm`, pero `evaluate-answer` solo inspecciona `mp4`/`m4a`/`ogg` y cae por defecto a extensión `answer.wav` al enviar el `Blob` a Groq Whisper, causando rechazo o fallos silenciosos hacia fallback.

7. **Errores silenciosos de persistencia y parsing JSON frágil en Supabase Edge Functions**  
   - **Ubicación:** `supabase/functions/evaluate-answer/index.ts:136, 160, 279, 295`, `supabase/functions/pencil-to-latex/index.ts:85, 91`.  
   - **Evidencia:** Las llamadas `supabase.from("fsrs_states").upsert(...)`, `.insert(...)` en `review_logs` y `stroke_documents` no inspeccionan `{ error }`. Asimismo, `JSON.parse(raw)` carece de limpieza de fences Markdown o reparación de backslashes LaTeX (`\ket`, `\frac`), causando HTTP 500 intermitentes.

---

### Alto (P1 — Deuda estructural, seguridad, mantenibilidad y calidad visual severa)

8. **Expiración silenciosa del JWT de Supabase tras 1 hora (sin `refresh_token`) y token en texto plano**  
   - **Ubicación:** `study_app/lib/services/backend_service.dart:109-141`, `study_app/lib/models/study_models.dart:3-59`, `study_app/lib/services/local_cache.dart:35-37`.  
   - **Impacto:** `signInSupabase` solo guarda `access_token` en `SharedPreferences` (`localStorage`) y descarta `refresh_token` y `expires_at`. Tras 60 minutos (TTL estándar de JWT Supabase), todas las llamadas Cloud devuelven `401 Unauthorized` y la app cae silenciosamente a caché obsoleto hasta re-ingresar contraseña manualmente.

9. **Ejecución sin aislamiento de código Python generado por LLM con secretos en el entorno + `pdflatex` sin `-no-shell-escape`**  
   - **Ubicación:** `studio_worker/graphics/compiler.py:40-48, 118-125, 205-212`.  
   - **Impacto:** `compile_matplotlib` ejecuta scripts `.py` emitidos por un LLM vía `subprocess.run` heredando `os.environ.copy()` — exponiendo `GEMINI_API_KEY`, `SUPABASE_SERVICE_ROLE_KEY`, `GROQ_API_KEY` y `RESEND_API_KEY` al subproceso — y sin validación AST de imports permitidos. Asimismo, `compile_tikz` invoca `pdflatex` sin `-no-shell-escape`.

10. **Service Worker auto-desregistrante deja la PWA sin caché offline del shell**  
    - **Ubicación:** `study_app/build/web/flutter_service_worker.js:7-15`, `study_app/web/index.html`, `study_app/web/manifest.json:9`.  
    - **Evidencia:** Flutter 3.41 emite un `flutter_service_worker.js` obsoleto que llama a `self.registration.unregister()` al activarse. Sumado a la ausencia de `<meta name="viewport">` y a `"orientation": "portrait-primary"`, la PWA no cumple criterios offline ni de instalabilidad óptima en iPad horizontal.

11. **Monolito `study_session_screen.dart` (1,014 LOC), bucle infinito de sesión y ausencia de arquitectura de app completa**  
    - **Ubicación:** `study_app/lib/screens/study_session_screen.dart:1-1014` (`_nextCard` línea 216), `study_app/lib/main.dart:26`, `studio_worker/api_server.py:91`.  
    - **Impacto:** No existe pantalla `Home / Hoy`, ni pantalla de `Resultado` (la sesión hace `(_currentIndex + 1) % _cards.length` en bucle infinito y `/cards` devuelve todas las tarjetas sin separar cola `due` de biblioteca), ni `Biblioteca de Conceptos`, ni `go_router`, ni Riverpod. Toda la app entra directo a un único `StatefulWidget` con 19 campos mutables.

12. **Tipografía editorial rota en Flutter Web (fallback silencioso a Roboto)**  
    - **Ubicación:** `study_app/lib/theme/editorial_theme.dart:91-107`, `study_app/pubspec.yaml:74-90`.  
    - **Evidencia visual verificada:** En `docs/audit_screenshots/before_ipad_landscape.png` y `before_mobile.png`, `fontFamily: 'Georgia'` **no se renderiza** en Flutter Web CanvasKit (que no lee fuentes del SO) y cae silenciosamente a Roboto genérico. No hay ninguna fuente empaquetada en `pubspec.yaml`.

13. **Servidor espejo local `api_server.py` artesanal e inseguro**  
    - **Ubicación:** `studio_worker/api_server.py:42-287`.  
    - **Hallazgos concretos:**
      - Ruteo manual con `BaseHTTPRequestHandler` (HTTP/1.0, sin compresión, sin OpenAPI ni validación Pydantic).
      - `Content-Length` leído sin límite máximo (riesgo OOM en red local).
      - Validación de path traversal débil en `/graphics/` (`".." in` en línea 115) y prefijo inseguro `str(candidate).startswith(str(web_root))` en línea 136 en vez de `Path.is_relative_to()`.
      - CORS permisivo `*` sin configuración de orígenes locales; `log_message` silenciado (observabilidad cero).
      - Acceso directo a `vault._conn.execute(...)` violando encapsulación de `LocalVault`.

14. **Cobertura de pruebas casi nula y ausencia de CI**  
    - `studio_worker/`: 0 tests; `supabase/functions/`: 0 tests; `study_app/`: solo 2 archivos (4 casos, sin goldens ni tests de caché/repositorio/e2e). No existe `.github/workflows/`.

15. **Pipeline monolítico no reanudable y fallos de idempotencia en `studio_worker`**  
    - **Ubicación:** `studio_worker/agents/pipeline.py:224-442`, `studio_worker/db/local_vault.py:1-631`.  
    - **Hallazgos:**
      - `state_db.mark_page_processed()` solo se invoca al final del proceso (línea 429). Si falla la compilación gráfica de la tarjeta 2 de 3, la tarjeta 1 ya quedó en SQLite pero la página no se marcó procesada, provocando duplicaciones al reintentar.
      - El hash de páginas PDF (`pipeline.py:271`) solo hashea `get_text("rawdict")`: PDFs escaneados o con anotaciones puramente gráficas colisionan con el mismo hash vacío.
      - `_extract_tikzpicture_only` (líneas 48-56) solo repara 8 escapes concretos (`\begin`, `\bra`, `\frac`, etc.) omitiendo `\theta`, `\tau`, `\times`, `\to`, `\nabla`, `\beta`, `\rho`.
      - `LocalVault` no activa `PRAGMA journal_mode=WAL` (`pragma_journal_mode` actual: `delete`) y carece de índices SQLite para consultas frecuentes (`due`, `status`, `hypercorrection_triggered`).

16. **Integridad de datos en `vault/knowledge.sqlite` y endurecimiento pendiente en Supabase SQL**  
    - **Ubicación:** `vault/knowledge.sqlite`, `supabase/migrations/0001_initial_schema.sql:51-232`.  
    - **Hallazgos:**
      - `vault/knowledge.sqlite` contiene 1 fila huérfana real en `fsrs_states` (`bd22182e-3298-429e-bea4-870408403a98`) sin registro padre en `cards`.
      - `0001_initial_schema.sql` usa nombre genérico en vez de migración con timestamp descriptivo; las políticas RLS usan `auth.uid() = user_id` en lugar de `(select auth.uid()) = user_id` y omiten `to authenticated`; la política `UPDATE` en `storage.objects` (línea 221) carece de cláusula `with check`; faltan índices en FKs (`cards(user_id, status, created_at desc)`, `cards(concept_id)`, `review_logs(user_id, card_id, reviewed_at desc)`, índice parcial para hipercorrecciones pendientes, `concepts(user_id, notebook_id)`); `concepts.subject_area` carece del `CHECK` disciplinar; `fsrs_states.state` carece de `CHECK (state in (0, 1, 2, 3))`; `fsrs_states.step` es `NOT NULL` (incompatible con `Review` en FSRS v6).

17. **Sincronización Supabase no idempotente ni segura ante conflictos**  
    - **Ubicación:** `studio_worker/sync/supabase_sync.py:54, 150, 224, 253-307`.  
    - **Hallazgos:** `push_all` sobrescribe `fsrs_states` remotos sin verificar si el iPad tiene más `reps` o `last_review` más reciente; `pull_reviews` no sincroniza `hypercorrection_resolved` y manipula `vault._conn` directamente.

---

### Medio (P2 — UX, accesibilidad, paridad de plataforma y deuda técnica)

18. **Accesibilidad (WCAG AA / Apple HIG) y responsividad móvil/iPad deficientes**  
    - `math_scratchpad.dart:245-259`: los selectores de color de tinta miden `20×20 px` (muy por debajo del mínimo de `44×44 px`).
    - Cero etiquetas `Semantics` en controles interactivos personalizados (chips de confianza, pizarrón, visor de gráficos).
    - `study_app/web/manifest.json:9` fuerza `"orientation": "portrait-primary"`, contradiciendo el uso principal en iPad horizontal.
    - `study_app/web/index.html` no declara `<meta name="viewport">` explícito ni fondo `#FBF8F1` anti-flash blanco en carga inicial.
    - Sin modo oscuro ("tinta"), sin respeto a `reduce-motion`, sin animaciones editoriales; AppBar muy saturado en `390 px` (ver `before_mobile.png`).
    - `_ScratchpadPainter.shouldRepaint` retorna siempre `true` (`math_scratchpad.dart:460`), repintando el canvas innecesariamente.

19. **Renderizado LaTeX limitado por parser manual**  
    - **Ubicación:** `study_app/lib/widgets/math_markdown_text.dart:1-239`, `study_app/lib/utils/latex_macros.dart:1-409`.  
    - **Impacto:** Solo soporta fracciones simples `\frac`, super/subíndices y reemplazos Unicode; falla visualmente en matrices (`\begin{pmatrix}`), raíces (`\sqrt`), integrales/sumatorias con límites, `\hat`, `\overline`, delimitadores autoescalados `\left(...\right)`.

20. **Grabación de voz ausente en plataformas nativas y sin soporte Push-to-Talk**  
    - **Ubicación:** `study_app/lib/services/voice_recorder_stub.dart:11-15`, `study_session_screen.dart:840-858`.  
    - **Impacto:** En macOS/iOS/iPadOS nativos lanza `UnsupportedError`. En Web solo existe botón toggle (iniciar/detener), sin gesto Push-to-Talk ni retroalimentación visual de duración/nivel.

21. **`ModelRouter` ausente en Edge Functions y sin fallback en `pencil-to-latex`**  
    - **Ubicación:** `supabase/functions/evaluate-answer/index.ts:44, 64, 119, 148`, `supabase/functions/pencil-to-latex/index.ts:57`.  
    - **Impacto:** Modelos hardcodeados fuera de `models.yaml`/variables de entorno; `pencil-to-latex` no implementa fallback a `qwen/qwen2.5-vl-72b-instruct` (NVIDIA NIM) prometido por el spec.

22. **Restos de marca `My_notes`, digest HTML básico, banda de interleaving divergente y riesgo de escape en `osascript`**  
    - `study_app/pubspec.yaml:2` tiene `description: "A new Flutter project."`; `main.dart:15` nombra la app `MyNotesStudyApp`; `local_cache.dart:12-14` usa claves `mynotes_*`; `anki_exporter.py:125,133` usa prefijo `mynotes_`.
    - `local_vault.py:271-272` y `0001_initial_schema.sql:130-131` usan banda de similitud `0.62–0.89`, mientras `ARCHITECTURE_SPEC.md:182` especifica `0.72–0.88`.
    - `studio_worker/sync/notifier.py:35, 72`: muestra slugs técnicos sin traducir (`hypothesis_breaker`, `visual_prediction`), título genérico (`Tu sesión de estudio está lista`), cero miniaturas de diagramas SVG/PNG (prometidas en el spec), y `_send_macos_notification` solo escapa `"` en AppleScript (vulnerable a `\` o saltos de línea).

---

### Bajo (P3 — Empaquetado, higiene de repositorio y entorno)

23. **Gestión de dependencias Python obsoleta:** `studio_worker/requirements.txt` congela 82 paquetes transitivos (incluidos `boto3`, `onnxruntime`, `huggingface_hub` no usados directamente) en lugar de `pyproject.toml` con dependencias directas + lock reproducible `uv.lock`.
24. **Higiene de `.gitignore` y caché local:** `26` `.pyc` en disco (`25` en `studio_worker/**/__pycache__` + `1` en `core_styles/__pycache__`); faltan entradas en `.gitignore` para `.ruff_cache/`, `.mypy_cache/`, `htmlcov/`, `.coverage`, `*.sqlite-wal`, `*.sqlite-shm`, `vault/backups/`.
25. **Dependencias CLI locales pendientes de instalar:** `uv`, `deno`, `ruff`, `mypy`, `pytest` y `lighthouse` no están disponibles en PATH actualmente (se instalarán en Fase F1).

---

## 3. Tabla Comparativa: `ARCHITECTURE_SPEC.md` vs Código Real

| Componente / Promesa en `ARCHITECTURE_SPEC.md` | Estado Real en Código | Brecha / Decisión Requerida |
| :--- | :--- | :--- |
| **`drift` + `sqlite3_flutter_libs` offline-first** (§7.3, §8.1) | **No implementado.** Solo `shared_preferences` con JSON + base64 (`local_cache.dart`). | **Implementar en F3** (`drift` + `drift_flutter` SQLite/IndexedDB + Cache Storage para SVGs). |
| **Cola offline `pending_sync_queue`** (§7.3) | **No implementado.** En modo offline solo se leen tarjetas; no se puede evaluar ni encolar repasos. | **Implementar en F3** con reintentos exponenciales y sincronización automática al reconectar. |
| **`supabase_flutter`** (§8.1) | **No instalado.** Se usa `http` manual contra `/auth/v1/token`, `/rest/v1/cards`, `/storage/v1/...`, pero sin `refresh_token` (JWT expira a 1 h) y con query `concepts(...)` rota por `PGRST201`. | **Decisión explícita en F3:** implementar `SupabaseCloudRepository` con cliente `http` tipado + **renovación automática vía `refresh_token`** + desambiguación `concepts!cards_concept_id_fkey` (evitando bloat Web de `supabase_flutter` y manteniendo el contrato bajo `BackendRepository`). Actualizar spec. |
| **`flutter_math_fork`** (§8.1) | **No instalado.** Parser casero en `math_markdown_text.dart` + `latex_macros.dart` (648 LOC). | **Integrar en F3** (`flutter_math_fork ^0.7.4`, probado en Dart 3.11; con nota explícita sobre su cadencia de mantenimiento lenta y prueba de humo previa antes de depender de él). |
| **`flutter_svg` + `InteractiveViewer`** (§8.1) | **`flutter_svg` no instalado.** `GraphicZoomViewer` usa `Image.memory` (rompe SVGs de Supabase). | **Implementar en F3** con `flutter_svg` (detección automática SVG vs PNG) + `InteractiveViewer`. |
| **`record` + Push-to-Talk** (§8.1, §8.2) | **Parcial.** Solo Web (`MediaRecorder` en `voice_recorder_web.dart`), toggle en vez de push-to-talk; `UnsupportedError` en macOS/iOS. | **Implementar en F3** multiplataforma (`record` nativo + `MediaRecorder` web) con soporte híbrido Push-to-Talk + toggle. |
| **`flutter_local_notifications`** (§2, §8.1) | **No implementado.** Solo existe notificación macOS vía `osascript` en `studio_worker/sync/notifier.py`. | **Implementar en F3** para iOS/iPadOS/macOS y **documentar explícitamente en el spec** que en Web/PWA el recordatorio es vía correo Resend + macOS `launchd`. |
| **`MathScratchpad` con `PKCanvasView` (`UiKitView`) en iPadOS** (§8.2) | **No implementado.** Solo `CustomPaint` Flutter en todas las plataformas (funciona en Safari iPad PWA y macOS). | **Optimizar `CustomPaint` en F3/F4** (suavizado Catmull-Rom + modo solo-stylus/rechazo de palma) y actualizar spec marcando `PKCanvasView` nativo como extensión iOS/iPadOS nativa opcional. |
| **`studio_worker/pyproject.toml`** (§9.1) | **No existe.** Solo `studio_worker/requirements.txt` (82 líneas congeladas). | **Crear en F1** con `uv`, `ruff`, `mypy --strict`, `pytest`. |
| **`ModelRouter` unificado (Python + Edge Functions)** (§4.1) | **Parcial.** Implementado en Python (`router.py`); en TS los modelos están hardcodeados y falta fallback NIM en `pencil-to-latex`. | **Unificar en F1/F2** con configuración por variables de entorno + fallback Qwen2.5-VL en TS. |
| **Paridad FSRS v5/v6 (`target_retention = 0.90`)** (§5.2, README) | **Rota.** Divergencia real en `Hard`, `Easy` (fuzzing), `lapses`, y `step: None` crashea `supabase_sync.py`. | **Corregir y blindar en F1** con `shared/fsrs_parity_vectors.json` ejecutado en `pytest` y `deno test`. |
| **Política bilingüe espejo + 4 arquetipos + max 1 repregunta + presupuesto 8–12** (§5.1–§5.4) | **Implementado** en `pipeline.py`, `evaluator.py`, `daily_run.py`, `hypercorrection.py` (nota: banda interleaving en código es `0.62–0.89` vs `0.72–0.88` en spec). | **Preservar intacto**, cubrir con pruebas unitarias deterministas en F2 y reconciliar la banda en `ARCHITECTURE_SPEC.md` en F6. |
| **Ingesta `.cnote`/`.cpage` + PDFs + TikZ (`dvisvgm --no-fonts`) + Matplotlib + VLM critic** (§3, §6) | **Implementado** y verificado con showcase (`vault/graphics/showcase/`). | **Modularizar en F2** (pasos reanudables + fix hash PDF escaneado) y **alinear estilos en F5**. |
| **Correo matutino Resend con vistas previas de gráficos** (§4.1) | **Parcial.** Envía HTML básico vía Resend, **sin vistas previas de gráficos** y con slugs técnicos crudos. | **Rediseñar en F5** como portada de revista con miniatura SVG/PNG y copy disciplinar. |
| **Paleta editorial `Geometry_and_Physics`** (§1.3) | **Parcial.** Colores base definidos en `EditorialColors`, pero UI es Material 3 plano con Roboto en Web y sin modo oscuro ni tokens semánticos. | **Transformar en F4** según `DESIGN_SYSTEM.md` (`KandlyTheme` `ThemeExtension` claro/oscuro + tipografía empaquetada + ilustraciones). |
| **`launchd` automatización diaria en macOS** (§9.1, M5) | **Implementado** (`install_launchd.sh` + `com.kandly.daily.plist.template`). | **Preservar compatibilidad total** del entrypoint `python -m studio_worker.cli daily-run`. |

---

## 4. Capturas Actuales de la App Web y Digest (Baseline Visual)

Capturadas sin modificar el código, ejecutando la build web actual servida por `studio_worker.cli serve-local` contra los 5 registros reales de `vault/knowledge.sqlite` en Google Chrome 159 (viewport iPad horizontal `1366×900` y móvil `390×844` vía CDP).

### 4.1 iPad Horizontal (`1366 × 900`)
![App Web actual — iPad horizontal](docs/audit_screenshots/before_ipad_landscape.png)

**Defectos visuales observados:**
- **Tipografía:** `Georgia` no carga en CanvasKit; tanto la marca `Kandly` como el titular *"Pure State Vectors vs. Density Matrices"* renderizan en **Roboto** plano sin carácter editorial.
- **Espacio muerto desbalanceado:** ~65 % inferior de la columna izquierda queda vacío en crema plano sin jerarquía ni contexto.
- **Componentes genéricos:** `ChoiceChip` rectangulares planos para Confianza 1-2-3, `Switch` Material estándar, tarjetas blancas con radio `12 px` sin elevación cálida, botones de tinta de `20 px` sin separación táctil.
- **Navegación ausente:** sin Home/Hoy, sin racha ni métricas de calibración, sin biblioteca de conceptos, sin cambio de tema.

### 4.2 Móvil (`390 × 844`)
![App Web actual — Móvil](docs/audit_screenshots/before_mobile.png)

**Defectos visuales observados:**
- **AppBar saturado:** `Kandly`, píldora `Tarjeta 1 de 5`, píldora `Mac Local`, refrescar y ajustes compiten en una sola fila de `390 px` sin holgura; cualquier estado más largo (`Offline (caché)` o `Tarjeta 10 de 12`) desbordará horizontalmente.
- **Pizarrón apretado:** la cabecera de `MathScratchpad` parte en dos líneas pegada a los círculos de tinta (`20 px`) y a los iconos de deshacer/limpiar.
- **Jerarquía plana:** todos los bloques tienen el mismo borde gris y el mismo peso visual, sin diferenciar el enunciado principal de los controles secundarios.

### 4.3 Boletín Matutino HTML Actual (`vault/digests/digest_2026-12-12.html`)
![Morning Digest actual](docs/audit_screenshots/before_morning_digest.png)

**Defectos visuales observados:**
- Titular genérico (*"Tu sesión de estudio está lista"*) en lugar de estética de portada de revista editorial.
- Metadatos exponen identificadores internos crudos (`hypothesis_breaker`, `visual_prediction`, `oral_synthesis`) y `PHYSICS` en inglés mezclado con español.
- No incluye ninguna vista previa visual de los diagramas TikZ/Matplotlib generados (pese a que 4 de las 5 tarjetas tienen SVG compilado).
