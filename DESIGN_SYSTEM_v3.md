# Kandly × Apple HIG — Sistema de Diseño v3

**Versión:** 3.0 (Propuesta visual — Fase 1)  
**Dirección de producto:** Apple Human Interface Guidelines para iPadOS (referencia: Things 3, Craft, Bear) fusionado con la identidad editorial cálida de **Kandly** (`Papel #FBF8F1` / `Tinta #141210`, acento naranja único, tipografía **Fraunces** en títulos de concepto y diagramas vectoriales TikZ/Matplotlib).  
**Destino principal:** PWA en Safari de iPad (modo standalone, horizontal `1366×1024` y vertical), con soporte completo offline y secundario en macOS y web de escritorio.

---

## 1. Principios de Diseño ("Kandly × Apple HIG")

1. **Nativo de iPad, alma editorial cálida:** Navegación estándar iPadOS (`NavigationSplitView` lateral de `240 pt` en ancho regular, barra inferior translúcida en ancho compacto), listas agrupadas con separadores finos, controles segmentados y jerarquía tipográfica clara en caja normal (*Sentence / Title Case*).
2. **Un solo protagonista por pantalla:** Cada vista tiene un objetivo inmediato. En **Hoy**, el protagonista es la tarjeta de inicio con el CTA **Empezar repaso**, precedida solo por métricas discretas sin duplicaciones ni blobs decorativos.
3. **Revelación progresiva en Sesión (4 pasos):** En lugar de apilar confianza, texto/voz, pizarrón y botón desactivado a la vez, la sesión guía paso a paso:
   1. **Pregunta:** enunciado + gráfico (si existe), sin distracciones.
   2. **Confianza (`1·2·3`):** control segmentado amplio + atajos `1 / 2 / 3`.
   3. **Responder:** selector de modo (`Pencil` por defecto en iPad | `Voz` | `Texto`).
   4. **Resultado:** revisión prioritaria (si aplica), rúbrica atómica, síntesis formal y calificación de repaso.
   El botón principal vive **siempre fijo** en la barra inferior translúcida sin requerir scroll.
4. **Lenguaje llano en español:** Cero jerga técnica visible en **Hoy** ni en **Sesión** (fuera *"FSRS R=0.90"*, *"EN COLA FSRS"*, *"Sesión neurocognitiva intercalada"*, *"CALIBRACIÓN METACOGNITIVA"*, *"SESION 1."*, *"TIKZ"*). Se usa español natural: *"5 conceptos para hoy · ~15 min"*, *"Revisión prioritaria"*, *"Qué cubriste"*, *"Cómo te fue"*. Los detalles técnicos (FSRS, servidor, URLs) viven únicamente en **Ajustes** o detalles avanzados.
5. **Cero rótulos monoespaciados en MAYÚSCULAS:** `Inter` lleva toda la interfaz y los encabezados de sección. `JetBrains Mono` queda restringida exclusivamente a LaTeX crudo, código y cifras tabulares puntuales.
6. **Un único acento de marca + semánticos limpios:** Naranja Kandly como único color de marca (incluidos los switches activos, eliminando el verde por defecto de iOS). Las materias se identifican con un **punto de color de `8 pt`**, nunca tiñendo tarjetas enteras.

---

## 2. Tokens de Color y Contrastes WCAG 2.1 AA Verificados

**Regla de código:** Ningún widget referencia colores hexadecimales ni `Colors.*` directamente; todo se consume mediante `context.kandly.*` (`ThemeExtension<KandlyTheme>`).

### 2.1 Superficies, Materiales y Tintas

| Token (`context.kandly.*`) | Claro ("Papel") | Oscuro ("Tinta") | Contraste WCAG 2.1 verificado | Rol |
| :--- | :--- | :--- | :--- | :--- |
| `surface` | `#FBF8F1` | `#141210` | — | Lienzo principal del `Scaffold` |
| `surfaceRaised` | `#FFFDF9` | `#1E1B18` | — | Tarjetas, listas agrupadas, contenedor de pregunta |
| `surfaceSecondary` *(nuevo)* | `#F4EFE4` | `#191614` | — | Fondo de sidebar `NavigationSplitView` y barras secundarias |
| `surfaceSunken` | `#EFE9DC` | `#100E0C` | — | Campos de texto, pista de control segmentado, lienzo del pizarrón |
| `surfaceGlass` *(nuevo)* | `#FBF8F1` @ `78%` | `#1E1B18` @ `78%` | — | Material translúcido Liquid Glass (`BackdropFilter` blur `20`) con fallback sólido a `surfaceRaised` si hay "Reducir transparencia" o alto contraste |
| `glassBorder` *(nuevo)* | `#FFFFFF` @ `55%` | `#F3EDE2` @ `10%` | — | Filete especular de `0.5–1 px` en barras/paneles translúcidos |
| `inkPrimary` | `#1A1816` | `#F3EDE2` | `16.69:1` (L) / `16.04:1` (D) sobre `surface`; `17.43:1` (L) / `14.71:1` (D) sobre `surfaceRaised`; `15.44:1` (L) / `15.45:1` (D) sobre `surfaceSecondary` | Títulos, enunciados, síntesis, texto principal |
| `inkSecondary` | `#544E47` | `#BEB5AA` | `7.74:1` (L) / `9.24:1` (D) sobre `surface`; `8.08:1` (L) / `8.47:1` (D) sobre `surfaceRaised`; `7.16:1` (L) / `8.90:1` (D) sobre `surfaceSecondary` | Subtítulos, descripciones, texto de apoyo |
| `inkMuted` | `#6D665E` | `#999086` | `5.33:1` (L) / `5.95:1` (D) sobre `surface`; `5.57:1` (L) / `5.46:1` (D) sobre `surfaceRaised`; `4.68:1` (L) / `6.13:1` (D) sobre `surfaceSunken` | Notas al pie, fechas, iconos inactivos, placeholders |
| `borderSubtle` | `#1A1816` @ `9%` | `#F3EDE2` @ `10%` | — | Separadores finos `0.5–1 px` y bordes de tarjeta |
| `borderStrong` | `#1A1816` @ `20%` | `#F3EDE2` @ `22%` | — | Contornos enfocados o estados activos |
| `shadowTint` | `#3A2818` @ `7%` | `#000000` @ `32%` | — | Sombra cálida difusa en protagonista y barras flotantes |
| `grainOpacity` | `0.025` | `0.035` | — | Textura de papel imperceptible sobre `surface` |

### 2.2 Acento Único de Marca y Estados Semánticos

| Token | Claro | Oscuro | Contraste WCAG 2.1 verificado | Uso |
| :--- | :--- | :--- | :--- | :--- |
| `accent` | `#E65C00` | `#FF7A26` | `3.36:1` (L, UI >= 3:1) / `7.18:1` (D) sobre `surface` | Barras de progreso, trazos, subrayado de hipercorrección, gráficos (nunca texto pequeño sobre claro) |
| `accentCta` | `#C44D00` | `#FF7A26` | `4.76:1` (L con `onAccent`) / `7.18:1` (D con `onAccent`); `4.49:1` (L sobre `surface`) | Botones primarios cápsula, switches activos (`KandlySwitch`), paso/estado seleccionado fuerte |
| `onAccent` | `#FFFFFF` | `#141210` | `4.76:1` (L sobre `accentCta`) / `7.18:1` (D sobre `accentCta`) | Texto e iconos sobre `accentCta` |
| `accentInk` | `#B84700` | `#FF944D` | `5.03:1` (L sobre `surface`), `5.25:1` (L sobre `surfaceRaised`), `4.69:1` (L sobre `accentSoft`); `8.54:1` (D sobre `surface`), `7.45:1` (D sobre `accentSoft`) | Enlaces, ítems activos en sidebar/tab bar, etiquetas interactivas |
| `accentSoft` | `#FCEEE3` | `#2B1D13` | — | Selección sutil en sidebar, lavado cálido en Síntesis Formal |
| `success` / `successSoft` | `#1F6B48` / `#E6F2EC` | `#5CC48E` / `#162820` | `6.08:1` (L sobre `surface`), `5.62:1` (L sobre `Soft`); `8.67:1` (D), `7.17:1` (D sobre `Soft`) | Proposición cubierta, conexión verificada |
| `warning` / `warningSoft` | `#8A5A00` / `#F9F0D6` | `#E8BF5A` / `#2A2313` | `5.59:1` (L sobre `surface`), `5.21:1` (L sobre `Soft`); `10.71:1` (D), `8.92:1` (D sobre `Soft`) | Proposición parcial, estado offline o cola pendiente |
| `danger` / `dangerSoft` | `#B42318` / `#FDECEB` | `#F47E75` / `#301816` | `6.20:1` (L sobre `surface`), `5.75:1` (L sobre `Soft`); `7.20:1` (D), `6.38:1` (D sobre `Soft`) | Proposición omitida, errores, aviso de Revisión prioritaria |

### 2.3 Indicadores de Materia (solo punto de `8 pt`, sin fondos tintados)

| Materia | `dot` (Claro / Oscuro) | Contraste `dot` sobre `surfaceRaised` | Rol |
| :--- | :--- | :--- | :--- |
| `subject.physics` | `#D95B16` / `#FF8A42` | `3.79:1` (L, UI >= 3:1) / `7.32:1` (D) | Punto indicador en Física (el texto va en `inkSecondary`/`inkPrimary`) |
| `subject.mathematics` | `#2B6E68` / `#6FC2B8` | `5.85:1` (L) / `8.23:1` (D) | Punto indicador en Matemáticas |
| `subject.computerScience` | `#5E4FA2` / `#B2A4E6` | `6.63:1` (L) / `7.63:1` (D) | Punto indicador en Computación |
| `subject.interdisciplinary` | `#966D14` / `#E5C366` | `4.60:1` (L) / `10.06:1` (D) | Punto indicador en Interdisciplinario |

*(Nota de compatibilidad: `secondary` `#1B365D` / `#8FB4E8` y `sageSurface` / `lavenderSurface` / `butterSurface` se conservan en `KandlyTheme` únicamente para tinta azul del pizarrón y compatibilidad de API; no se usan como acentos ni fondos de tarjeta en la UI.)*

---

## 3. Tipografía Estilo Apple HIG (Empaquetada OFL, 100 % Offline)

No se empaqueta ni se depende de SF Pro (prohibido por licencia en Flutter Web/CanvasKit). Todas las fuentes están bajo **SIL OFL** en `study_app/assets/fonts/`:

- **Inter:** Equivalente geométrico-humanista de SF Pro para toda la interfaz (navegación, secciones, cuerpo, botones, controles, metadatos y pies).
- **Fraunces:** Reservada exclusivamente para **Large Title** de portada y **Concept Title** (títulos de concepto en Hoy, Sesión, Biblioteca).
- **JetBrains Mono:** Reservada exclusivamente para LaTeX crudo, código y cifras tabulares que exijan alineación monoespaciada. **Prohibida en encabezados de sección o rótulos en mayúsculas.**

| Rol Apple HIG | Token / Estilo | Familia | Tamaño | Peso | Interlineado (`height`) | Tracking | Uso |
| :--- | :--- | :--- | ---: | ---: | ---: | ---: | :--- |
| **Large Title** | `largeTitle` / `displayLarge` | Fraunces | `34 pt` | `600` | `1.15` | `-0.6 pt` | Título de pantalla (`Hoy`, `Biblioteca`, `Ajustes`, `Sesión completada`) |
| **Concept Title** | `conceptTitle` / `headlineLarge` | Fraunces | `28 pt` | `600` | `1.20` | `-0.4 pt` | Título del concepto en Tarjeta de Hoy y Pantalla de Sesión |
| **Title 2** | `title2` / `headlineMedium` | Inter | `22 pt` | `600` | `1.25` | `-0.3 pt` | Encabezados de sección o tarjetas principales |
| **Title 3** | `title3` / `titleLarge` | Inter | `20 pt` | `600` | `1.28` | `-0.2 pt` | Subsecciones y diálogos |
| **Headline** | `headline` / `titleMedium` | Inter | `17 pt` | `600` | `1.35` | `-0.15 pt` | Títulos de tarjetas, proposiciones clave, filas destacadas |
| **Body** | `body` / `bodyLarge` | Inter | `17 pt` | `400` | `1.55` | `0.0 pt` | Enunciados, síntesis formal, explicación del estudiante |
| **Callout** | `callout` | Inter | `16 pt` | `400` | `1.45` | `0.0 pt` | Resúmenes y tarjetas secundarias |
| **Subheadline** | `subheadline` / `bodyMedium` | Inter | `15 pt` | `500` | `1.40` | `0.0 pt` | Etiquetas de fila, botones secundarios, controles segmentados |
| **Footnote** | `footnote` / `bodySmall` | Inter | `13 pt` | `400` | `1.38` | `0.0 pt` | Fechas, duración estimada, atajos, notas de rúbrica |
| **Caption** | `caption` / `labelSmall` | Inter | `12 pt` | `500` | `1.33` | `+0.1 pt` | Etiquetas de tab bar, contadores discretos |
| **Mono Data** | `monoData` / `labelMeta` | JetBrains Mono | `13 pt` | `500` | `1.35` | `0.0 pt` | Editor LaTeX crudo, URLs de servidor, métricas tabulares |

---

## 4. Espaciado, Breakpoints, Radios, Elevación y Motion

### 4.1 Rejilla de 8 pt y Breakpoints
- **Escala espacial:** `4, 8, 12, 16, 24, 32, 48 pt`.
- **Ancho compacto (`< 900 pt`):** iPad en vertical (`768–834 pt`) y móvil (`< 680 pt`). Navegación mediante **Tab Bar inferior translúcida** con 4 pestañas (`Hoy`, `Sesión`, `Biblioteca`, `Ajustes`).
- **Ancho regular (`>= 900 pt`):** iPad horizontal (`1024–1366 pt`) y escritorio. Navegación mediante **Sidebar estilo `NavigationSplitView` (`240 pt`)** fija a la izquierda, con ancho máximo de lectura centrado en **Hoy (`780 pt`)**, **Biblioteca (`860 pt`)** y **Ajustes (`720 pt`)**.

### 4.2 Radios Continuos (Estilo Apple Squircle)
En Flutter se implementan con `ContinuousRectangleBorder` / `RoundedSuperellipseBorder` equivalente visual suave:
- `10 pt`: pulgar activo de control segmentado, chips/badges discretos.
- `14 pt`: botones secundarios, campos de texto, filas seleccionadas en sidebar.
- `20 pt`: tarjetas de contenido, listas agrupadas, marcos de diagramas TikZ/Matplotlib.
- `24 pt`: hojas modales (`showModalBottomSheet`) y diálogo fullscreen.
- `999 pt`: botones primarios tipo cápsula (`Empezar repaso`, `Continuar`, `Evaluar`).

### 4.3 Profundidad, Separadores y Liquid Glass
- **Superficies planas por defecto:** `surfaceRaised` sobre `surface` con borde fino `1 px` (`borderSubtle`) o separador `0.5–1 px` entre filas agrupadas, sin sombras apiladas.
- **Sombra difusa cálida (1 nivel):** Únicamente en la tarjeta protagonista de **Hoy** y en paneles flotantes (`blurRadius: 24, offset: (0, 8), spreadRadius: -4`).
- **Liquid Glass (con moderación):** Aplicado **únicamente** en:
  1. Barra inferior fija de **Sesión** (contiene el CTA siempre visible sin scroll).
  2. Tab Bar inferior en ancho compacto.
  3. Cabecera del visor de gráfico en pantalla completa.
  Implementación: `BackdropFilter(filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20))` + `surfaceGlass` + filete `glassBorder`. Cuando `MediaQuery.highContrastOf(context)` o la preferencia del usuario **"Reducir transparencia"** está activa, cambia automáticamente a superficie sólida `surfaceRaised` con `borderSubtle`.

### 4.4 Motion, Háptica y Accesibilidad
- **Duración estándar:** `220 ms` con `Curves.easeOutCubic` en transiciones entre pasos de Sesión (`AnimatedSwitcher`), selección de confianza y control segmentado.
- **Reducir movimiento:** Si `MediaQuery.disableAnimationsOf(context)` es `true`, todas las duraciones pasan a `Duration.zero` y se eliminan desplazamientos (`slideY`).
- **Feedback háptico:**
  - `HapticFeedback.selectionClick()`: cambio de pestaña, selector de modo (`Pencil | Voz | Texto`), nivel de confianza (`1·2·3`) y calificación al final.
  - `HapticFeedback.lightImpact()`: pulsar CTA principal (`Empezar repaso`, `Continuar`, `Evaluar`, `Siguiente`).
  - `HapticFeedback.mediumImpact()`: inicio de grabación de voz y activación de revisión prioritaria (hipercorrección).
- **Objetivos táctiles y escalado:** Todo elemento interactivo garantiza `>= 44×44 pt`. Los layouts soportan `MediaQuery.textScaler` a `1.35×` y `1.5×` sin desbordamientos (`Flexible`/`Wrap` en lugar de filas rígidas).
- **Atajos de teclado (iPad con Smart Keyboard / macOS):** `1`, `2`, `3` para nivel de confianza (fuera de campos de texto); `⌘ + Enter` o `Ctrl + Enter` para enviar la explicación en el Paso 3.

---

## 5. Componentes Clave y Pantallas

### 5.1 Componentes Base (`lib/core/widgets/`)
- **`KandlyAdaptiveScaffold`:** Sidebar `NavigationSplitView` (`240 pt`) en `>= 900 pt` con iconos `CupertinoIcons` de línea (`house`, `bolt`, `books_vertical`, `slider_horizontal_3`) y estado activo sutil (`accentSoft` + `accentInk`); Tab Bar inferior translúcida Liquid Glass en `< 900 pt`.
- **`KandlyGlassBar`:** Contenedor reutilizable con `BackdropFilter(sigma: 20)`, `surfaceGlass`, `glassBorder` y fallback sólido automático.
- **`KandlySegmentedControl<T>`:** Control segmentado estilo Apple (pista `surfaceSunken`, pulgar elevado `surfaceRaised` con sombra sutil o acento en modo confianza) y altura mínima `44 pt`.
- **`KandlyGroupedList` & `KandlySectionHeader`:** Lista agrupada estilo Ajustes de iOS con encabezados en caja normal (`Inter 15 pt SemiBold`, `inkSecondary`) y divisores internos indentados.
- **`KandlySwitch`:** Wrapper sobre `Switch.adaptive` que fuerza el color activo a `k.accentCta` (naranja Kandly), erradicando el verde por defecto de iOS/iPadOS.
- **`SubjectDot`:** Punto de `8 pt` + nombre de materia en `Inter` (`inkSecondary`), reemplazando a `SubjectPill` en mayúsculas mono.

### 5.2 Diseño por Pantalla
- **Hoy:** Cabecera limpia con fecha en español llano y botón discreto de refrescar; `Large Title` ("Hoy"); fila discreta de métricas secundarias encima del protagonista (`9 días · Racha`, `86 % · Precisión`, `1 · Revisión prioritaria`); tarjeta protagonista única con `5 conceptos para hoy · ~15 min`, materia con punto, título Fraunces del próximo concepto, extracto breve y CTA cápsula **Empezar repaso**; debajo, lista agrupada **Materias** con barras proporcionales discretas y enlace a Biblioteca.
- **Sesión (4 pasos, barra inferior fija siempre visible):**
  - *Cabecera fija:* `< Hoy`, progreso `1 de 5` + barra fina naranja, indicador sutil `Paso X de 4`.
  - *Paso 1 (Pregunta):* Columna de lectura centrada (`maxWidth: 760`) con punto de materia, título en Fraunces, enunciado y gráfico editorial ampliable. Barra inferior: `Continuar`.
  - *Paso 2 (Confianza):* Pregunta como referencia a la izquierda (`48 %`); a la derecha (`52 %`), pregunta *"¿Qué tan seguro estás?"* + control segmentado grande `1 · Dudo | 2 · Probable | 3 · Seguro` + nota `Atajos: 1 · 2 · 3`. Barra inferior: `Volver` y `Responder`.
  - *Paso 3 (Responder):* Pregunta a la izquierda (`44 %`); a la derecha (`56 %`), píldora editable de certeza + selector `[Pencil | Voz | Texto]` (**Pencil por defecto en iPad**). En modo Pencil, lienzo limpio con 3 tintas, deshacer, limpiar, switch naranja `Auto-LaTeX`, `Solo Pencil` y campo LaTeX editable. Barra inferior **siempre visible**: `⌘ + Enter` y CTA `Evaluar`. *(Si el evaluador devuelve una repregunta socrática, aparece destacada encima del área de entrada en el mismo Paso 3).*
  - *Paso 4 (Resultado):* Izquierda (`46 %`): Síntesis formal y diagrama. Derecha (`54 %`): aviso limpio de **Revisión prioritaria** (si aplica, con subrayado orgánico naranja bajo el error clave) y lista **Qué cubriste**. Barra inferior **siempre visible**: selector rápido de dificultad (`Otra vez`, `Difícil`, `Bien`, `Fácil`) + próximo repaso en español llano (`en 13 h`) + CTA `Siguiente` / `Finalizar`.
- **Resumen de Sesión:** Portada serena en Fraunces (`5 conceptos repasados`), fila limpia de métricas, lista agrupada de conceptos a reforzar y botones `Volver a Hoy` / `Ir a Biblioteca`.
- **Biblioteca:** Buscador estilo iOS, filtro segmentado horizontal con puntos de materia, lista agrupada limpia y hoja modal con detalle completo del concepto y botón `Repasar ahora`.
- **Ajustes:** Listas agrupadas estilo iOS (Apariencia, Accesibilidad con *Reducir transparencia*, Estudio con *Solo Apple Pencil por defecto*, Conexión y Sincronización con la única mención técnica necesaria).

---

## 6. Reglas de Redacción y Vocabulario (Antes → Después)

| Contexto | Antes (v2) | Después (v3) |
| :--- | :--- | :--- |
| Fecha y estado en Hoy | `12 DIC 2026 · FSRS R=0.90 · SINCRONIZADO` | `Sábado, 12 de diciembre` (y estado offline solo si no hay red) |
| Subtítulo de Hoy | `Sesión neurocognitiva intercalada: recuerdo activo, calibración y síntesis formal.` | *(Eliminado: la UI habla sola con `5 conceptos para hoy · ~15 min`)* |
| KPIs de Hoy | `EN COLA FSRS` / `RACHA ACTIVA` / `PRECISIÓN 7D` | `Racha` (`9 días`) · `Precisión` (`86 %`) · `Revisión prioritaria` (`1`) |
| Tarjeta Hero | `PRÓXIMO CONCEPTO EN COLA` · `\| MATEMÁTICAS \| Sesion 1.` | `5 conceptos para hoy · ~15 min` · `● Matemáticas` |
| CTA principal Hoy | `Iniciar sesión de consolidación` | `Empezar repaso` |
| Progreso Sesión | `CONCEPTO 1 DE 5` + `ONLINE` | `1 de 5` + `Paso 1 de 4 · Pregunta` |
| Metadatos tarjeta | `\| MATEMÁTICAS \| PREDICCIÓN VISUAL · ES · SESION 1.` | `● Matemáticas` (y arquetipo en caja normal solo en detalle de Biblioteca) |
| Gráfico | `CONFIGURACIÓN INICIAL` · `TIKZ` | Gráfico limpio con solo icono de ampliar (o pie discreto en Resultado) |
| Confianza | `1. CALIBRACIÓN METACOGNITIVA Teclas 1 · 2 · 3` | `¿Qué tan seguro estás?` (`Atajos: 1 · 2 · 3`) |
| Hipercorrección | `HIPERCORRECCIÓN ACTIVADA (CONFIANZA ALTA)` | `Revisión prioritaria` (*"Estabas seguro, pero hubo un detalle clave. Preparamos un contraejemplo para tu próximo repaso."*) |
| Rúbrica | `DESGLOSE DE RÚBRICA ATÓMICA` | `Qué cubriste` |
| Calificación final | `CALIBRACIÓN FSRS` (`Again / Hard / Good / Easy`) | `¿Cómo te fue?` (`Otra vez · Sugerida`, `Difícil`, `Bien`, `Fácil`) |

---

## 7. Plan de Archivos para el Paso C (Implementación)

> Este listado define exactamente qué se creará, modificará o eliminará **después** de que apruebes esta propuesta visual.

### Archivos a crear
- `study_app/lib/core/widgets/kandly_adaptive_scaffold.dart` (sidebar `NavigationSplitView` + tab bar inferior Liquid Glass)
- `study_app/lib/core/widgets/kandly_glass_bar.dart` (`BackdropFilter` + fallback sólido)
- `study_app/lib/core/widgets/kandly_segmented_control.dart` (control segmentado estilo Apple)
- `study_app/lib/core/widgets/kandly_grouped_list.dart` (lista agrupada + `KandlySectionHeader`)
- `study_app/lib/core/widgets/kandly_switch.dart` (switch con acento naranja Kandly)
- `study_app/lib/core/widgets/subject_dot.dart` (punto de color + etiqueta de materia)
- `study_app/lib/features/session/presentation/session_step_indicator.dart` (cabecera de paso y barra de progreso)
- `study_app/lib/features/session/presentation/session_bottom_bar.dart` (barra inferior fija Liquid Glass para los 4 pasos)
- `study_app/lib/features/session/presentation/session_mode_selector.dart` (selector `Pencil | Voz | Texto` con Pencil por defecto en iPad)

### Archivos a modificar
- `study_app/lib/core/theme/kandly_theme.dart` (nuevos tokens `surfaceSecondary`, `surfaceGlass`, `glassBorder`, contrastes AA ajustados, manteniendo API `context.kandly.*`)
- `study_app/lib/core/theme/app_theme.dart` (escala tipográfica Apple HIG con `Inter`, `Fraunces` en display/concepto, `JetBrainsMono` solo monoData, `SwitchThemeData` naranja)
- `study_app/lib/core/di/providers.dart` y `providers.g.dart` (preferencia opcional `reduceTransparencyProvider` y `defaultStylusOnly` si aplica, sin tocar repositorios ni Drift)
- `study_app/lib/core/utils/discipline_labels.dart` (etiquetas y tiempos en lenguaje llano español)
- `study_app/lib/features/home/presentation/home_screen.dart` y subcomponentes de `home/` (un solo protagonista, métricas discretas sin duplicar `86 %`, materias con punto)
- `study_app/lib/features/session/presentation/study_session_screen.dart`, `session_responsive_body.dart`, `concept_prompt_card.dart`, `graphic_zoom_viewer.dart`, `graphic_fullscreen_dialog.dart`, `study_input_panel.dart`, `study_voice_text_card.dart`, `session_empty_queue_body.dart` (flujo progresivo de 4 pasos + barra fija inferior)
- `study_app/lib/features/scratchpad/presentation/math_scratchpad.dart`, `scratchpad_toolbar.dart`, `scratchpad_latex_bar.dart` (encabezado limpio y `KandlySwitch` naranja)
- `study_app/lib/features/review/presentation/confidence_stamp_bar.dart`, `formal_synthesis_card.dart`, `fsrs_rating_bar.dart`, `hypercorrection_banner.dart`, `rubric_breakdown_card.dart`, `session_summary_screen.dart`
- `study_app/lib/features/library/presentation/library_screen.dart`, `library_card_sheet.dart`
- `study_app/lib/features/settings/presentation/settings_screen.dart`, `settings_backend_section.dart`, `settings_sync_reminder_section.dart`
- `study_app/test/study_session_widget_test.dart`, `study_app/test/e2e/study_session_e2e_test.dart`, `study_app/test/goldens/editorial_widgets_golden_test.dart` (actualizar textos esperados y regenerar goldens intencionalmente)
- `DESIGN_SYSTEM.md` (actualizar/reemplazar por v3) y `README.md` (sección visual)

### Archivos a eliminar (solo tras verificar que no queden referencias)
- `study_app/lib/core/widgets/editorial_scaffold.dart` (reemplazado por `kandly_adaptive_scaffold.dart`)
- `study_app/lib/core/widgets/editorial_chrome.dart` (reemplazado por cabecera del sidebar)
- `study_app/lib/core/widgets/subject_pill.dart` (reemplazado por `subject_dot.dart`)
- `study_app/lib/core/widgets/editorial_svg_accent.dart` (solo si queda sin uso al quitar blobs, retículas y starbursts decorativos)
- `study_app/lib/features/home/presentation/home_editorial_header.dart`, `home_kpi_strip.dart`, `home_bento_panels.dart`, `home_hero_concept_card.dart`, `home_subject_map_card.dart` (si se consolidan en los nuevos módulos de `home/presentation/`)
