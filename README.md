# Kandly

**Kandly** es un sistema personal de consolidación neurocognitiva para **Física, Matemáticas y Computación** conectado directamente a tus apuntes manuscritos del iPad con Apple Pencil.

En lugar de tarjetas genéricas de memoria literal, Kandly lee tus cuadernos de CollaNote (`.cnote`) y PDFs, destila los conceptos de mayor densidad estructural, genera diagramas editoriales en **LaTeX/TikZ** y **Matplotlib** auditados visualmente por un VLM, y evalúa tu comprensión conceptual por **voz, texto o trazos manuscritos** aplicando ciencia cognitiva moderna.

---

## Calidad Editorial de Gráficos

Inspirado en la paleta (`#FBF8F1` crema, `#1A1A1A` carbón, `#E65C00` naranja, `#1B365D` azul marino) y filosofía pedagógica (*Concrete → Abstract Fading*, paneles comparativos caso vs. contraejemplo) de [`AngelGab3/Geometry_and_Physics`](https://github.com/AngelGab3/Geometry_and_Physics):

| Diagrama TikZ (`pdflatex` → `dvisvgm`) | Retrato de Fase Matplotlib (`lab_style.py`) |
| :---: | :---: |
| ![TikZ Quantum Isometry](vault/graphics/showcase/tikz_quantum_isometry.png) | ![Matplotlib Hamiltonian Flow](vault/graphics/showcase/mpl_hamiltonian_flow.png) |

---

## Principios Pedagógicos y Neurocognitivos

- **Calibración Metacognitiva (`Confianza: [ 1 · 2 · 3 ]`) + *Hypercorrection Effect*:** Obliga a registrar tu certeza antes de evaluar. Un fallo conceptual con confianza máxima (`3`) marca automáticamente el concepto para generar un **contraejemplo visual** en el siguiente ciclo.
- **Evaluador Socrático Bilingüe (máximo 1 repregunta):** Evalúa proposición por proposición contra una `atomic_rubric` precomputada, aceptando español, inglés o mezcla (*code-switching*) sin penalización. Si omites una hipótesis clave, formula una sola pregunta guía de frontera antes de revelar la síntesis formal.
- **Cuatro Arquetipos Activos:** *Efecto Protégé* (`oral_synthesis`), *Ruptura de Hipótesis* (`hypothesis_breaker`), *Predicción Gráfica* (`visual_prediction`) y *Puentes Semánticos* (`semantic_bridge`, ~25% *interleaving* translingüe mediante embeddings `768d`).
- **Espejo del Cuaderno:** Cuadernos en inglés generan tarjetas en inglés; cuadernos en español generan tarjetas en español.
- **Motor FSRS (`desired_retention = 0.90`):** Planificación paritaria en Python (`py-fsrs`) y TypeScript (Supabase Edge Functions).

---

## Arquitectura Híbrida ($0/mes en servidores)

```text
Kandly/
├── ARCHITECTURE_SPEC.md    # Especificación completa de arquitectura y datos
├── config.yaml             # Exclusiones CollaNote y presupuesto cognitivo diario
├── models.yaml             # ModelRouter desacoplado (Gemini, Groq, NVIDIA NIM)
├── core_styles/            # study_graphics.sty (TikZ) + lab_style.py (Matplotlib)
├── studio_worker/          # Obrador local en Mac: ingesta .cnote/.cpage, gráficos SVG, sync y API espejo
├── supabase/               # Esquema PostgreSQL + pgvector (HNSW), Storage RLS y Edge Functions (TS)
├── study_app/              # App Flutter multiplataforma (Web/PWA Safari iPad, macOS, iOS) + MathScratchpad
└── vault/graphics/showcase/# Muestras editoriales verificadas
```

---

## Inicio Rápido

### 1. Configurar credenciales locales
```bash
cp .env.example .env
# Agrega tu GEMINI_API_KEY (y opcionalmente GROQ_API_KEY / NVIDIA_API_KEY / SUPABASE_*)
```

### 2. Instalar entorno Python de `studio_worker`
```bash
python3 -m venv studio_worker/.venv
studio_worker/.venv/bin/pip install -r studio_worker/requirements.txt
```

### 3. Comandos principales
```bash
# Verificar herramientas (MacTeX, Ghostscript, Flutter) y llaves del ModelRouter
PYTHONPATH=. studio_worker/.venv/bin/python -m studio_worker.cli status

# Escanear cuadernos de CollaNote (.cnote en iCloud) y PDFs en inbox_pdfs/
PYTHONPATH=. studio_worker/.venv/bin/python -m studio_worker.cli scan

# Procesar páginas nuevas, extraer conceptos, generar tarjetas y compilar SVGs auditados
PYTHONPATH=. studio_worker/.venv/bin/python -m studio_worker.cli process-note "Quantum Computing" --pages 0 --max-cards 2

# Exportar mazo abierto compatible con Anki (.apkg con SVGs adjuntos)
PYTHONPATH=. studio_worker/.venv/bin/python -m studio_worker.cli export-anki

# Resolver hipercorrecciones pendientes (contraejemplos visuales) y enviar boletín matutino
PYTHONPATH=. studio_worker/.venv/bin/python -m studio_worker.cli resolve-hypercorrections
PYTHONPATH=. studio_worker/.venv/bin/python -m studio_worker.cli send-digest
PYTHONPATH=. studio_worker/.venv/bin/python -m studio_worker.cli daily-run

# Activar automatización diaria en macOS (launchd a las 06:00)
bash studio_worker/scripts/install_launchd.sh

# Iniciar servidor espejo local + app web Kandly (accesible desde Mac y Safari en iPad)
PYTHONPATH=. studio_worker/.venv/bin/python -m studio_worker.cli serve-local --host 0.0.0.0 --port 8765
```

### 4. Backend 24/7 en Supabase (Opcional)
Sigue la guía en [supabase/README_SETUP.md](supabase/README_SETUP.md) para desplegar [0001_initial_schema.sql](supabase/migrations/0001_initial_schema.sql) y las Edge Functions `evaluate-answer` y `pencil-to-latex`.

---

## Estado del Roadmap

- [x] **M1:** Lector vectorial `.cnote`/`.cpage` de CollaNote + `core_styles/` + compilador TikZ (`dvisvgm`) y Matplotlib.
- [x] **M2:** Pipeline pedagógico (`ModelRouter`), `LocalVault` con búsqueda vectorial, FSRS, evaluador socrático bilingüe y exportador `.apkg`.
- [x] **M3:** Migración Supabase (`pgvector` + RLS + Storage), Edge Functions en TypeScript, `pencil-to-latex`, sincronización bidireccional y servidor espejo local.
- [x] **M4:** App Flutter `Kandly` (`study_app`) con renderizador matemático offline, voz *Push-to-Talk*, zoom gráfico y pizarrón `MathScratchpad` para Apple Pencil.
- [x] **M5:** Automatización nocturna `launchd` en macOS, correo matutino editorial con Resend y encolado automático de contraejemplos por hipercorrección.
