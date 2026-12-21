<div align="center">
  <img src="study_app/assets/branding/kandly_logo.png" width="128" alt="Kandly">
  <h1>Kandly</h1>
  <p><b>Cuadernos manuscritos con Apple Pencil, documentos LaTeX y estudio espaciado local-first para el ecosistema Apple</b></p>
  <p>
    <a href="docs/GUIA_APPLE.md">Guía Ecosistema Apple</a> ·
    <a href="docs/INSTALL_IPAD.md">Instalación en iPad</a> ·
    <a href="ARCHITECTURE_SPEC.md">Arquitectura</a> ·
    <a href="DESIGN_SYSTEM.md">Sistema de Diseño</a> ·
    <a href="Conectar_Kandly_Mac.command">Conectar Mac</a>
  </p>
  <br>
  <img src="docs/screenshots_v4/hoy_durazno.png" width="860" alt="Vista principal de Kandly (Durazno Crema)">
  <p><i>Vista principal de Kandly (Durazno Crema): nuevo logo botánico transparente, iconografía propia de papelería, repaso espaciado FSRS y portadas artesanales.</i></p>
</div>

---

## Ecosistema Apple local-first

Kandly está diseñado para trabajar de forma fluida entre tu **iPad con Apple Pencil**, tu **Mac** y la interfaz **Web local** servida desde tu propia red Wi-Fi — sin depender de la nube ni de suscripciones:

* **iPadOS / iOS (`>= 15.0`) + Apple Pencil:** lienzo manuscrito a 120 Hz, títulos de carpeta con escritura *lado a lado* (pad de escritura a la izquierda y texto reconocido a la derecha), portadas estilo papelería digital (`Clásica`, `Cuadros`, `Broche` y `Minimal`) y pestañas verticales de página en el borde derecho.
* **macOS en segundo plano (`LaunchAgents`):** arranque automático de `com.kandly.server` (`0.0.0.0:8765`, Bonjour `_kandly._tcp`), `com.kandly.vault-daemon` (bóveda `vault/` + instantáneas Git locales) y `com.kandly.daily` (mantenimiento diario 06:00).
* **Widgets de escritorio Übersicht:** dock rápido con botones **Abrir Web**, **QR iPad** y **Snip**, más una tarjeta fija **Flashcards** que muestra tus tarjetas pendientes del día en tiempo real.
* **Navegador Web local (`http://<IP-Mac>:8765`):** acceso inmediato desde Safari o Chrome a los mismos cuadernos y flashcards almacenados en tu Mac.
* **Identidad visual propia:** nuevo logo botánico de cuaderno y pluma fuente con fondo transparente e **18 iconos vectoriales de papelería** hechos a medida para navegación y herramientas del editor.
* **Sonidos procedurales por herramienta (`AVAudioEngine` / Web Audio):** 7 perfiles acústicos diferenciados (lápiz de grafito, pluma fuente, estilógrafo técnico, pincel, resaltador, borrador y lazo), 3 texturas de papel (`Liso`, `Algodón`, `Cuaderno`), control de volumen y clic táctil de *snap*. Usa `.ambient` con `.mixWithOthers` para no interrumpir tu música ni grabaciones.
* **Biblioteca musical de Pomodoro y Temporizador:** 8 timbres offline con vista previa instantánea (*Cuenco Zen*, *Marimba cálida*, *Acorde de piano*, *Campana clásica*, *Arpa suave*, *Gota cristalina*, *Madera japonesa* y *Pulso discreto*), alertas distintas para foco y descanso, y 4 fondos suaves (*Sin fondo*, *Tic-tac suave*, *Lluvia tenue* y *Biblioteca*).
* **Resistencia ante desinstalación:** todo lo que tu iPad sincroniza vive en `vault/` en tu Mac (`vault/notebooks/`, `vault/knowledge.sqlite` y Git Time Machine). Si desinstalas o cambias de iPad, al reinstalar y reconectar con la Mac recuperas tus apuntes y tarjetas sincronizados.
* **Verificación:** `flutter analyze` limpio (`0` advertencias/errores), `110` pruebas en Flutter (incluyendo pruebas de iconos, persistencia de audio/Pomodoro y goldens) y `10` pruebas clave de contrato/API en Python (`pytest`).

---

## Capturas de la interfaz

### 1. Inicio: Durazno Crema y Cacao Nocturno

<table align="center">
  <tr>
    <td width="50%" align="center">
      <b>Durazno Crema</b><br><br>
      <img src="docs/screenshots_v4/hoy_durazno.png" alt="Kandly Hoy en Durazno Crema">
    </td>
    <td width="50%" align="center">
      <b>Cacao Nocturno</b><br><br>
      <img src="docs/screenshots_v4/hoy_cacao.png" alt="Kandly Hoy en Cacao Nocturno">
    </td>
  </tr>
</table>

### 2. Cuadernos artesanales y galería de temas

<table align="center">
  <tr>
    <td width="50%" align="center">
      <b>Cuadernos y carpetas</b><br><br>
      <img src="docs/screenshots_v4/cuadernos_durazno.png" alt="Cuadernos de Kandly con portadas artesanales">
    </td>
    <td width="50%" align="center">
      <b>8 temas y conexión con Mac</b><br><br>
      <img src="docs/screenshots_v4/ajustes_temas.png" alt="Ajustes y galería de temas de Kandly">
    </td>
  </tr>
</table>

### 3. Editor manuscrito y barra de herramientas de papelería

<div align="center">
  <img src="docs/screenshots_v4/editor_cuaderno.png" width="820" alt="Editor de cuaderno Kandly con iconos de papelería y pestañas de página">
  <p><i>Editor de cuadernos: barra superior con iconos vectoriales propios, selección de color/herramienta, pestaña lateral vertical de páginas y acceso al Pomodoro musical.</i></p>
</div>

### 4. Gráficos científicos vectoriales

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

---

## Modos de conversión de manuscritos

| Modo | Motor | Uso de IA | Resultado |
| :--- | :--- | :--- | :--- |
| `Local (sin IA)` | `Apple Vision` + `LocalManuscriptEngine` + SVG geométrico | Ninguno (100% offline) | Documento editorial estructurado, ecuaciones LaTeX locales y diagramas vectoriales limpios |
| `Fiel limpio` | `Apple Vision` + puente local sin reescritura | Opcional (sin inventar contenido) | Transcripción fiel del apunte preservando estructura, fórmulas y bocetos |
| `Estudio enriquecido` | `Gemini BYOK` (o fallback local automático) | Opcional (`gemini-3.5-flash-lite`, `gemma-4-31b-it`, `gemma-4-26b-a4b-it`) | Síntesis de estudio enriquecida con resúmenes y generación de flashcards |

---

## Inicio rápido

Lee la guía completa del flujo Apple en **[docs/GUIA_APPLE.md](docs/GUIA_APPLE.md)** (emparejamiento por QR/Bonjour, widgets Übersicht, audio, Pomodoro y cómo proteger tus datos).

### 1. Conectar Mac e iPad en red local

```bash
./Conectar_Kandly_Mac.command
```

También puedes abrir el QR en cualquier momento desde el botón **QR iPad** del widget de Kandly en tu escritorio de macOS.

### 2. Actualizar o instalar en iPad sin borrar datos locales

```bash
cd study_app
flutter pub get
flutter build ios --release
xcrun devicectl device install app --device <UDID_DE_TU_IPAD> build/ios/iphoneos/Runner.app
```

> Nunca uses `flutter install` para actualizar una instalación con datos locales, ya que desinstala la app primero y borra su contenedor SQLite.

### 3. Compilar la app Web y ejecutar pruebas

```bash
# Web release (servida automáticamente por com.kandly.server en :8765)
cd study_app && flutter build web --release

# Análisis y suite de pruebas Flutter
cd study_app && flutter analyze && flutter test --reporter=compact

# Pruebas de contrato y API del worker Python
cd studio_worker && .venv/bin/pytest tests/test_desktop_api.py tests/test_kandly_studio_v2.py tests/test_api_contract.py
```

---

## Estructura del repositorio

| Ruta | Contenido | Referencia |
| :--- | :--- | :--- |
| `study_app/` | App Flutter (iPadOS, iOS, macOS, Web), lienzo 120 Hz, motores de audio `AVAudioEngine`/Web Audio y pruebas | [pubspec.yaml](study_app/pubspec.yaml) |
| `studio_worker/` | Worker Python (FastAPI, FSRS, pipeline LaTeX/TikZ/Matplotlib, servidor LAN, QR SVG y API de escritorio) | [pyproject.toml](studio_worker/pyproject.toml) |
| `docs/GUIA_APPLE.md` | Guía completa del ecosistema Apple, audio, Pomodoro y respaldos ante desinstalación | [GUIA_APPLE.md](docs/GUIA_APPLE.md) |
| `docs/INSTALL_IPAD.md` | Guía de compilación y firma en Xcode para iPad | [INSTALL_IPAD.md](docs/INSTALL_IPAD.md) |
| `docs/screenshots_v4/` | Capturas actuales de la interfaz, temas y editor de cuadernos | [screenshots_v4](docs/screenshots_v4) |
| `Conectar_Kandly_Mac.command` | Lanzador interactivo con código QR y anuncio Bonjour `_kandly._tcp` | [Conectar_Kandly_Mac.command](Conectar_Kandly_Mac.command) |
| `ARCHITECTURE_SPEC.md` | Especificación técnica de arquitectura local-first y sincronización | [ARCHITECTURE_SPEC.md](ARCHITECTURE_SPEC.md) |
| `DESIGN_SYSTEM.md` | Sistema de diseño visual, tipografía y paletas de papel/tinta | [DESIGN_SYSTEM.md](DESIGN_SYSTEM.md) |
