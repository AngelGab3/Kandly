# Kandly — Especificación de Arquitectura y Diseño (Sistema de Consolidación Neurocognitiva)

**Versión:** 1.0 (Arquitectura Híbrida Cerrada)  
**Ámbito disciplinar:** Física, Matemáticas y Computación  
**Workspace raíz:** `/Users/vero/Documents/My_notes`

---

## 1. Resumen Ejecutivo y Principios de Diseño

### 1.1 Propósito del Sistema
Construir una plataforma personal de estudio activo y consolidación a largo plazo diseñada específicamente para **Física, Matemáticas y Computación**. A diferencia de un gestor genérico de tarjetas de memoria, el sistema:
1. Lee directamente los apuntes manuscritos generados en el iPad con Apple Pencil (CollaNote vía iCloud Drive y PDFs complementarios).
2. Destila únicamente los conceptos de alto valor estructural (invariantes, definiciones rigurosas, condiciones de frontera, teoremas y algoritmos nucleares).
3. Genera **gráficos vectoriales editoriales** en LaTeX/TikZ y Matplotlib con auditoría visual automática antes de publicarlos.
4. Evalúa la comprensión conceptual del estudiante mediante **voz, texto y un pizarrón matemático para Apple Pencil**, aplicando recuperación activa, calibración metacognitiva e *interleaving* translingüe.

### 1.2 Principios Arquitectónicos (Anticaduciad y Costo Cero)
- **Arquitectura Híbrida (*Local-First Heavy Compute + Cloud 24/7 State*):**
  - El cómputo pesado (parseo de cuadernos `.cnote`, compilación `MacTeX` con `pdflatex`/`dvisvgm`, simulaciones científicas en Python y auditoría visual) se ejecuta localmente en Mac sin límites de RAM ni cuotas de contenedores en la nube.
  - La sincronización diaria, la búsqueda vectorial (`pgvector`), la programación FSRS v5 y la evaluación socrática en vivo residen en **Supabase Free Tier** para que el iPad y el teléfono funcionen **24/7 incluso con la Mac apagada**.
- **Costo operativo de infraestructura de \$0/mes:** Sin VPS dedicados ni cuenta Apple Developer de pago (\$99/año) requerida en el MVP para notificaciones.
- **Cero *Vendor Lock-in* de Modelos de IA:** Todas las llamadas a LLMs, VLMs, STT y embeddings pasan por un enrutador declarativo por roles (`models.yaml`). Si un proveedor depreca un modelo o aparece otro superior, se reemplaza una línea de configuración sin tocar el código de negocio.
- **Propiedad Total y Formatos Inmortales:** Cada nota transcrita, definición, rúbrica atómica y gráfico se respalda localmente en `/Users/vero/Documents/My_notes/vault/` en formatos abiertos (`.md`, `.tex`, `.py`, `.svg`) más un exportador estándar `.apkg` compatible con Anki.

### 1.3 Identidad Visual y Editorial (Heredada de `Geometry_and_Physics`)
La estética gráfica de las tarjetas, diagramas TikZ, gráficas numéricas e interfaz Flutter adopta exactamente la paleta y disciplina visual de `AngelGab3/Geometry_and_Physics`:

| Token | Hex | Uso Editorial |
| :--- | :--- | :--- |
| `creambg` | `#FBF8F1` | Fondo principal de lectura, lienzos SVG y tarjetas |
| `blackmain` | `#1A1A1A` | Tipografía principal (`Latin Modern` en LaTeX/SVG) y trazos geométricos primarios |
| `orangeacc` | `#E65C00` | Acentos focales, vectores destacados, divisores y estados activos |
| `orangebg` | `#FFF4EB` | Fondos suaves de cajas de ejemplos o leyendas |
| `navyaccent` | `#1B365D` | Ejes secundarios, líneas de simetría, intuición geométrica y contrastes |
| `graymuted` | `#7A746E` | Cuadrículas tenues, anotaciones auxiliares y metadatos |
| `pureblack` | `#0D0D0D` | Marcos de teoremas formales y alto contraste |

Reglas editoriales aplicadas a todo material generado:
- **Títulos 100% disciplinares:** Prohibidas las meta-etiquetas escolares (ej. *"Repaso del día"*, *"Pregunta de consolidación"*). Cada tarjeta lleva un título conceptual preciso (ej. *Invariancia de la Métrica bajo Transformaciones Ortogonales*).
- **Puntas y trazos consistentes:** Flechas `Stealth` (`arrows.meta`) en TikZ y paneles comparativos lado a lado *(caso válido vs. contraejemplo o estado inicial vs. transformado)*.

---

## 2. Diagrama General de Arquitectura Híbrida

```mermaid
flowchart LR
    subgraph IPAD_IN["1. Captura en iPad (CollaNote)"]
        CN["CollaNote (.cnote en iPad)"]
    end

    subgraph MAC_WORKER["2. Obrador Local en Mac (studio_worker + MacTeX)"]
        ICLOUD["iCloud Drive Local (All Notes/*.cnote)"]
        PDF_IN["inbox_pdfs/*.pdf"]
        INGEST["Parser Incremental (.cpage / hash) + Rasterizador"]
        ROUTER["ModelRouter (models.yaml via LiteLLM)"]
        TEX_PY["Motor Grafico (pdflatex + dvisvgm / Matplotlib)"]
        VLM_CRITIC["Auditor Visual VLM (Cero solapamientos)"]
        VAULT["Respaldo Local (My_notes/vault/ .md .tex .py .svg)"]
        RESEND["Correo Matutino (Resend API)"]
    end

    subgraph SUPA_CLOUD["3. Supabase Free Tier (Estado y Tutor 24/7)"]
        PG["PostgreSQL + pgvector (HNSW 768d) + FSRS v5"]
        STORAGE["Supabase Storage (Bucket card-graphics SVG)"]
        EDGE_EVAL["Edge Function (evaluate-answer)"]
        EDGE_PENCIL["Edge Function (pencil-to-latex)"]
    end

    subgraph FLUTTER_APP["4. Cliente Estudio (study_app Flutter)"]
        DRIFT["Cache Offline SQLite (drift)"]
        UI["Render LaTeX + Zoom SVG + Confianza 1-2-3"]
        VOICE["Audio Push-to-Talk + Teclado"]
        PAD["Pizarron Apple Pencil (MathScratchpad)"]
        NOTIF["Recordatorios Locales (flutter_local_notifications)"]
    end

    CN -->|Sincronizacion iCloud| ICLOUD
    ICLOUD --> INGEST
    PDF_IN --> INGEST
    INGEST --> ROUTER
    ROUTER --> TEX_PY
    TEX_PY --> VLM_CRITIC
    VLM_CRITIC -->|Reintento si solapa| TEX_PY
    VLM_CRITIC -->|SVG validado| VAULT
    VAULT -->|Sync diario| PG
    VAULT -->|Subida SVG| STORAGE
    VAULT -->|Resumen listo| RESEND

    PG <-->|Sync bidireccional| DRIFT
    STORAGE -->|Descarga SVG| DRIFT
    DRIFT --> UI
    VOICE -->|Audio / Texto| EDGE_EVAL
    PAD -->|Trazo PNG| EDGE_PENCIL
    EDGE_PENCIL -->|LaTeX limpio| UI
    UI -->|Respuesta unificada| EDGE_EVAL
    EDGE_EVAL -->|Rubrica + Pregunta Socratica| UI
    EDGE_EVAL -->|Actualiza FSRS| PG
    NOTIF --> UI
```

---

## 3. Subsistema de Ingesta Directa desde CollaNote (`.cnote`) y PDFs

### 3.1 Hallazgos Reales en el Entorno Mac del Usuario
La inspección del sistema local confirmó la presencia de:
- **CollaNote vía iCloud Drive:** `~/Library/Mobile Documents/iCloud~CollaNote/Documents/All Notes/` (con cuadernos activos como *Quantum Computing.cnote*, *Análisis Matemático II/Examen Final.cnote*, *Métodos Matemáticos I/Examen Final (Complejos).cnote*, *Partial Differential Equations/2nd Exam.cnote*, *Geometry & Physics/*, entre otros).
- **Herramientas locales ya disponibles:** `/Library/TeX/texbin/pdflatex`, `/Library/TeX/texbin/dvisvgm`, `/opt/miniconda3/bin/python3` y `/opt/homebrew/bin/flutter`.

### 3.2 Anatomía Verificada de un Archivo `.cnote`
Cada archivo `.cnote` es un contenedor **ZIP (`compression=store`)** que expone:
1. **Archivo de metadatos del cuaderno** (`note without pdf.cnote` en formato JSON) con campos clave:
   - `id`, `name`, `dateCreated`, `dateEdited`
   - `size`: dimensiones lógicas del lienzo (típicamente `[1050, 1485]`)
   - `pages` e `importedPdfDatas` (presente cuando el cuaderno anota encima de un PDF importado)
2. **Archivos por página** (`0.cpage`, `1.cpage`, `2.cpage`, ...), cada uno un JSON con:
   - `id`: identificador estable de la página
   - `strokeCountBeforeSaving`: contador entero rápido para detectar cambios sin decodificar trazos
   - `attachments`: imágenes o recortes incrustados en la página
   - `drawing`: cabecera binaria Base64 (`wrd...`)
   - `_dkDrawing`: arreglo de trazos codificados en **Base64 Protobuf**, donde cada trazo inicia con un UUID ASCII y contiene tuplas secuenciales de puntos `(x: float32, y: float32, width: float32, timestamp: float64)` más atributos de herramienta/color.

### 3.3 Política de Sincronización y Exclusiones
- **Vigilancia automática con lista de exclusión (`config.yaml`):**
  - Se escanea recursivamente `~/Library/Mobile Documents/iCloud~CollaNote/Documents/All Notes/**/*.cnote` y la carpeta complementaria `/Users/vero/Documents/My_notes/inbox_pdfs/**/*.pdf`.
  - **Exclusiones por defecto:** `.TrashBin/`, `Flashcards/`, `Planners/`, `Chat Rooms/` y archivos administrativos configurables (por ejemplo, `"plan de Estudios.cnote"`).
- **Detección incremental por página:**
  - El worker mantiene un registro local (`state.sqlite`) con el `sha256` del JSON de cada `.cpage` y su `strokeCountBeforeSaving` (y el `sha256` por página para PDFs de `inbox_pdfs/`).
  - Solo se rasterizan y envían a los modelos de visión las páginas modificadas o nuevas desde la última corrida, evitando reprocesar cuadernos históricos de decenas de páginas.

### 3.4 Rasterizador de Alta Fidelidad (`.cpage` → PNG 300 DPI)
Para asegurar lectura precisa de subíndices, notación tensorial, diagramas de circuitos cuánticos y signos manuscritos:
1. Si la página tiene fondo PDF (`importedPdfDatas`), se renderiza la página base mediante `PyMuPDF` (`fitz`) al tamaño lógico `size` escalado a 300 DPI.
2. Sobre ese lienzo se dibujan las curvas suaves de `_dkDrawing` (decodificadas desde el Protobuf y suavizadas con interpolación de Catmull-Rom / Bézier cuadrática usando el grosor `width` por punto vía `pycairo` o `Pillow`).
3. También se valida compatibilidad con `PencilKit` nativo en macOS (ya verificado disponible vía `swift`) para cuadernos que usen blobs PKDrawing estándar.

---

## 4. `ModelRouter` Anticaduciad y Stack de APIs (`models.yaml`)

### 4.1 Patrón de Desacoplamiento por Roles Cognitivos
El código de `studio_worker` y de las Edge Functions **nunca referencia SDKs ni nombres de modelos fijos**. Toda invocación pasa por una interfaz unificada por **rol cognitivo** definida en `models.yaml` (implementada con `LiteLLM` en Python y un cliente `fetch` compatible con OpenAI/Gemini REST en Deno/TypeScript):

| Rol Cognitivo | Proveedor y Modelo Principal | Ventana / Latencia | Fallback Preconfigurado | Justificación Técnica |
| :--- | :--- | :--- | :--- | :--- |
| `vision_ingestor` (lote nocturno) | **Google Gemini 2.5 Pro** (`gemini-2.5-pro`) | `1M` tokens / lote | Claude Sonnet / Qwen2.5-VL | Visión matemática superior para leer manuscritos densos con contexto del cuaderno entero |
| `vision_realtime` (`pencil-to-latex`) | **Google Gemini 2.5 Flash** (`gemini-2.5-flash`) | `< 1.5 s` | Qwen2.5-VL (NVIDIA NIM) | Transcripción rápida de trazos de ecuaciones desde el pizarrón |
| `pedagogical_architect` (tarjetas + TikZ/Python) | **Google Gemini 2.5 Pro** (`gemini-2.5-pro`) | `1M` tokens / lote | **NVIDIA NIM** (`deepseek-ai/deepseek-r1`, `meta/llama-3.3-70b-instruct`) | Razonamiento profundo para destilar invariantes, rúbricas atómicas y código TikZ/SymPy válido |
| `visual_critic` (auditoría de PNG compilado) | **Google Gemini 2.5 Flash** (`gemini-2.5-flash`) | `~1.5 s` | Gemini 2.5 Pro | Detecta etiquetas encimadas, flechas cortadas o fallos de geometría en imágenes compiladas |
| `speech_to_text` (audio del estudiante) | **Groq Whisper Large v3 Turbo** (`whisper-large-v3-turbo`) | `~300 ms` | `mlx-whisper` (local gratis en Mac) | Acepta `prompt` con `glossary_terms` técnicos y maneja *code-switching* ES/EN sin fijar idioma único |
| `socratic_evaluator` (evaluación en vivo) | **Google Gemini 2.5 Flash** (`gemini-2.5-flash`, JSON estricto) | `< 2 s` | `llama-3.3-70b-instruct` (Groq / NVIDIA NIM) | Evalúa proposición por proposición contra la rúbrica atómica en tiempo real |
| `embeddings` (deduplicación + *interleaving*) | **Google `gemini-embedding-001`** (`768` dims) | Batch | `nvidia/nv-embedqa-e5-v5` | Espacio semántico multilingüe que conecta notas en español con notas en inglés |
| `email_notifier` | **Resend API** (tier gratuito) | Asíncrono | SMTP personal | Envía el resumen editorial matutino con vistas previas de gráficos sin requerir APNs de pago |

### 4.2 Estrategia Específica sobre NVIDIA NIM
NVIDIA NIM (`https://integrate.api.nvidia.com/v1`, compatible con el SDK estándar de OpenAI) queda configurado de serie en `models.yaml` como **proveedor alternativo de primera clase** para `pedagogical_architect` y `socratic_evaluator` (usando modelos abiertos de ventana amplia como `deepseek-ai/deepseek-r1` o `meta/llama-3.3-70b-instruct`). Sin embargo, para **lectura de apuntes manuscritos y auditoría visual de diagramas TikZ**, Gemini 2.5 Pro/Flash se mantiene como motor primario por su ventaja nativa en visión matemática fina y su ventana de `1M` tokens.

---

## 5. Ingeniería Neurocognitiva, Flujo Socrático y Política Bilingüe

### 5.1 Política de Idioma: "Espejo del Cuaderno + Evaluador Bilingüe"
- **Generación (Espejo del Cuaderno):** El analizador detecta el idioma predominante del cuaderno fuente:
  - Cuadernos en inglés (*Quantum Computing*, *Partial Differential Equations*, *Geometry & Physics*) → enunciados, definiciones formales, rúbricas y etiquetas de SVG en **inglés académico**.
  - Cuadernos en español (*Análisis Matemático II*, *Métodos Matemáticos I*) → material generado en **español académico**.
- **Evaluación (Bilingüe Flexible):** Durante el repaso, el estudiante puede responder por voz, teclado o pizarrón en español, inglés o mezclando términos técnicos en inglés dentro de una explicación en español (*code-switching*), sin penalización alguna. En `speech_to_text` se omite forzar un único `language` y se inyecta `glossary_terms` en ambos idiomas si aplica.

### 5.2 Presupuesto Cognitivo Diario y Selección de Alto Valor
Para evitar la fatiga de mazos inflados con cientos de tarjetas triviales:
- **Sesión diaria objetivo:** **15–20 minutos/día**.
- **Límite de tarjetas nuevas:** Máximo **8–12 tarjetas nuevas por día**. Si un día de estudio intenso produce 20 conceptos candidatos, un puntuador pedagógico prioriza los de mayor densidad estructural (invariantes, teoremas centrales, distinciones sutiles) y envía el resto a una cola `backlog` para días más ligeros.
- **Repasos programados:** Gobernados por **FSRS v5** (*Free Spaced Repetition Scheduler*, retención objetivo `0.90`), modelando estabilidad ($S$), dificultad ($D$) y recuperabilidad ($R$).

### 5.3 Cuatro Arquetipos de Tarjetas (Inspirados en `Geometry_and_Physics`)
Cada concepto extraído se materializa en uno o más de estos 4 formatos activos:

1. **`oral_synthesis` (*Efecto Protégé*):** Pide reconstruir en voz alta (y opcionalmente con ecuación en el pizarrón) el significado geométrico/físico y la formulación exacta de un objeto o teorema, sin mostrar fórmulas en el anverso.
2. **`hypothesis_breaker` (*Ruptura de Hipótesis / Contraejemplo*):** Presenta un teorema o algoritmo conocido y pregunta qué falla específicamente al relajar una condición (ej. *"¿Qué deja de cumplirse si eliminamos la compacidad / si el operador no es hermítico?"*).
3. **`visual_prediction` (*Predicción Gráfica*):** Muestra un SVG parcial (sistema inicial, malla o condición de contorno) y pide predecir la evolución, invariante o espectro antes de revelar el SVG completo con la comparación.
4. **`semantic_bridge` (*Interleaving Semántico, ~25% del mazo*):** Mediante búsqueda coseno en `pgvector` (banda `0.72 <= similitud <= 0.88`) cruza un concepto recién aprendido con otro visto semanas atrás —incluso entre materias distintas, p. ej. operadores unitarios en *Quantum Computing* y rotaciones $SO(n)$ en *Geometry & Physics*— formulando un problema puente **sin revelar qué teorema aplicar**.

### 5.4 Máquina de Estados de Evaluación Socrática y Bucle de Hipercorrección

```mermaid
stateDiagram-v2
    [*] --> MostrarAnverso: Cargar tarjeta FSRS + SVG anverso (si aplica)
    MostrarAnverso --> CalibrarConfianza: Estudiante elige Confianza [1 · 2 · 3]
    CalibrarConfianza --> Intento1: Envia Audio + Texto + Pizarron LaTeX
    Intento1 --> EvaluarR1: Edge Function evaluate-answer vs atomic_rubric

    EvaluarR1 --> RevelarSintesis: Todas las proposiciones requeridas cubiertas
    EvaluarR1 --> RepreguntaSocratica: Falta hipotesis clave o imprecision parcial (solo 1 vez)
    EvaluarR1 --> HipercorreccionDetectada: Error conceptual grave con Confianza = 3

    RepreguntaSocratica --> Intento2: Estudiante responde la pista socratica
    Intento2 --> EvaluarR2: Evaluacion final contra atomic_rubric
    EvaluarR2 --> HipercorreccionDetectada: Error persiste con Confianza = 3
    EvaluarR2 --> RevelarSintesis: Muestra desglose + nota FSRS sugerida

    HipercorreccionDetectada --> RevelarSintesis: Marca hypercorrection_triggered = true y encola tarjeta contraejemplo nocturna
    RevelarSintesis --> ActualizarFSRS: Estudiante confirma o ajusta [Again / Hard / Good / Easy]
    ActualizarFSRS --> [*]
```

**Por qué NO se evalúa con similitud vectorial simple:** Dos enunciados matemáticamente opuestos (p. ej. $\det R = \pm 1$ para $O(n)$ vs. $\det R = +1$ para $SO(n)$) comparten una similitud coseno `> 0.96`. Por ello, los embeddings se reservan exclusivamente para **deduplicación** e **interleaving**, mientras que la evaluación usa una **`atomic_rubric` precomputada** (3 a 4 proposiciones verificables con marca `required: true/false`) juzgada por `socratic_evaluator`.

---

## 6. Pipeline Agéntico de Gráficos Editoriales (`TikZ` + `Matplotlib`)

### 6.1 Cuándo usar cada Motor Gráfico
- **Motor TikZ/LaTeX (`study_graphics.sty`):** Diagramas geométricos, variedades y vectores tangentes, circuitos cuánticos (`quantikz`/`circuitikz`), autómatas y árboles de computación, diagramas conmutativos, esquemas de fuerzas y paneles comparativos *(caso vs. contraejemplo)*.
- **Motor Python Científico (`lab_style.py`):** Campos vectoriales, soluciones numéricas de ecuaciones diferenciales parciales, retratos de fase, espectros de Fourier/eigenvalores, distribuciones de probabilidad y curvas de complejidad asintótica.

### 6.2 Cadena de Compilación Local y Auto-Curación Visual

```mermaid
flowchart TB
    SPEC["1. Especificacion visual de la tarjeta (Proposito + Datos)"] --> GEN["2. pedagogical_architect genera .tex o .py usando core_styles/"]
    GEN --> COMP["3. Compilacion aislada: pdflatex --output-format=dvi + dvisvgm --no-fonts (o python3 Matplotlib)"]
    COMP -->|Error de sintaxis / log| FIX_CODE["4a. Retroalimentacion de .log / stderr (max 3 intentos)"]
    FIX_CODE --> GEN
    COMP -->|Exito| RAST["4b. Rasterizacion temporal a PNG (150-200 DPI)"]
    RAST --> CRITIC["5. visual_critic (VLM) audita: 0 etiquetas encimadas, 0 recortes, fidelidad matematica y paleta"]
    CRITIC -->|Rechazado con coordenadas exactas del fallo| GEN
    CRITIC -->|Aprobado| SAVE["6. Guardar .svg final + fuente .tex/.py en vault/graphics/ y subir a Supabase"]
```

**Detalle técnico clave de `dvisvgm`:** Compilar con `/Library/TeX/texbin/pdflatex --output-format=dvi` seguido de `/Library/TeX/texbin/dvisvgm --no-fonts --exact-bbox` convierte todos los glifos de `Latin Modern` y símbolos matemáticos en trazados vectoriales `<path>` dentro del `.svg`. Esto garantiza que los gráficos se vean idénticos en iPadOS, macOS e iOS sin necesidad de instalar fuentes TeX en los dispositivos móviles.

---

## 7. Modelo de Datos Completo (Supabase Postgres + `pgvector` + SQLite `drift`)

> **Nota de despliegue:** Todo el esquema está diseñado en SQL estándar compatible con Supabase CLI (`supabase db push`) o ejecución directa en el SQL Editor del proyecto, sin depender de integraciones de terceros.

### 7.1 Esquema PostgreSQL (`supabase/migrations/20261209000001_initial_kandly_schema.sql` y `20261212000002_harden_rls_indexes_constraints.sql`)

```sql
-- Extensiones requeridas
create extension if not exists vector;
create extension if not exists pgcrypto;

-- 1. Cuadernos sincronizados desde CollaNote o inbox_pdfs
create table public.notebooks (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  source_type text not null check (source_type in ('collanote', 'pdf_inbox')),
  source_path text not null,
  title text not null,
  subject_area text not null check (subject_area in ('physics', 'mathematics', 'computer_science', 'interdisciplinary')),
  language char(2) not null check (language in ('es', 'en')),
  is_excluded boolean not null default false,
  last_synced_at timestamptz,
  created_at timestamptz not null default now(),
  unique (user_id, source_path)
);

-- 2. Paginas individuales (.cpage o pagina PDF) para procesamiento incremental
create table public.note_pages (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  notebook_id uuid not null references public.notebooks(id) on delete cascade,
  page_index int not null,
  external_page_id text not null,
  content_hash text not null,
  stroke_count int not null default 0,
  ocr_markdown text,
  processed_at timestamptz,
  unique (notebook_id, external_page_id)
);

-- 3. Conceptos destilados y su representacion semantica multilingue
create table public.concepts (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  notebook_id uuid not null references public.notebooks(id) on delete cascade,
  page_id uuid references public.note_pages(id) on delete set null,
  title text not null,
  subject_area text not null,
  language char(2) not null check (language in ('es', 'en')),
  summary_latex text not null,
  importance_score real not null default 0.5,
  embedding vector(768),
  created_at timestamptz not null default now()
);

create index concepts_embedding_hnsw_idx
  on public.concepts using hnsw (embedding vector_cosine_ops);

-- 4. Flashcards neurocognitivas y metadatos graficos
create table public.cards (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  concept_id uuid not null references public.concepts(id) on delete cascade,
  bridge_concept_id uuid references public.concepts(id) on delete set null,
  archetype text not null check (archetype in ('oral_synthesis', 'hypothesis_breaker', 'visual_prediction', 'semantic_bridge')),
  language char(2) not null check (language in ('es', 'en')),
  prompt_latex text not null,
  formal_synthesis_latex text not null,
  atomic_rubric jsonb not null,
  glossary_terms text[] not null default '{}',
  front_svg_path text,
  back_svg_path text,
  graphic_engine text check (graphic_engine in ('tikz', 'matplotlib')),
  graphic_source_code text,
  status text not null default 'active' check (status in ('backlog', 'active', 'suspended', 'archived')),
  scheduled_release_date date not null default current_date,
  created_at timestamptz not null default now()
);

-- 5. Estado FSRS v5 por tarjeta
create table public.fsrs_states (
  card_id uuid primary key references public.cards(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  stability real not null default 0,
  difficulty real not null default 0,
  elapsed_days int not null default 0,
  scheduled_days int not null default 0,
  reps int not null default 0,
  lapses int not null default 0,
  state smallint not null default 0, -- 0=New, 1=Learning, 2=Review, 3=Relearning
  due timestamptz not null default now(),
  last_review timestamptz
);

-- 6. Registro de repasos, calibracion de confianza e hipercorreccion
create table public.review_logs (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  card_id uuid not null references public.cards(id) on delete cascade,
  confidence_level smallint not null check (confidence_level between 1 and 3),
  rating smallint not null check (rating between 1 and 4), -- 1=Again, 2=Hard, 3=Good, 4=Easy
  attempt_count smallint not null default 1 check (attempt_count in (1, 2)),
  transcript_text text,
  scratchpad_latex text,
  rubric_evaluation jsonb not null,
  socratic_followup text,
  hypercorrection_triggered boolean not null default false,
  hypercorrection_resolved boolean not null default false,
  reviewed_at timestamptz not null default now()
);

-- 7. Tabla puente para trazos Apple Pencil (MVP: Pizarron de respuesta; Fase 2: Cuadernos propios)
create table public.stroke_documents (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  kind text not null check (kind in ('review_scratchpad', 'live_notebook_page')),
  card_id uuid references public.cards(id) on delete set null,
  notebook_id uuid references public.notebooks(id) on delete set null,
  pk_drawing_b64 text,
  strokes_json jsonb,
  recognized_latex text,
  updated_at timestamptz not null default now()
);

-- Seguridad RLS obligatoria en todas las tablas
alter table public.notebooks enable row level security;
alter table public.note_pages enable row level security;
alter table public.concepts enable row level security;
alter table public.cards enable row level security;
alter table public.fsrs_states enable row level security;
alter table public.review_logs enable row level security;
alter table public.stroke_documents enable row level security;

create policy "owner_all_notebooks" on public.notebooks for all using (auth.uid() = user_id) with check (auth.uid() = user_id);
create policy "owner_all_note_pages" on public.note_pages for all using (auth.uid() = user_id) with check (auth.uid() = user_id);
create policy "owner_all_concepts" on public.concepts for all using (auth.uid() = user_id) with check (auth.uid() = user_id);
create policy "owner_all_cards" on public.cards for all using (auth.uid() = user_id) with check (auth.uid() = user_id);
create policy "owner_all_fsrs_states" on public.fsrs_states for all using (auth.uid() = user_id) with check (auth.uid() = user_id);
create policy "owner_all_review_logs" on public.review_logs for all using (auth.uid() = user_id) with check (auth.uid() = user_id);
create policy "owner_all_stroke_documents" on public.stroke_documents for all using (auth.uid() = user_id) with check (auth.uid() = user_id);
```

### 7.2 Contrato JSON de `atomic_rubric` y Storage
- **Bucket Storage privado `card-graphics`:** Organizado como `{user_id}/{card_id}/front.svg` y `{user_id}/{card_id}/back.svg`.
- **Estructura `atomic_rubric`:**
```json
{
  "propositions": [
    {
      "id": "p1",
      "statement": "Preserva el producto interno euclidiano: <Rx, Ry> = <x, y>",
      "required": true,
      "weight": 0.4
    },
    {
      "id": "p2",
      "statement": "Satisface la condicion matricial R^T R = I (inversa igual a transpuesta)",
      "required": true,
      "weight": 0.35
    },
    {
      "id": "p3",
      "statement": "Incluye tanto rotaciones (det = +1) como reflexiones (det = -1)",
      "required": false,
      "weight": 0.25
    }
  ],
  "common_misconception": "Confundir el grupo ortogonal O(n) con el grupo especial ortogonal SO(n)"
}
```

### 7.3 Caché Offline en Flutter (`drift` SQLite/IndexedDB + `GraphicCacheStore`)
La app mantiene un espejo local en `drift` (`AppDatabase`, respaldado por SQLite en nativo y IndexedDB + `sqlite3.wasm` en Web/PWA) para `cached_cards` y `pending_sync_queue`. Los diagramas `.svg` y `.png` se almacenan por separado en `GraphicCacheStore` (Web Browser Cache Storage API o disco de aplicación en nativo, migrando automáticamente entradas heredadas vía `LegacyCacheMigrator`). Si el usuario repasa sin conexión, los intentos y overrides se encolan en `pending_sync_queue` y se sincronizan con reintentos al recuperar red.

---

## 8. Diseño de la App Flutter (`study_app`) y Puente Evolutivo Apple Pencil

### 8.1 Plataformas, Arquitectura y Librerías Clave
- **Plataformas objetivo MVP:** Web/PWA en Safari iPadOS (principal), macOS (escritorio) e iOS.
- **Arquitectura *feature-first*:** `lib/core/{theme,router,di,errors,platform,storage,utils,widgets}` y `lib/features/{home,session,review,scratchpad,library,settings}/{data,domain,presentation}` bajo una única interfaz `BackendRepository` (`OfflineFirstBackendRepository` componiendo `LocalMirrorClient` y `SupabaseCloudClient`).
- **Paquetes principales:**
  - `flutter_riverpod` + `riverpod_annotation` y `freezed_annotation` + `json_serializable` (gestión de estado reactiva y DTOs inmutables validados contra `studio_worker/openapi.json`)
  - `go_router` (rutas tipadas `/`, `/session`, `/session/summary`, `/library`, `/settings`)
  - `http` + `flutter_secure_storage` (cliente HTTP unificado hacia Supabase REST/Edge Functions y FastAPI local, con sesión en Keychain/Web Crypto)
  - `drift` + `drift_flutter` + `sqlite3_flutter_libs` (caché offline-first real)
  - `flutter_math_fork` (renderizado nativo rápido de ecuaciones LaTeX sin WebView)
  - `flutter_svg` + `InteractiveViewer` (gráficos vectoriales TikZ/Matplotlib con zoom fluido e ilustraciones propias)
  - `record` (grabación de audio para *push-to-talk* multiplataforma)
  - `flutter_local_notifications` (recordatorio diario nativo en macOS/iOS/iPadOS; en Web/PWA el envío matutino se apoya explícitamente en correo Resend + `launchd`)
  - `flutter_animate` (transiciones editoriales `180–320 ms` respetando `disableAnimationsOf`)

### 8.2 Flujo de Pantalla de Estudio y Pizarrón Matemático (`MathScratchpad`)
1. **Portada editorial (`HomeScreen` bento):** Papel Claro (`#FBF8F1`) o Tinta Oscura (`#141210`) con textura sutil de papel, tipografía `Fraunces`/`Inter`/`JetBrains Mono`, tira KPI con filetes de `1 px`, próximo concepto destacado, calibración metacognitiva y mapa de materias.
2. **Anverso disciplinar (`ConceptPromptCard`):** Título disciplinar, píldora de materia y arquetipo legible, enunciado con ecuaciones LaTeX y diagrama interactivo TikZ/Matplotlib.
3. **Barra de calibración metacognitiva (`ConfidenceStampBar`):** Sellos táctiles `Confianza: [ 1 · 2 · 3 ]` (también con atajos `1`/`2`/`3` cuando no hay edición de texto) obligatorios antes de habilitar el envío.
4. **Entrada multimodal unificada:**
   - **Voz (*Push-to-Talk*):** Graba la explicación conceptual por pulsación o toque.
   - **Teclado rápido:** Para anotaciones complementarias (`Cmd/Ctrl+Enter` envía la evaluación).
   - **Pizarrón de Respuesta (`MathScratchpad`):** Captura trazos vectoriales con soporte de presión y filtro "Solo Apple Pencil" (`PointerDeviceKind.stylus`), con paleta alineada al tema (`tinta`, `navy`, `naranja`) y conversión *debounce* (~1.6 s) a PNG → `pencil-to-latex` para previsualizar el LaTeX editable.
5. **Reverso, Hipercorrección y FSRS:** Subrayado naranja animado (`HypercorrectionBanner`) cuando falla con Confianza = 3, desglose proposición por proposición (`RubricBreakdownCard`), Síntesis Formal con transición de página y barra FSRS (`Again / Hard / Good / Easy`).

### 8.3 Ruta hacia Fase 2 (Cuaderno Propio tipo CollaNote)
Gracias al modelo `stroke_documents` y al widget `MathScratchpad`, evolucionar hacia un cuaderno propio multipágina con transcripción en vivo a LaTeX en Fase 2 solo requiere añadir paginación vertical sobre trazos vectoriales y sincronizar cada página como `kind = 'live_notebook_page'`, reutilizando intacto el endpoint `pencil-to-latex` y el pipeline nocturno de `studio_worker`.

---

## 9. Estructura del Monorepo y Roadmap del MVP

### 9.1 Organización de Directorios en `/Users/vero/Documents/My_notes`

```text
My_notes/
├── .github/workflows/ci.yml    # CI GitHub Actions (Python, Deno y Flutter)
├── ARCHITECTURE_SPEC.md
├── DESIGN_SYSTEM.md            # Sistema editorial Papel/Tinta, tipografía OFL y WCAG AA
├── config.yaml                 # Exclusiones CollaNote, hora de correo, presupuesto diario (8-12)
├── models.yaml                 # Enrutamiento de modelos (Gemini, Groq, NVIDIA NIM, fallback local)
├── shared/
│   └── fsrs_parity_vectors.json# Vectores compartidos Python <-> TypeScript FSRS
├── core_styles/
│   ├── study_graphics.sty      # Macros y paleta Paper/Pastel/Ink para TikZ standalone
│   └── lab_style.py            # Estilo Matplotlib editorial (modos paper/ink)
├── inbox_pdfs/                 # PDFs manuales complementarios (ej. articulos o libros)
├── vault/                      # Espejo local inmortal (.md, .tex, .py, .svg, exports .apkg)
├── studio_worker/              # Worker Python en Mac (uv + ruff + mypy --strict + pytest)
│   ├── pyproject.toml
│   ├── openapi.json            # Contrato OpenAPI tipado generado desde FastAPI
│   ├── domain/                 # Entidades puras, FSRS v5 y esquemas Pydantic v2
│   ├── adapters/               # ModelRouter, .cnote/PDF reader, SQLite, Supabase, Resend Digest, VLM/TikZ
│   ├── services/               # Pipeline reanudable, evaluador socrático, pencil e hipercorrección
│   ├── entrypoints/            # FastAPI (api.py), Typer CLI (cli.py) y runner diario (daily_run.py)
│   ├── scripts/                # Plists launchd macOS + migrate_vault.py reversible
│   └── tests/                  # Suite pytest (dominio, contrato API, FSRS paridad, sandbox y pipeline)
├── supabase/
│   ├── migrations/             # 20261209000001_initial_kandly_schema.sql + 20261212000002_harden_rls...
│   └── functions/              # evaluate-answer, pencil-to-latex, _shared/{fsrs,schemas,cors,json_repair}.ts + tests Deno
└── study_app/                  # Aplicacion Flutter feature-first (Web/PWA Safari iPad, macOS, iOS)
```

### 9.2 Hitos Verificables del MVP (M1 – M5)

| Hito | Entregable Principal | Criterio de Verificación |
| :--- | :--- | :--- |
| **M1 — Ingesta `.cnote` y Motor Gráfico Editorial** | `core_styles/` + parser `.cnote`/`.cpage` + compilador/auditor SVG | Leer una página real de tu carpeta de CollaNote, extraer 1 concepto y compilar su SVG TikZ o Matplotlib con 0 errores LaTeX y aprobación del auditor visual |
| **M2 — Pipeline Pedagógico y `ModelRouter`** | `studio_worker` completo en modo local (`vault/`) | Procesar un cuaderno en inglés y otro en español respetando el límite diario (8–12 tarjetas), política espejo, generación de `atomic_rubric` y exportador `.apkg` |
| **M3 — Backend 24/7 en Supabase** | Migraciones SQL + Storage + `evaluate-answer` + `pencil-to-latex` | Subir tarjetas y SVGs desde Mac; invocar `evaluate-answer` con un audio bilingüe y verificar el desglose de rúbrica, repregunta socrática y actualización FSRS |
| **M4 — App Flutter (`study_app`)** | Cliente iPadOS/macOS offline-first con voz y `MathScratchpad` | Completar una sesión real de repaso en iPad/Mac: elegir `Confianza [1·2·3]`, escribir ecuación con Pencil/mouse -> LaTeX limpio, responder por voz y ver SVG con zoom |
| **M5 — Automatización, Correo y Hipercorrección** | `launchd` Mac + Resend + notificaciones locales + bucle contraejemplo | Editar un apunte en CollaNote, esperar disparo automático (o despertar Mac), recibir correo matutino con resumen y comprobar que un fallo con confianza 3 genere tarjeta `hypothesis_breaker` |
