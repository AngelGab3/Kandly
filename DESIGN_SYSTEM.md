# Kandly — Sistema de Diseño Editorial ("Aesthetic Editorial Cálido")

**Versión:** 2.0 (Propuesta para aprobación)  
**Dirección de arte:** Stripe Press × Are.na × Readwise Reader, anclado en la paleta editorial `Geometry_and_Physics` y la lámina de inspiración adjunta.

---

## 1. Moodboard Descrito y Principios Editoriales

### 1.1 Síntesis Visual (inspiración adjunta + identidad Kandly)
La referencia visual aportada combina **calidez de papel artesanal**, **tipografía serif de alto contraste**, **pasteles empolvados** (melocotón suave y salvia mineral) y **ornamento geométrico-botánico de línea fina** (estrellas de 4 puntas, matrices de puntos `4×4`, anillos concéntricos, reglas de marcas verticales y divisores de `1 px`). Traducimos esa gramática al rigor científico de Física, Matemáticas y Computación:

- **Papel vivo, nunca blanco clínico:** La superficie principal conserva `#FBF8F1` con un granulado de papel imperceptible (`3.5 %` de opacidad) que reduce la fatiga visual en iPad durante sesiones de 20 minutos.
- **Titulares bicolores de revista científica:** En portadas (Home/Hoy y Morning Digest), el display serif alterna tinta profunda (`#1A1A1A`) con acento editorial (naranja `#E65C00` o salvia mineral `#4B7672`) para jerarquizar sin ruido.
- **Tiras KPI con filetes verticales (`1 px`):** Inspiradas directamente en el bloque numérico de la lámina (`2k+ | 10+ | 8`), las métricas de estudio (racha, tarjetas pendientes FSRS, calibración metacognitiva) viven sobre una superficie cálida pastel separadas por filetes verticales tenues, nunca en tarjetas pesadas con sombras grises.
- **Trazos coherentes con el Apple Pencil:** Todos los acentos decorativos (flechas curvas, subrayado animado de hipercorrección, estrellas de 4 puntas, círculos de énfasis) son SVGs propios en `assets/illustrations/` con grosor uniforme `1.4 px` y puntas redondeadas, sintiéndose dibujados por la misma pluma que anota en `MathScratchpad`.
- **Copy 100 % disciplinar (regla innegociable):** Prohibidas las etiquetas escolares (*"Repaso del día"*, *"Pregunta de práctica"*, *"¡Buen trabajo!"*). Cada tarjeta y titular nombra el objeto matemático, físico o algorítmico real (*"Invariancia de la Métrica bajo Transformaciones Ortogonales"*, *"Operadores Unitarios vs. Proyecciones Ortogonales"*).

---

## 2. Sistema de Color y Tokens Semánticos (`KandlyTheme`)

**Regla de arquitectura:** Ningún widget referencia colores hexadecimales, `Colors.*` ni `EditorialColors.*`. Todos los colores se consumen desde `ThemeExtension<KandlyTheme>` mediante `context.kandly`.

### 2.1 Paleta Base de Identidad (preservada intacta) + Pasteles Cálidos de Apoyo

| Familia | Token base | Claro ("Papel") | Oscuro ("Tinta") | Rol editorial |
| :--- | :--- | :--- | :--- | :--- |
| **Papel** | `creambg` | `#FBF8F1` | `#141210` | Lienzo principal de lectura y diagramas |
| **Tinta** | `blackmain` | `#1A1A1A` | `#F3EDE2` | Tipografía principal y trazos primarios |
| **Naranja editorial** | `orangeacc` | `#E65C00` | `#FF7A26` | Acento focal, vector principal, acción primaria, subrayado hipercorrección |
| **Naranja suave** | `orangebg` | `#FFF4EB` | `#2B1D14` | Caja de Síntesis Formal, bloques de ecuaciones display |
| **Navy académico** | `navyaccent` | `#1B365D` | `#8FB4E8` | Intuición geométrica, ejes secundarios, repregunta socrática |
| **Gris cálido** | `graymuted` | `#7A746E` | `#A69E95` | Metadatos, cuadrículas tenues, leyendas auxiliares |
| **Negro puro** | `pureblack` | `#0D0D0D` | `#FAF6EE` | Marcos de teoremas formales y máximo contraste |
| **Melocotón** *(nuevo)* | `peachSurface` / `peachInk` | `#F7E3D4` / `#9E3C00` | `#2F1F16` / `#FFB082` | Superficie KPI editorial, Física |
| **Salvia** *(nuevo)* | `sageSurface` / `sageAccent` | `#DCE8E3` / `#3E6E6A` | `#1A2826` / `#85B8B2` | Superficie calma, Matemáticas, estados cubiertos/éxito suave |
| **Lavanda polvo** *(nuevo)* | `lavenderSurface` / `lavenderAccent` | `#E9E3F2` / `#5A4A78` | `#231E2D` / `#B6A6D6` | Computación, puentes semánticos (`semantic_bridge`) |
| **Mantequilla** *(nuevo)* | `butterSurface` / `butterAccent` | `#F7ECC4` / `#8C660D` | `#2B2516` / `#E5C56B` | Interdisciplinario, pistas socráticas suaves, racha |

### 2.2 Contrato `KandlyTheme` (`ThemeExtension`) y Verificación WCAG AA (cálculo exacto WCAG 2.1)

| Token semántico (`context.kandly.*`) | Light (`Papel`) | Dark (`Tinta`) | Contraste AA verificado | Uso |
| :--- | :--- | :--- | :--- | :--- |
| `surface` | `#FBF8F1` | `#141210` | — | Fondo de `Scaffold` |
| `surfaceRaised` | `#FFFDF9` | `#1D1A17` | — | Tarjetas principales y paneles |
| `surfaceSunken` | `#F3EDE1` | `#0E0C0B` | — | Campos de texto, canvas del pizarrón, áreas hundidas |
| `surfaceTinted` | `#F7E3D4` | `#281D16` | — | Tira KPI editorial (bento superior) |
| `inkPrimary` | `#1A1A1A` | `#F3EDE2` | `16.41:1` (L) / `16.04:1` (D) sobre `surface`; `14.00:1` (L) sobre `surfaceTinted` | Titulares, cuerpo, ecuaciones principales |
| `inkSecondary` | `#4A443E` | `#C7BEB4` | `9.05:1` (L) / `10.19:1` (D) sobre `surface` | Subtítulos, descripciones de rúbrica |
| `inkMuted` | `#6B655F` | `#9E968D` | `5.42:1` (L) / `6.41:1` (D) sobre `surface`; `4.63:1` (L) / `5.64:1` (D) sobre `surfaceTinted` | Metadatos (`>= 4.5:1`; ajustado desde `#7A746E` [`4.35:1`] para cumplir AA estricto en texto pequeño, reservando `#7A746E` para líneas/cuadrículas) |
| `accent` | `#E65C00` | `#FF7A26` | `3.36:1` (L) / `7.18:1` (D) sobre `surface` | Identidad editorial: divisores, iconos, trazos de gráficos, subrayado hipercorrección y display grande (`>= 3.0:1`); **nunca** texto pequeño sobre claro ni relleno con texto blanco (`3.56:1`) |
| `accentCta` | `#BD4B00` | `#FF7A26` | `5.04:1` (L con `onAccent`) / `7.18:1` (D con `onAccent`) | Relleno de botones primarios pill y sellos activos (`>= 4.5:1` en todos los tamaños de texto) |
| `onAccent` | `#FFFFFF` | `#141210` | `5.04:1` (L sobre `accentCta`) / `7.18:1` (D sobre `accentCta`) | Texto e iconos sobre botones primarios (en Oscuro **siempre** tinta `#141210`, jamás `#FFFFFF` [`2.60:1`]) |
| `accentInk` | `#BD4B00` | `#FF9652` | `4.75:1` (L sobre `surface`, `4.65:1` sobre `accentSoft`) / `8.66:1` (D sobre `surface`) | Texto pequeño, enlaces y etiquetas en acento naranja |
| `accentSoft` | `#FFF4EB` | `#2B1D14` | — | Fondo de Síntesis Formal y display math |
| `secondary` | `#1B365D` | `#8FB4E8` | `11.43:1` (L) / `8.78:1` (D) sobre `surface` | Encabezados socráticos, botones secundarios |
| `onSecondary` | `#FFFFFF` | `#141210` | `12.12:1` (L sobre `secondary`) / `8.78:1` (D sobre `secondary`) | Texto sobre relleno `secondary` |
| `borderSubtle` | `#1A1A1A` @ `10%` | `#F3EDE2` @ `12%` | — | Bordes `1 px` de tarjetas y hairlines |
| `borderStrong` | `#1A1A1A` @ `22%` | `#F3EDE2` @ `24%` | — | Contornos de sellos e inputs enfocados |
| `shadowTint` | `#3A2818` @ `8%` | `#000000` @ `35%` | — | Sombras difusas cálidas (jamás gris neutro) |
| `success` / `successSoft` | `#276348` / `#DCE8E3` | `#74C69D` / `#182921` | `6.68:1` (L) / `9.17:1` (D) sobre `surface`; `5.63:1` (L) / `7.48:1` (D) sobre `Soft` | Proposición cubierta en rúbrica |
| `warning` / `warningSoft` | `#8C6208` / `#F7ECC4` | `#E5C56B` / `#2B2516` | `5.12:1` (L) / `11.15:1` (D) sobre `surface`; `4.59:1` (L) / `9.09:1` (D) sobre `Soft` | Proposición parcial / calibración pendiente |
| `danger` / `dangerSoft` | `#A6241C` / `#FCE6E3` | `#F28B82` / `#331917` | `6.85:1` (L) / `7.82:1` (D) sobre `surface`; `6.08:1` (L) / `6.80:1` (D) sobre `Soft` | Proposición omitida / alerta de hipercorrección |

### 2.3 Tokens por Materia (`context.kandly.subject`)

| Materia | `bg` (Claro / Oscuro) | `fg` (Claro / Oscuro) | Contraste `fg/bg` (L / D) | `dot` / `border` | Motivo editorial |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `subject.physics` | `#F7E3D4` / `#2F1F16` | `#9E3C00` / `#FFB082` | `5.45:1` / `8.87:1` | `#E65C00` | Melocotón / Naranja cálido |
| `subject.mathematics` | `#DCE8E3` / `#1A2826` | `#1B365D` / `#85B8B2` | `9.64:1` / `6.90:1` | `#3E6E6A` | Salvia / Azul marino |
| `subject.computerScience` | `#E9E3F2` / `#231E2D` | `#4E3E6B` / `#C4B5E3` | `7.52:1` / `8.54:1` | `#6B5B8A` | Lavanda polvo |
| `subject.interdisciplinary` | `#F7ECC4` / `#2B2516` | `#735208` / `#E5C56B` | `6.04:1` / `9.09:1` | `#B08418` | Mantequilla editorial |

---

## 3. Tipografía Empaquetada (`assets/fonts/`)

Todas las fuentes son **SIL Open Font License (OFL)** y se empaquetan localmente en `study_app/assets/fonts/` para garantizar renderizado idéntico en Web CanvasKit, Safari iPad, macOS e iOS incluso **100 % offline**.

| Rol | Familia | Pesos empaquetados | Uso |
| :--- | :--- | :--- | :--- |
| **Display Editorial** | **Fraunces** (Optical Size Soft) | Regular `400`, Medium `500`, SemiBold `600`, Bold `700`, Italic `400i` | Titulares de conceptos, nombre de app, encabezados de Home/Digest, cifras KPI |
| **UI & Lectura** | **Inter** | Regular `400`, Medium `500`, SemiBold `600`, Bold `700` | Prosa de enunciados, rúbricas, botones, navegación, formularios |
| **Metadatos & Código** | **JetBrains Mono** | Regular `400`, Medium `500`, SemiBold `600` | Fechas/intervalos FSRS, porcentajes tabulares, editor LaTeX, etiquetas de arquetipo |

*¿Por qué Fraunces frente a Instrument Serif?* Instrument Serif solo distribuye peso `400`, lo que limita la jerarquía entre titular hero, título de tarjeta y subtítulo de rúbrica. Fraunces aporta carácter editorial Stripe Press, óptica expresiva en tamaños grandes, pesos `400–700` e itálica verdadera.

### Escala Modular (`1.25` — Major Third, base `16 px`)

| Token `TextStyle` | Familia | Tamaño | Peso | Line Height | Tracking (`letterSpacing`) | Uso |
| :--- | :--- | ---: | ---: | ---: | ---: | :--- |
| `displayHero` | Fraunces | `49 px` | `600` | `1.08` | `-1.5 px` (`-0.03em`) | Portada Home (iPad/Desktop) |
| `displayLarge` | Fraunces | `39 px` | `600` | `1.12` | `-1.0 px` (`-0.025em`) | Título principal móvil / Resumen de sesión |
| `headlineLarge` | Fraunces | `31 px` | `600` | `1.18` | `-0.6 px` (`-0.02em`) | Título disciplinar de la tarjeta activa |
| `headlineMedium` | Fraunces | `25 px` | `600` | `1.22` | `-0.3 px` (`-0.012em`) | Encabezados de sección (Síntesis Formal, Biblioteca) |
| `titleLarge` | Fraunces | `20 px` | `600` | `1.28` | `-0.1 px` | Títulos de tarjetas bento y diálogos |
| `bodyLarge` | Inter | `16 px` | `400` | `1.60` | `0.0 px` | Enunciado de tarjeta, explicación, síntesis formal |
| `bodyMedium` | Inter | `14 px` | `400` | `1.52` | `0.0 px` | Proposiciones de rúbrica, texto secundario |
| `labelMeta` | JetBrains Mono | `12 px` | `500` | `1.35` | `+0.6 px` (`+0.05em`) | Materia, arquetipo, idioma, intervalos FSRS (`tabularFigures`) |
| `microMeta` | JetBrains Mono | `11 px` | `600` | `1.30` | `+0.9 px` (`+0.08em`) | Badges de motor gráfico (`TIKZ` / `MPL`), códigos |

---

## 4. Textura, Forma, Elevación e Ilustraciones Propias

### 4.1 Textura de Papel Sutil
- Asset `assets/textures/paper_grain_128.png`: ruido monocromático tileable `128×128 px` sin costuras.
- Aplicado como capa `IgnorePointer` sobre el fondo del `Scaffold` mediante `DecorationImage(repeat: ImageRepeat.repeat, opacity: 0.035)` en modo claro (`0.045` en modo oscuro tinta). Peso `< 6 KB`, rendimiento 60 fps en Safari iPad Web.

### 4.2 Geometría de Superficies y Sombras Cálidas
- **Radios:**
  - Tarjeta estándar: `24 px` (`BorderRadius.circular(24)`).
  - Tarjeta compacta / móvil / cajas internas (display math, síntesis): `20 px`.
  - Tarjeta hero / bento destacado: `28 px`.
  - Botones primarios y secundarios: `999 px` (píldora editorial, como el CTA de la lámina de inspiración).
- **Bordes:** `1 px` sólido en `borderSubtle`, nunca bordes gruesos salvo estados enfocados (`1.5 px` en `accent`).
- **Sombras difusas cálidas (2 niveles):**
  - `elevationCard`: `BoxShadow(color: shadowTint, blurRadius: 24, offset: Offset(0, 8), spreadRadius: -4)`.
  - `elevationFloating`: `BoxShadow(color: shadowTint, blurRadius: 36, offset: Offset(0, 14), spreadRadius: -6)`.

### 4.3 Catálogo de Ilustraciones SVG (`study_app/assets/illustrations/`)
Dibujadas con trazo vectorial limpio (`stroke-width="1.4"`, `stroke-linecap="round"`), teñibles dinámicamente vía `ColorFilter`:

1. `starburst_4pt.svg` — Destello geométrico de 4 puntas (acento de portada y logros).
2. `dot_matrix_4x4.svg` — Retícula punteada decorativa de esquina (heredada de la lámina).
3. `concentric_rings.svg` — Anillos concéntricos finos detrás de tarjetas hero / diagramas.
4. `botanical_twig.svg` — Trazo orgánico vertical sutil para márgenes editoriales.
5. `hand_underline_orange.svg` — Subrayado orgánico a mano alzada (referencia de trayectoria para animación de hipercorrección).
6. `hand_arrow_curve.svg` — Flecha curva dibujada a mano conectando pregunta socrática con entrada.
7. `hand_star_badge.svg` — Estrella manuscrita para tarjetas dominadas / precisión calibrada.
8. `organic_blob_peach.svg` y `organic_blob_sage.svg` — Formas orgánicas suaves de fondo (`opacity 0.25–0.40`) en bento grid.
9. `empty_desk_sketch.svg` — Ilustración de escritorio minimalista para estados vacíos (sin tarjetas pendientes o búsqueda vacía).

---

## 5. Layout, Ritmo Espacial y Pantallas Clave

**Grid base:** Múltiplos estrictos de `8 pt` (`8, 16, 24, 32, 48, 64`).  
**Breakpoints:**
- **Móvil:** `< 680 px` (navegación inferior editorial con 3 destinos + botón Ajustes en cabecera limpia).
- **Tablet retrato:** `680–1023 px` (bento 2 columnas; sesión apilada con margen generoso).
- **iPad horizontal / Desktop:** `>= 1024 px` (rail lateral minimalista de `72 px` con iconos + tooltips; sesión en 2 columnas `52% / 48%`).

### 5.1 Pantalla `Home / Hoy` (`/`) — Bento Grid Editorial
- **Cabecera de revista:** Fecha editorial en `JetBrains Mono` (`SÁBADO · 12 DIC 2026`), titular bicolor en `Fraunces` (`displayHero`) destacando el foco disciplinar activo (ej. *Mecánica Cuántica y Simetría*), con `starburst_4pt.svg` y `dot_matrix_4x4.svg` sutiles.
- **Bento 1 (ancho completo / 2 cols) — Tira KPI Editorial (`surfaceTinted` melocotón):** 4 métricas separadas por filetes verticales `1 px`:
  1. **Pendientes FSRS** (cifra en `Fraunces` + subtítulo)
  2. **Racha activa** (días consecutivos)
  3. **Calibración metacognitiva** (% acierto cuando Confianza = 3, detectando sobreconfianza)
  4. **Contraejemplos pendientes** (hipercorrecciones activas)
- **Bento 2 (Hero principal) — Próximo Concepto:** Etiqueta de materia pastel + arquetipo + título disciplinar en `Fraunces` + extracto de ecuación + botón pill `"Iniciar sesión"` (`>= 48 px` altura).
- **Bento 3 — Mapa de Materias:** 3–4 fichas compactas (*Física*, *Matemáticas*, *Computación*, *Interdisciplinario*) con su color pastel semántico, conteo de conceptos y barra fina de estabilidad promedio FSRS.
- **Bento 4 — Calibración Metacognitiva:** Mini-matriz visual `Confianza [1·2·3] × Resultado` que muestra de un vistazo dónde ocurren las hipercorrecciones.

### 5.2 Pantalla `Sesión de Estudio` (`/session`)
- **iPad horizontal (`>= 1024 px`), 2 columnas independientes:**
  - **Columna izquierda (`52%`):** Tarjeta editorial del concepto (`surfaceRaised`, radio `28 px`) con metadatos en `JetBrains Mono`, título disciplinar en `Fraunces`, filete naranja, enunciado renderizado con `flutter_math_fork` + `expandStudyMacros`, y visor SVG vectorial (`flutter_svg` + `InteractiveViewer` + fullscreen). Al revelar respuesta, se despliega suavemente la **Síntesis Formal** (`accentSoft`), el **Desglose de Rúbrica Atómica** y el **Diagrama de Síntesis**.
  - **Columna derecha (`48%`):**
    1. **Sellos de Confianza 1–2–3** (`ConfidenceStampBar`).
    2. **Tarjeta de Repregunta Socrática** (cuando `attempt == 2`, con flecha curva SVG `hand_arrow_curve.svg` y borde `secondary`).
    3. **Panel de Entrada Multimodal:** Campo de explicación + control de voz (Push-to-Talk al mantener o toque para grabar) + `MathScratchpad` integrado con selectores de tinta `>= 44×44 px` y toggle "Solo Apple Pencil".
    4. **Barra FSRS (`Again / Hard / Good / Easy`)** tras revelar, con sugerencia destacada y fecha/intervalo real en `JetBrains Mono`.
- **Móvil (`< 680 px`):** AppBar ultra-limpio (flecha atrás + barra de progreso fina `3 px` + contador compacto `1/5` + indicador de estado de punto), tarjeta del concepto arriba, sellos de confianza, y selector segmentado rápido `[Texto / Voz | Pizarrón]` para evitar scroll interminable.

### 5.3 Pantalla `Resultado de Sesión` (`/session/summary`)
Portada editorial de cierre: total de conceptos consolidados, precisión de calibración de la sesión, lista de conceptos que dispararon hipercorrección (con aviso de contraejemplo programado) y CTA pill para volver a Home o revisar Biblioteca.

### 5.4 Pantalla `Biblioteca de Conceptos` (`/library`)
Buscador instantáneo (offline en `drift`), filtros por materia (píldoras pastel), filtro por arquetipo/estado (`active`, `backlog`, `hypercorrection`), vista de lista/grilla con mini-insignia de diagrama SVG y hoja de detalle del concepto (enunciado, síntesis, historial FSRS, gráfico ampliable).

### 5.5 Pantalla `Ajustes` (`/settings`)
Página completa dedicada (reemplazando el `AlertDialog` apretado):
- Selector de tema: **Papel Claro / Tinta Oscura / Sistema**.
- Conexión de backend: **Mac Local (FastAPI)** vs **Supabase 24/7**, con prueba de salud (`/health`) en vivo y estado de cola de sincronización offline (`N` pendientes + botón "Sincronizar ahora").
- Recordatorio diario: hora de notificación local (activo en macOS/iOS/iPadOS; nota honesta en Web/PWA indicando correo matutino Resend).
- Preferencias de estudio y accesibilidad: modo "Solo Apple Pencil" por defecto, diagnóstico de caché (`drift` + Cache Storage con botón limpiar gráficos cacheados).

---

## 6. Momentos Clave de Interacción y Movimiento (`flutter_animate`)

Todas las animaciones respetan `MediaQuery.disableAnimationsOf(context)` (cuando `reduce-motion` está activo, duración = `0 ms` sin desplazamientos).

| Momento | Coreografía | Duración y Curva | Feedback háptico / Semántico |
| :--- | :--- | :--- | :--- |
| **Entrada de tarjetas (Home / Biblioteca)** | Fade + deslizamiento vertical `12 px`, escalonado `45 ms` (máx. 4 elementos) | `240 ms` · `Curves.easeOutCubic` | — |
| **Sellos de Confianza 1–2–3** | Tres sellos circulares/ovales táctiles con doble borde tipo ex-libris. Al pulsar: compresión `0.94` → rebote `1.0` + rotación sutil (`-2°`, `0°`, `+2°`) + tinta rellena | `220 ms` · `SpringSimulation` (stiffness `380`, damping `22`) | `HapticFeedback.mediumImpact()` + `Semantics(selected: true)` |
| **Revelado de Respuesta (Editorial Page Reveal)** | La línea naranja bajo el enunciado se expande horizontalmente (`0 → 1`), seguida del despliegue vertical + fade de Rúbrica y Síntesis Formal | `280 ms` · `Curves.easeOutCubic` | `HapticFeedback.selectionClick()` |
| **Hypercorrection (Subrayado a mano animado)** | Al detectarse error con Confianza = 3, aparece el panel de contraejemplo y un `CustomPainter` dibuja progresivamente un **subrayado ondulado a mano en `#E65C00`** bajo la frase clave mediante `PathMetric.extractPath(0, len * t)` | `320 ms` · `Curves.easeOutCubic` | `HapticFeedback.heavyImpact()` + anuncio `SemanticsService.announce` |
| **Morning Digest (Portada de Revista)** | Cabecera editorial con número de edición, fecha en versalitas mono, titular disciplinar del concepto estrella, tira KPI de 4 columnas con filetes `1 px`, **vista previa del diagrama principal** (PNG incrustado / CID o SVG en vista local), lista curada con etiquetas legibles en español/inglés | Estático (HTML/CSS compatible con Apple Mail, Gmail y Safari) | Contraste AA en clientes claros y soporte `@media (prefers-color-scheme: dark)` |

---

## 7. Alineación de Gráficos Generados (`core_styles/`)

Para que los diagramas compilados y la interfaz Flutter formen un único sistema editorial:

1. **`core_styles/study_graphics.sty` (TikZ):**
   - Mantener los 7 colores originales intactos para compatibilidad hacia atrás (`blackmain`, `orangeacc`, `creambg`, `orangebg`, `graymuted`, `pureblack`, `navyaccent`).
   - Añadir los tokens pastel y estructurales nuevos:
     - `peachbg` (`#F7E3D4`), `sageacc` (`#3E6E6A`), `sagebg` (`#DCE8E3`), `lavenderacc` (`#5A4A78`), `lavenderbg` (`#E9E3F2`), `butterbg` (`#F7ECC4`), `warmrule` (`#DDD4C6`).
   - Refinar `editorialframe` con borde sutil `warmrule` (`0.7pt`), `rounded corners=8pt` (en armonía con radios orgánicos de la app) y `inner frame sep=12pt`.
   - Añadir estilos semánticos reutilizables: `counterexamplebox` (marco `orangeacc` + `peachbg`), `validbox` (marco `sageacc` + `sagebg`), `highlightregion` (`butterbg`).

2. **`core_styles/lab_style.py` (Matplotlib):**
   - Exportar las constantes nuevas (`PEACH_BG`, `SAGE_ACC`, `SAGE_BG`, `LAVENDER_ACC`, `LAVENDER_BG`, `BUTTER_BG`, `WARM_RULE`, `INK_DARK_BG`, `INK_DARK_TEXT`).
   - Actualizar `axes.prop_cycle` con `[ORANGE_ACC, NAVY_ACC, SAGE_ACC, LAVENDER_ACC, BLACK_MAIN]`.
   - Refinar `axes.edgecolor` a `WARM_RULE`, título con peso semibold y espaciado respirable (`pad=12`), leyendas con borde suave `WARM_RULE` y fondo `CREAM_BG`/`ORANGE_BG`.
   - Soportar parámetro opcional `theme: Literal["paper", "ink"] = "paper"` en `apply_course_style()` para generar variantes oscuras cuando se soliciten.

---

## 8. Checklist de Accesibilidad Obligatorio

- [ ] **Contraste WCAG AA:** `>= 4.5:1` en todo texto normal, `>= 3.0:1` en texto grande (`>= 18 pt` o `14 pt` bold) e iconos/bordes funcionales, en ambos modos (Papel Claro y Tinta Oscura).
- [ ] **Objetivos táctiles `>= 44 × 44 px`:** Todos los botones, sellos de confianza, selectores de color de tinta del pizarrón (envolviendo los puntos visuales de `22 px` en un hitbox de `44×44 px`), chips de filtro y controles de navegación.
- [ ] **Escalado dinámico de texto:** Layouts verificados con `TextScaler.linear(1.35)` y `1.5` sin `RenderFlex overflow`.
- [ ] **Semántica y lectores de pantalla:** `Semantics` explícitos en `ConfidenceStampBar`, `MathScratchpad`, `GraphicZoomViewer`, `HypercorrectionBanner` y tarjetas bento.
- [ ] **Reduce-motion:** Desactivación automática de animaciones de movimiento cuando `MediaQuery.disableAnimationsOf(context) == true`.
- [ ] **Atajos de teclado (macOS / iPad con teclado):** `1`/`2`/`3` para seleccionar confianza (cuando el foco no está en un `TextField`), `Cmd+Enter` para enviar respuesta.
