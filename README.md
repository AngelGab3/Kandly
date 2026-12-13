# Kandly

**Kandly** es un sistema personal de consolidación neurocognitiva para **Física, Matemáticas y Computación** conectado directamente a tus apuntes manuscritos del iPad con Apple Pencil.

En lugar de tarjetas genéricas de memoria literal, Kandly lee tus cuadernos de CollaNote (`.cnote`) y PDFs, destila los conceptos de mayor densidad estructural, genera diagramas editoriales en **LaTeX/TikZ** y **Matplotlib** auditados visualmente por un VLM, y evalúa tu comprensión conceptual por **voz, texto o trazos manuscritos** aplicando ciencia cognitiva moderna.

---

## Sistema Visual ("Kandly × Apple HIG", v3)

Diseñado para sentirse como una app nativa de iPadOS (inspirado en *Apple Human Interface Guidelines*, *Things 3* y *Craft*) conservando la identidad editorial cálida de [`AngelGab3/Geometry_and_Physics`](https://github.com/AngelGab3/Geometry_and_Physics): **Papel Claro `#FBF8F1`** y **Tinta Oscura `#141210`**, naranja Kandly como único acento de marca, tipografía empaquetada OFL (**Inter** para interfaz, **Fraunces** para títulos de concepto y display, **JetBrains Mono** para LaTeX/datos), navegación adaptable (`NavigationSplitView` en iPad horizontal y tab bar translúcida en compacto) y flujo progresivo en 4 pasos durante las sesiones de repaso. Ver [DESIGN_SYSTEM.md](DESIGN_SYSTEM.md).

| Diagrama TikZ (`pdflatex` → `dvisvgm`) | Retrato de Fase Matplotlib (`lab_style.py`) |
| :---: | :---: |
| ![TikZ Quantum Isometry](vault/graphics/showcase/tikz_quantum_isometry.png) | ![Matplotlib Hamiltonian Flow](vault/graphics/showcase/mpl_hamiltonian_flow.png) |

---

## Principios Pedagógicos y Neurocognitivos

- **Calibración Metacognitiva (`Confianza: [ 1 · 2 · 3 ]`) + *Hypercorrection Effect*:** Obliga a registrar tu certeza antes de evaluar. Un fallo conceptual con confianza máxima (`3`) dispara un subrayado animado editorial y agenda automáticamente un **contraejemplo visual** en el siguiente ciclo.
- **Evaluador Socrático Bilingüe (máximo 1 repregunta):** Evalúa proposición por proposición contra una `atomic_rubric` precomputada, aceptando español, inglés o mezcla (*code-switching*) sin penalización. Si omites una hipótesis clave, formula una sola pregunta guía de frontera antes de revelar la síntesis formal.
- **Cuatro Arquetipos Activos:** *Síntesis Oral* (`oral_synthesis`), *Ruptura de Hipótesis* (`hypothesis_breaker`), *Predicción Visual* (`visual_prediction`) y *Puente Semántico* (`semantic_bridge`, ~25 % *interleaving* translingüe con embeddings `768d`).
- **Espejo del Cuaderno:** Cuadernos en inglés generan tarjetas en inglés; cuadernos en español generan tarjetas en español.
- **Motor FSRS (`desired_retention = 0.90`):** Planificación paritaria en Python y TypeScript validada contra vectores deterministas compartidos ([`shared/fsrs_parity_vectors.json`](shared/fsrs_parity_vectors.json)).

---

## Arquitectura Híbrida (\$0/mes en servidores)

```text
Kandly/
├── .github/workflows/ci.yml # CI completa (Ruff, Mypy strict, Pytest, Deno, Flutter build/tests)
├── ARCHITECTURE_SPEC.md     # Especificación de arquitectura, datos y contratos
├── DESIGN_SYSTEM.md         # Tokens Papel/Tinta, tipografía y accesibilidad WCAG AA
├── config.yaml              # Exclusiones CollaNote y presupuesto cognitivo diario
├── models.yaml              # ModelRouter desacoplado (Gemini, Groq, NVIDIA NIM)
├── shared/                  # Vectores compartidos de paridad FSRS Python <-> Deno
├── core_styles/             # study_graphics.sty (TikZ) + lab_style.py (Matplotlib)
├── studio_worker/           # Obrador Python por capas: domain/, adapters/, services/, entrypoints/ (FastAPI + Typer)
├── supabase/                # Migraciones PostgreSQL + pgvector (HNSW), Storage RLS y Edge Functions (Zod + TS)
└── study_app/               # App Flutter feature-first (Riverpod, Freezed, GoRouter, Drift SQLite/IndexedDB)
```

---

## Inicio Rápido

### 1. Configurar credenciales locales
```bash
cp .env.example .env
# Agrega tu GEMINI_API_KEY (y opcionalmente GROQ_API_KEY / NVIDIA_API_KEY / SUPABASE_*)
```

### 2. Instalar entorno Python de `studio_worker` (`uv`)
```bash
uv sync --project studio_worker
```

### 3. Comandos principales
```bash
# Verificar herramientas (MacTeX, Flutter, llaves del ModelRouter)
PYTHONPATH=. uv run --project studio_worker python -m studio_worker.cli status

# Escanear cuadernos de CollaNote (.cnote en iCloud) y PDFs en inbox_pdfs/
PYTHONPATH=. uv run --project studio_worker python -m studio_worker.cli scan

# Procesar páginas nuevas, extraer conceptos, generar tarjetas y compilar SVGs auditados
PYTHONPATH=. uv run --project studio_worker python -m studio_worker.cli process-note "Quantum Computing" --pages 0 --max-cards 2

# Exportar mazo abierto compatible con Anki (.apkg con SVGs adjuntos)
PYTHONPATH=. uv run --project studio_worker python -m studio_worker.cli export-anki

# Resolver hipercorrecciones pendientes (contraejemplos visuales) y enviar boletín editorial matutino
PYTHONPATH=. uv run --project studio_worker python -m studio_worker.cli resolve-hypercorrections
PYTHONPATH=. uv run --project studio_worker python -m studio_worker.cli send-digest
PYTHONPATH=. uv run --project studio_worker python -m studio_worker.cli daily-run

# Activar automatización diaria en macOS (launchd a las 06:00)
bash studio_worker/scripts/install_launchd.sh

# Iniciar servidor espejo FastAPI local + app web Kandly (accesible desde Mac y Safari en iPad)
PYTHONPATH=. uv run --project studio_worker python -m studio_worker.cli serve-local --host 0.0.0.0 --port 8765
```

### 4. Backend 24/7 en Supabase (Opcional)
Sigue la guía en [supabase/README_SETUP.md](supabase/README_SETUP.md) para desplegar las migraciones [initial schema](supabase/migrations/20261209000001_initial_kandly_schema.sql) + [hardening](supabase/migrations/20261212000002_harden_rls_indexes_constraints.sql) y las Edge Functions `evaluate-answer` y `pencil-to-latex`.

### 5. Verificación y Pruebas
```bash
# Python: lint, tipado estricto y pruebas con cobertura
uv run --project studio_worker ruff check studio_worker
uv run --project studio_worker mypy --strict --config-file studio_worker/pyproject.toml studio_worker
PYTHONPATH=. uv run --project studio_worker pytest studio_worker/tests --cov=studio_worker

# Supabase Edge Functions + paridad FSRS
deno check supabase/functions/**/*.ts
deno test --allow-read supabase/functions/tests/

# Flutter: análisis, pruebas unitarias/goldens/E2E y compilación Web PWA
(cd study_app && flutter analyze && flutter test && flutter build web --release)
```

---

## Estado del Roadmap

- [x] **M1:** Lector vectorial `.cnote`/`.cpage` de CollaNote + `core_styles/` + compilador TikZ (`dvisvgm`) y Matplotlib.
- [x] **M2:** Pipeline pedagógico reanudable (`ModelRouter`), `LocalVault` con búsqueda vectorial, FSRS, evaluador socrático bilingüe y exportador `.apkg`.
- [x] **M3:** Migración Supabase (`pgvector` + RLS optimizado), Edge Functions en TypeScript con validación Zod, FastAPI + OpenAPI y servidor espejo local.
- [x] **M4:** App Flutter `Kandly` (`study_app`) *feature-first* con `drift` offline-first, `GraphicCacheStore`, voz *Push-to-Talk*, zoom gráfico, pizarrón `MathScratchpad` y sistema de diseño editorial (`Papel Claro` y `Tinta Oscura`).
- [x] **M5:** Automatización nocturna `launchd`, boletín matutino editorial tipo portada de revista con Resend, encolado automático de contraejemplos y pipeline CI en GitHub Actions.
