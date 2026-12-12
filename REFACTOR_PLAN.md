# Kandly — Plan de Refactorización y Transformación (Fases F1–F6)

**Versión:** 2.0 (Propuesta para aprobación — no se ha editado código aún)  
**Restricciones invariantes:** Costo `$0/mes` (arquitectura híbrida Mac Local + Supabase Free Tier), comportamiento pedagógico preservado (FSRS `0.90`, máx. 1 repregunta socrática, espejo de idioma, 4 arquetipos), compatibilidad continua con `cli` y `daily-run` (`launchd`), backup previo y migración reversible antes de tocar `vault/`.

---

## 1. Resoluciones Explícitas: Spec vs Realidad

Antes de escribir código, cerramos cada brecha detectada en `AUDIT.md` y actualizaremos `ARCHITECTURE_SPEC.md` en F6 para reflejar la realidad exacta:

1. **Persistencia offline real (`drift`):** Implementaremos `drift` + `drift_flutter` (SQLite en macOS/iOS/iPadOS y SQLite WASM + IndexedDB en Web/PWA) para `cards`, `concepts`, `fsrs_states`, `review_logs` y `pending_sync_queue`.
2. **Almacenamiento de gráficos SVG/PNG (cero base64 en `SharedPreferences`):**
   - En Web/PWA: **Cache Storage API** (`window.caches.open('kandly-graphics-v1')` vía `package:web`) con fallback LRU en memoria.
   - En macOS/iOS/iPadOS: archivos en disco bajo `getApplicationSupportDirectory()/graphics_cache/`.
3. **Notificaciones locales (`flutter_local_notifications`):**
   - **Se implementa** en macOS, iOS e iPadOS para recordatorio diario programable desde Ajustes.
   - **Se declara explícitamente en el spec y en la UI de Ajustes** que en Web/PWA Safari/Chrome no existe programación local en segundo plano sin servidor Push; en ese modo el recordatorio diario sigue llegando vía correo matutino Resend y notificación macOS `launchd`.
4. **Voz Push-to-Talk y multiplataforma (`record` + Web `MediaRecorder`):**
   - Implementamos `VoiceRecorder` multiplataforma (Web `MediaRecorder` + paquete `record` en macOS/iOS/iPadOS) con UX híbrida: **mantener pulsado** para Push-to-Talk rápido o **toque simple** para grabaciones largas (30–90 s).
5. **Renderizado LaTeX (`flutter_math_fork`) y SVG (`flutter_svg`):**
   - Integramos `flutter_math_fork` (`^0.7.4`, compatible con Dart 3) junto a nuestro preprocesador `expandStudyMacros` para `\ket`, `\bra`, `\Hilb`, `\SO`, `\extd`, etc., e incorporamos `flutter_svg` en `GraphicZoomViewer` con detección automática de contenido SVG (`<svg`) vs PNG, corrigiendo el bug crítico en Supabase Cloud. *(Nota de mantenimiento: `flutter_math_fork` tiene cadencia de mantenimiento lenta por parte de `simpleclub`; lo probaremos con `flutter pub get` y `flutter build web` al abrir F3, con alternativa documentada en §6 si presentara incompatibilidad con Flutter 3.41).*
6. **`MathScratchpad` (`CustomPaint` vs `PKCanvasView`):**
   - Mantenemos y mejoramos el lienzo Flutter (`shouldRepaint` real, suavizado Catmull-Rom, filtro "Solo Apple Pencil / Stylus" para rechazo de palma en iPad Safari PWA y macOS). Actualizamos `ARCHITECTURE_SPEC.md` para documentar que `PKCanvasView` nativo (`UiKitView`) es una extensión opcional exclusiva de builds Xcode iPadOS, ya que el cliente principal diario opera como PWA en Safari iPad + macOS.
7. **Paridad exacta FSRS (Python ↔ TypeScript) y esquema Postgres compatible:**
   - Fijamos `enable_fuzzing=False` en `py-fsrs` para determinismo multiplataforma y alineamos `supabase/functions/_shared/fsrs.ts` con `py-fsrs` v6 (`Hard` primer paso `= 5m30s`, `lapses` solo en `Review → Again`, `step: null` en `Review`, `shortTermStability` en `Hard` y `nextDifficulty` sin clamping prematuro del objetivo de reversión a la media).
   - En la migración F1 de Supabase ejecutamos `ALTER TABLE public.fsrs_states ALTER COLUMN step DROP NOT NULL` para que `step: null` en tarjetas graduadas a `Review` no viole la restricción SQL actual (`0001_initial_schema.sql:83`).
   - Creamos `shared/fsrs_parity_vectors.json` (incluyendo transiciones multi-paso `New → Learning → Review → Relearning`) consumido por `pytest` y `deno test` con aserción de igualdad exacta en `state`, `step`, `reps`, `lapses`, `due` (`0 s`) y tolerancia `<= 1e-6` en `stability`/`difficulty`.
8. **Corrección del bug de doble evaluación FSRS en `overrideRating`:**
   - Al completar una evaluación, guardamos `pre_review_fsrs_json` junto al `review_log`. Exponemos un contrato dedicado (`POST /cards/{id}/override-rating` en FastAPI y modo `action: "override_rating"` en la Edge Function `evaluate-answer` sin invocar al LLM) que recalcula FSRS desde `pre_review_fsrs_json` y actualiza el último `review_log` en lugar de apilar una segunda revisión.
9. **Cliente Supabase Cloud (`SupabaseCloudRepository`) sin `supabase_flutter`, con `refresh_token` y fix `PGRST201`:**
   - En lugar de añadir el peso del SDK completo `supabase_flutter` al bundle Web, implementamos `SupabaseCloudRepository` sobre cliente `http` tipado detrás de `BackendRepository`, corrigiendo los dos bugs críticos de Cloud: (a) desambiguar el embed PostgREST (`concepts!cards_concept_id_fkey(...)` para eliminar `PGRST201`), y (b) almacenar `refresh_token` + `expires_at` (`flutter_secure_storage` en nativo) con renovación automática `/auth/v1/token?grant_type=refresh_token` antes de expirar el JWT de 1 hora.
10. **Contratos tipados Python ↔ Dart y separación cola `due` vs Biblioteca:**
    - FastAPI + Pydantic v2 expone OpenAPI 3.1 (`studio_worker/openapi.json` validado en tests) con endpoints separados para la cola diaria (`GET /cards/due`) y el catálogo completo (`GET /cards`), eliminando el bucle infinito de la sesión. Los modelos Dart se mantienen con `freezed` + `json_serializable` y se verifican mediante pruebas de contrato automatizadas contra fixtures Pydantic/Edge Functions.
11. **Seguridad del compilador gráfico y Service Worker PWA:**
    - En F2 aislamos `compile_matplotlib` pasando un entorno mínimo sin API keys (`PATH`, `PYTHONPATH`, `OUTPUT_SVG`, `OUTPUT_PNG`, `MPLBACKEND`) + validación AST de imports permitidos, y añadimos `-no-shell-escape` a `pdflatex`.
    - En F3/F4 reemplazamos el `flutter_service_worker.js` auto-desregistrante de Flutter 3.41 por un Service Worker ligero de precaché del app-shell + `<meta name="viewport">` y `"orientation": "any"` en `manifest.json` para habilitar caché offline real y puntaje Lighthouse PWA alto.

---

## 2. Arquitectura Objetivo

### 2.1 `study_app/` (Flutter — Feature-First)
```text
study_app/lib/
├── main.dart
├── app.dart
├── core/
│   ├── theme/          # KandlyTheme (ThemeExtension claro/oscuro), tipografía, textura
│   ├── router/         # GoRouter: /, /session, /session/summary, /library, /settings
│   ├── di/             # Providers Riverpod (BackendRepository, DriftDB, GraphicStore, Notifier)
│   ├── errors/         # AppFailure sealed hierarchy + mapeo amigable
│   ├── storage/        # Drift AppDatabase (tablas + pending_sync_queue), GraphicCacheStore, LegacyCacheMigrator
│   └── widgets/        # EditorialScaffold, PaperGrainOverlay, SubjectPill, HandUnderline, EditorialSvgAccent
└── features/
    ├── home/           # data/ domain/ presentation/ (Bento grid Hoy, KPI strip, mapa de materias, calibración)
    ├── session/        # data/ domain/ presentation/ (BackendRepository, LocalMirrorRepo, SupabaseCloudRepo, OfflineSyncRepo, SessionController + widgets <200 LOC)
    ├── review/         # data/ domain/ presentation/ (ConfidenceStampBar, RubricBreakdownCard, FormalSynthesisCard, HypercorrectionBanner, FsrsRatingBar, SessionSummaryScreen)
    ├── scratchpad/     # data/ domain/ presentation/ (ScratchpadController, MathScratchpad, StrokePainter)
    ├── library/        # data/ domain/ presentation/ (ConceptLibraryScreen, filtros offline en drift, ConceptDetailSheet)
    └── settings/       # data/ domain/ presentation/ (SettingsScreen, tema, backend, sync queue, notificaciones)
```

### 2.2 `studio_worker/` (Python — Capas Limpias)
```text
studio_worker/
├── pyproject.toml                  # uv + ruff + mypy --strict + pytest
├── domain/
│   ├── entities.py                 # Pydantic v2: Notebook, Concept, Card, AtomicRubric, FsrsState, ReviewLog
│   ├── fsrs.py                     # Reglas puras FSRS (sin I/O, determinista)
│   └── contracts.py                # Request/Response HTTP compartidos (OpenAPI)
├── services/
│   ├── pipeline.py                 # Orquestador reanudable: extract -> distill -> rubric -> graphic -> audit -> persist
│   ├── evaluator.py                # Evaluación socrática bilingüe + overrideRating limpio
│   ├── hypercorrection.py          # Generación de contraejemplos visuales
│   └── daily_cycle.py              # Ciclo diario unificado
├── adapters/
│   ├── llm_router.py               # ModelRouter (LiteLLM + Protocol inyectable para mocks) + structlog
│   ├── vault_sqlite.py             # Repositorio SQLite (WAL, índices, sin acceso a _conn externo)
│   ├── state_store.py              # StateDB + checkpoints reanudables por página/etapa
│   ├── markdown_mirror.py          # Escritura de notas/tarjetas .md en vault/
│   ├── vector_index.py             # Deduplicación e interleaving semántico (NumPy)
│   ├── collanote_reader.py         # Parser .cnote/.cpage + rasterizador + hash PDF robusto (texto + render)
│   ├── graphic_compiler.py         # Compilador TikZ/Matplotlib + visual healing
│   ├── supabase_client.py          # Sync idempotente por timestamps/reps + fix step=None
│   ├── digest_notifier.py          # Morning digest portada de revista (Resend + macOS seguro)
│   └── anki_exporter.py            # Exportador .apkg con prefijo kandly_
├── entrypoints/
│   ├── api.py                      # FastAPI + Pydantic v2 + CORS restringido + gzip + static web + OpenAPI
│   ├── cli.py                      # Typer CLI (preservando todos los subcomandos actuales)
│   └── daily_run.py                # Entrypoint directo para launchd
├── cli.py                          # Shim delgado -> entrypoints.cli (100 % compatible con `python -m studio_worker.cli`)
├── scripts/
│   ├── migrate_vault.py            # Backup automático + migración reversible (up / down / --dry-run)
│   └── ...                         # install_launchd.sh / uninstall_launchd.sh / plist intactos
└── tests/                          # Unitarias dominio, pipeline mockeado, contrato FastAPI, paridad FSRS
```

### 2.3 `supabase/` y `shared/`
- `shared/fsrs_parity_vectors.json`: vectores canónicos compartidos entre Python (`pytest`) y Deno (`deno test`).
- `supabase/migrations/`: migraciones con timestamp descriptivo (`20261209000001_initial_kandly_schema.sql` + `20261212000002_harden_rls_indexes_constraints.sql`).
- `supabase/functions/_shared/`: `fsrs.ts` (paridad exacta), `schemas.ts` (esquemas `zod`), `json_repair.ts`, `model_router.ts` (configurable por env + fallback Qwen2.5-VL), `cors.ts`.
- `supabase/functions/tests/`: pruebas `deno test` para paridad FSRS, esquemas `zod` y `json_repair`.

---

## 3. Dependencias Nuevas (Justificadas en 1 Línea)

### Flutter (`study_app/pubspec.yaml`)
| Paquete | Justificación (1 línea) |
| :--- | :--- |
| `flutter_riverpod` + `riverpod_annotation` (+ `riverpod_generator` dev) | Gestión de estado reactiva, inyección de dependencias tipada y controladores fácilmente testeables. |
| `freezed_annotation` + `json_annotation` (+ `freezed`, `json_serializable`, `build_runner` dev) | Modelos de dominio y contratos API inmutables con igualdad estructural y serialización segura. |
| `go_router` | Navegación declarativa con deep links web/PWA entre Home, Sesión, Resultado, Biblioteca y Ajustes. |
| `drift` + `drift_flutter` + `sqlite3_flutter_libs` (+ `drift_dev` dev) | Persistencia relacional offline-first real (SQLite en nativo y SQLite WASM/IndexedDB en Web). |
| `path_provider` | Resolución estándar del directorio de caché en disco para SVGs en macOS/iOS/iPadOS. |
| `flutter_svg` | Renderizado vectorial nativo de diagramas TikZ/Matplotlib `.svg` (corrige fallo crítico en Supabase Cloud) e ilustraciones propias. |
| `flutter_math_fork` | Renderizado LaTeX nativo offline para matrices, integrales, fracciones y notación de Dirac sin WebView *(mantenimiento lento; smoke-test al inicio de F3)*. |
| `flutter_animate` | Coreografía declarativa de micro-animaciones editoriales (180–320 ms) con soporte `reduce-motion`. |
| `flutter_secure_storage` | Almacenamiento cifrado en Keychain para `access_token` y `refresh_token` de Supabase en macOS/iOS/iPadOS. |
| `record` | Grabación de audio multiplataforma en macOS/iOS/iPadOS complementando `MediaRecorder` en Web. |
| `flutter_local_notifications` | Recordatorio diario local en macOS/iOS/iPadOS sin requerir cuenta Apple Developer / APNs. |
| `mocktail` *(dev)* | Dobles de prueba tipados sin generación adicional para tests unitarios, controladores y repositorios. |

### Python (`studio_worker/pyproject.toml`)
| Paquete | Justificación (1 línea) |
| :--- | :--- |
| `fastapi` + `uvicorn[standard]` | Reemplazo tipado de `api_server.py` con Pydantic v2, OpenAPI 3.1, compresión GZip y CORS seguro. |
| `typer` | CLI moderna tipada con ayuda automática preservando todos los subcomandos actuales. |
| `structlog` | Logging estructurado JSON/consola para trazabilidad del pipeline, sync y API. |
| `pytest` + `pytest-cov` *(dev)* | Ejecución y medición de cobertura de pruebas unitarias, contrato API y paridad FSRS. |
| `ruff` *(dev)* | Linter y formateador Python ultrarrápido en reemplazo de múltiples herramientas. |
| `mypy` + `types-PyYAML` *(dev)* | Verificación estática estricta (`mypy --strict`) en dominio, servicios y adaptadores. |

### Supabase Edge Functions (Deno)
| Paquete | Justificación (1 línea) |
| :--- | :--- |
| `zod` (`jsr:@zod/zod`) | Validación de esquemas en tiempo de ejecución para entradas y salidas de Edge Functions. |
| `@std/assert` *(test)* | Aserciones estándar de Deno para pruebas de paridad FSRS y validación de esquemas. |

*(Ninguna dependencia está abandonada/descontinuada; el único paquete con cadencia de mantenimiento lenta es `flutter_math_fork` `0.7.4`, mitigado explícitamente con smoke-test previo y fallback en §6).*

---

## 4. Plan de Ejecución en 6 Fases (1 Commit por Fase)

| Fase | Objetivo y Entregables | Verificación obligatoria al cierre |
| :--- | :--- | :--- |
| **F1 — Tooling, Calidad Base y Paridad FSRS** | Instalar `uv`/`deno` en entorno local; crear `studio_worker/pyproject.toml`; limpiar los 26 `.pyc` y endurecer `.gitignore`; completar `.env.example`; crear `shared/fsrs_parity_vectors.json` (incluyendo secuencias multi-paso); alinear `fsrs_scheduler.py` + `supabase/functions/_shared/fsrs.ts` (`shortTermStability`, `nextDifficulty`, `step: null`); tipar Edge Functions con `zod`, arreglar bug WebM, error-checking DB, `json_repair` y fallback NIM; migración SQL con nombres descriptivos endureciendo RLS/índices/constraints + `ALTER TABLE fsrs_states ALTER COLUMN step DROP NOT NULL`. | `ruff check`, `mypy --strict` (en módulos F1), `pytest` (paridad FSRS), `deno test` (paridad FSRS + `zod`). |
| **F2 — Backend Python FastAPI + Capas Limpias** | Backup previo de `vault/` + script reversible `migrate_vault.py` (WAL, índices, checkpoints, limpieza de fila huérfana); refactorizar `studio_worker` en `domain/`, `services/`, `adapters/`, `entrypoints/` (FastAPI + Pydantic v2 + OpenAPI + `/cards/due` vs `/cards`, Typer CLI con shim `studio_worker.cli`, `structlog`); pipeline reanudable en 6 etapas (`extract→distill→rubric→graphic→audit→persist`) testeable con LLM simulado; aislar `compile_matplotlib` (env sin secretos + allowlist AST) y añadir `-no-shell-escape` a `pdflatex`; corregir bug `overrideRating` y crash `step=None` en `supabase_sync`. | `ruff`, `mypy --strict`, `pytest --cov`, verificación CLI (`status`, `list-cards`, `daily-run --dry-run-email --skip-ingest --skip-sync`) y exportación `openapi.json`. |
| **F3 — Flutter Arquitectura Feature-First + Drift + Offline Sync** | Reorganizar `study_app` en `core/` + `features/`; integrar Riverpod + Freezed + `go_router`; implementar `drift` + `GraphicCacheStore` (Cache Storage web / disco nativo) + `pending_sync_queue` + `LegacyCacheMigrator`; separar `BackendRepository` (`LocalMirrorRepository` + `SupabaseCloudRepository` con fix `PGRST201` y `refresh_token` automático vía `flutter_secure_storage`); partir `study_session_screen.dart` en widgets `< 200` LOC y controladores (eliminando bucle infinito); integrar `flutter_svg`, `flutter_math_fork`, `record`, `flutter_local_notifications`; arreglar `pubspec.yaml`, `manifest.json` (`orientation: any`), `index.html` (`viewport`) y Service Worker offline del shell PWA. | `flutter analyze`, `flutter test` (unitarios dominio, migrador caché, contrato Dart↔OpenAPI, repositorio offline), `flutter build web`. |
| **F4 — Design System Editorial Cálido + Pantallas + Animaciones** | Empaquetar `Fraunces`, `Inter`, `JetBrains Mono` + textura `paper_grain_128.png` + SVGs `assets/illustrations/`; implementar `KandlyTheme` `ThemeExtension` (Papel Claro + Tinta Oscura); construir pantallas completas (`Home/Hoy` bento, `Sesión` 2-col iPad/móvil, `Resultado`, `Biblioteca`, `Ajustes`); implementar momentos clave (sellos confianza con háptica, page reveal, subrayado naranja animado hipercorrección); `flutter_animate` + `reduce-motion` + accesibilidad AA. | `flutter analyze`, `flutter test` (incluyendo **golden tests** de widgets clave y **test e2e** de sesión completa), `flutter build web`, **capturas después** (Home, Sesión, Resultado, Hypercorrection en iPad horizontal y móvil). |
| **F5 — Gráficos Editoriales + Morning Digest Portada** | Alinear `core_styles/lab_style.py` y `core_styles/study_graphics.sty` con los nuevos tokens pastel/editorial; recompilar `showcase-graphics` verificando 0 errores LaTeX y salida visual; rediseñar `digest_notifier.py` como portada de revista editorial con vista previa de diagrama y copy 100 % disciplinar (escapado seguro de `osascript`). | `pytest`, `showcase-graphics`, `send-digest --dry-run` + captura visual antes/después del digest HTML. |
| **F6 — CI (GitHub Actions), Documentación y Métricas Finales** | Crear `.github/workflows/ci.yml` (Python lint/type/test, Dart analyze/test/build web, Deno test); actualizar `ARCHITECTURE_SPEC.md` y `README.md` al estado real; medir cobertura final, LOC máx, tiempo de arranque web, **Lighthouse PWA** y compilar reporte final con galería comparativa antes/después. | Suite completa verde (`ruff`, `mypy`, `pytest`, `flutter analyze`, `flutter test`, `deno test`, `flutter build web`, Lighthouse PWA). |

---

## 5. Estrategia de Migración de Datos (Cero Pérdida y Reversible)

### 5.1 Migración del Caché Flutter (`SharedPreferences` → `drift` + Cache Storage)
Ejecutada automáticamente una sola vez al arrancar F3 (`LegacyCacheMigrator`):
1. Verifica bandera `kandly_cache_migrated_v2`. Si ya es `true`, sale inmediatamente.
2. Conserva intacta la configuración de conexión (`mynotes_backend_config_v1` → `kandly_backend_config_v2`).
3. Lee `mynotes_cached_cards_v1` (JSON) e inserta las tarjetas en la tabla `cards` de `drift` dentro de una transacción atómica.
4. Itera claves `mynotes_graphic_b64_*`, decodifica base64 y escribe cada binario en `GraphicCacheStore` (Cache Storage API en Web / disco en nativo).
5. Solo tras confirmar escritura exitosa en `drift` y `GraphicCacheStore`, marca `kandly_cache_migrated_v2 = true` y elimina las claves `mynotes_graphic_b64_*` de `SharedPreferences`, liberando la cuota de `localStorage`. Si ocurre cualquier error, no borra el origen y reintenta en el siguiente arranque.

### 5.2 Migración de `vault/knowledge.sqlite` (Datos Reales)
El archivo real `/Users/vero/Documents/My_notes/vault/knowledge.sqlite` (5 tarjetas activas, 6 conceptos, 1 review_log y 1 fila huérfana en `fsrs_states`) se migra exclusivamente mediante `studio_worker/scripts/migrate_vault.py`:
1. **Backup obligatorio previo:** antes de modificar una sola fila, copia `vault/knowledge.sqlite` (más `vault/.studio_state.sqlite`) a `vault/backups/knowledge_<YYYYMMDD_HHMMSS>.sqlite.bak` con verificación `sha256`.
2. **Operaciones `up` (idempotentes, dentro de transacción):**
   - Activa `PRAGMA journal_mode=WAL;` y `PRAGMA foreign_keys=ON;`.
   - Añade índices SQLite (`idx_cards_status_release`, `idx_fsrs_due`, `idx_review_logs_hc_pending`).
   - Añade columna `pre_review_fsrs_json TEXT` a `review_logs` (nullable para compatibilidad retroactiva).
   - Exporta la fila huérfana `fsrs_states.card_id = 'bd22182e-3298-429e-bea4-870408403a98'` a `vault/backups/orphan_fsrs_<timestamp>.json` antes de removerla.
   - Crea tabla `schema_migrations(version, applied_at)` y tabla `pipeline_checkpoints` en `StateDB`.
3. **Operación `down` (reversible):** restaura exactamente el snapshot `.sqlite.bak` verificado por `sha256` o revierte los cambios de esquema/datos.

---

## 6. Matriz de Riesgos y Mitigaciones

| Riesgo | Probabilidad / Impacto | Mitigación concreta |
| :--- | :--- | :--- |
| **`drift` en Web (WASM + `sqlite3.wasm` / `drift_worker.js`) en Safari iPad** | Media / Alto | Usar `drift_flutter` con `DriftWebOptions` sirviendo `sqlite3.wasm` y `drift_worker.js` desde `study_app/web/` (verificados en `flutter build web` y servidos con `Content-Type: application/wasm` en FastAPI) + fallback transparente a IndexedDB si OPFS no está disponible en HTTP local sin HTTPS. |
| **Compatibilidad de `flutter_math_fork` con Flutter 3.41 / Dart 3.11** | Media / Medio | Probar resolución de `pub get` y `flutter build web` al inicio de F3; si existiera conflicto menor de SDK constraint, evaluar versión parcheada activa o fallback limpio sobre nuestro motor LaTeX extendido, documentándolo antes de avanzar. |
| **Falta de `uv` y `deno` en entorno local actual** | Alta / Medio | Instalar `uv` y `deno` al inicio de F1 (o vía Homebrew/instalador oficial) antes de correr la verificación F1; ambos quedan fijados por versión en CI. |
| **Ruptura de `launchd` (`com.kandly.daily.plist`) o comandos CLI usados en `README.md`** | Baja / Alto | Mantener el módulo shim `studio_worker/cli.py` delegando a `studio_worker/entrypoints/cli.py` con los mismos nombres exactos de subcomandos y flags (`daily-run`, `serve-local`, `process-note`, etc.), más test de humo CLI en cada fase. |
| **Tamaño del bundle Web al añadir fuentes + paquetes** | Media / Bajo | Subsetting o inclusión selectiva de pesos usados de `Fraunces`/`Inter`/`JetBrains Mono` (`.ttf`/`.woff2`), servir gzip/brotli desde FastAPI (`GZipMiddleware`), y medir impacto real en arranque y Lighthouse en F6. |
| **Golden tests frágiles entre macOS local y Linux en GitHub Actions** | Alta / Medio | Usar fuentes empaquetadas (no fuentes de sistema) en todos los golden tests y generar/comparar tolerancia mínima o ejecutar golden tests con el mismo renderer de Flutter + `loadAppFonts()` en test harness. |

---

## Próximo Paso

Quedo a la espera de tu aprobación de `AUDIT.md`, `DESIGN_SYSTEM.md` y `REFACTOR_PLAN.md` (o de cualquier ajuste que quieras en paleta, alcance o decisiones spec-vs-código) antes de iniciar **Fase F1: Tooling, Calidad Base y Paridad FSRS**.
