<div align="center">
  <img src="study_app/assets/branding/kandly_logo.png" width="112" alt="Kandly">
  <h1>Kandly</h1>
  <p><b>Cuadernos manuscritos con Apple Pencil, documentos LaTeX y estudio espaciado 100% local-first</b></p>
  <p>
    <a href="ARCHITECTURE_SPEC.md">Arquitectura</a> ·
    <a href="DESIGN_SYSTEM.md">Sistema de Diseño</a> ·
    <a href="docs/INSTALL_IPAD.md">Instalación en iPad</a> ·
    <a href="Conectar_Kandly_Mac.command">Conectar Mac</a> ·
    <a href="studio_worker/pyproject.toml">Worker</a>
  </p>
  <br>
  <img src="docs/redesign_v3/after/hoy_ipad_horizontal.png" width="840" alt="Vista principal de Kandly en iPad">
  <p><i>Vista principal de Kandly en iPad (Papel Claro): resumen diario, repaso espaciado FSRS y acceso directo a cuadernos y biblioteca.</i></p>
</div>

---

## Resumen del proyecto

Kandly es un entorno de estudio y toma de notas para **iPadOS**, **iOS** y **macOS** diseñado para trabajar con Apple Pencil, convertir apuntes manuscritos en documentos LaTeX/PDF, reconstruir diagramas geométricos vectoriales y organizar sesiones de repaso espaciado con FSRS. Funciona de forma íntegra sin depender de servicios en la nube ni de modelos de IA externos, e incorpora sincronización local directa con Mac y soporte opcional de Gemini BYOK.

* **Plataformas:** iPadOS / iOS (`>= 15.0`) y macOS mediante Flutter y canales nativos Swift (`Apple Vision`, `AVAudioEngine`).
* **Motor manuscrito (120 Hz):** 7 estilos de trazo, estabilizador de trazo, *hold-to-shape*, síntesis procedural de grafito sobre papel (`AVAudioEngine`), selección por lazo con umbral de solapamiento `≥ 10%` y reflujo horizontal ↔ vertical sin recortes de contenido.
* **Motor local sin IA:** segmentación espacial con `Apple Vision`, `LocalManuscriptEngine`, reconstrucción SVG geométrica con evitación de solapamiento de etiquetas, modo explícito `Local (sin IA)` e interruptor global `Modo 100% local (sin IA)`.
* **Ecuaciones y gráficos:** editor dividido Apple Pencil → LaTeX, cajas de fórmulas transparentes, dinámicas y editables, y generación de gráficos vectoriales con TikZ y Matplotlib.
* **Estudio espaciado (FSRS):** deduplicación inteligente de flashcards, carrusel horizontal de pendientes en *Hoy* y detección de hipercorrección al comparar confianza vs. acierto.
* **IA opcional (BYOK):** integración directa con Google Gemini limitada a 3 modelos curados (`gemini-3.5-flash-lite`, `gemma-4-31b-it` y `gemma-4-26b-a4b-it`), desactivable globalmente en Ajustes.
* **Sincronización local con Mac:** script `Conectar_Kandly_Mac.command` con código QR en terminal, descubrimiento automático por Bonjour (`_kandly._tcp`), escáner QR auto-rotativo en iPad y `LaunchAgent` opcional de arranque automático.
* **Verificación:** `flutter analyze` limpio (`0` advertencias/errores), `88` pruebas en Flutter y suite `pytest` en el worker de Python.

---

## Vistas y capacidades clave

### 1. Interfaz editorial y modos de lectura

<table align="center">
  <tr>
    <td width="50%" align="center">
      <b>Papel Claro</b><br><br>
      <img src="docs/redesign_v3/after/hoy_ipad_horizontal.png" alt="Kandly Papel Claro">
    </td>
    <td width="50%" align="center">
      <b>Tinta Oscura</b><br><br>
      <img src="docs/redesign_v3/after/hoy_ipad_horizontal_dark.png" alt="Kandly Tinta Oscura">
    </td>
  </tr>
</table>

La interfaz combina una barra superior de herramientas en una sola fila con submenús tipo *popover*, etiquetas personalizables por el usuario para cualquier área de estudio y memoria del tema seleccionado al alternar entre modo claro y oscuro.

### 2. Gráficos científicos y evaluación diagnóstica

<table align="center">
  <tr>
    <td width="50%" align="center">
      <b>Flujo Hamiltoniano vs. Disipativo (Matplotlib)</b><br><br>
      <img src="vault/graphics/showcase/mpl_hamiltonian_flow.png" alt="Flujo Hamiltoniano y Disipativo">
    </td>
    <td width="50%" align="center">
      <b>Evolución Unitaria y Proyección (TikZ)</b><br><br>
      <img src="vault/graphics/showcase/tikz_quantum_isometry.png" alt="Evolución Unitaria y Proyección">
    </td>
  </tr>
</table>

<div align="center">
  <br>
  <img src="docs/redesign_v3/after/sesion_paso4_ipad_horizontal.png" width="780" alt="Evaluación diagnóstica y rúbrica paso a paso">
  <p><i>Sesión de repaso activo (Paso 4): calibración de confianza con alerta de revisión prioritaria, rúbrica desglosada y programación del siguiente intervalo FSRS.</i></p>
</div>

### 3. Modos de conversión de manuscritos

| Modo | Motor | Uso de IA | Resultado |
| :--- | :--- | :--- | :--- |
| `Local (sin IA)` | `Apple Vision` + `LocalManuscriptEngine` + SVG geométrico | Ninguno (100% offline) | Documento editorial estructurado, ecuaciones LaTeX locales y diagramas vectoriales limpios |
| `Fiel limpio` | `Apple Vision` + canal nativo local / puente sin reescritura | Opcional (sin inventar contenido) | Transcripción fiel del apunte manuscrito preservando estructura, fórmulas y bocetos |
| `Estudio enriquecido` | `Gemini BYOK` (o fallback local automático) | Opcional (`gemini-3.5-flash-lite` / `gemma-4-*`) | Síntesis de estudio enriquecida con resúmenes, aclaraciones y preparación para flashcards |

---

## Estructura del repositorio

| Ruta | Contenido | Referencia |
| :--- | :--- | :--- |
| `study_app/` | Aplicación principal en Flutter (iPadOS, iOS, macOS), lienzo 120 Hz, motor local y pruebas | [pubspec.yaml](study_app/pubspec.yaml) |
| `studio_worker/` | Worker en Python (FastAPI, FSRS, pipeline LaTeX/TikZ/Matplotlib, servidor LAN y QR) | [pyproject.toml](studio_worker/pyproject.toml) |
| `Conectar_Kandly_Mac.command` | Lanzador interactivo para conectar Mac e iPad por red local mediante QR y Bonjour | [Conectar_Kandly_Mac.command](Conectar_Kandly_Mac.command) |
| `vault/graphics/showcase/` | Ejemplos vectoriales y rasterizados generados con TikZ y Matplotlib | [tikz_quantum_isometry.tex](vault/graphics/showcase/tikz_quantum_isometry.tex) |
| `docs/` | Guía de instalación en iPad y capturas de referencia de la interfaz editorial | [INSTALL_IPAD.md](docs/INSTALL_IPAD.md) |
| `ARCHITECTURE_SPEC.md` | Especificación técnica de arquitectura local-first, sincronización y módulos | [ARCHITECTURE_SPEC.md](ARCHITECTURE_SPEC.md) |
| `DESIGN_SYSTEM.md` | Sistema de diseño visual, tipografía, paletas de papel/tinta y componentes | [DESIGN_SYSTEM.md](DESIGN_SYSTEM.md) |
| `supabase/` | Esquemas, migraciones y funciones edge opcionales para respaldo remoto | [README_SETUP.md](supabase/README_SETUP.md) |

---

## Inicio rápido

### 1. Conectar Mac e iPad en red local (sin nube)

```bash
./Conectar_Kandly_Mac.command
```

El script inicia el worker local en la Mac, muestra el código QR en la terminal y anuncia el servicio `_kandly._tcp` por Bonjour para emparejar el iPad desde **Ajustes**.

### 2. Compilar e instalar en iPad (Xcode)

Consulta la guía completa en [docs/INSTALL_IPAD.md](docs/INSTALL_IPAD.md). Flujo base desde terminal:

```bash
cd study_app
flutter pub get
cd ios && pod install && cd ..
flutter build ios --release
```

### 3. Verificación (análisis y pruebas)

```bash
# Aplicación Flutter
cd study_app && flutter analyze --no-pub && flutter test --no-pub

# Worker Python
cd studio_worker && uv run pytest
```
