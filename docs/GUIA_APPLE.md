# Guía del ecosistema Apple de Kandly

Kandly está pensado de principio a fin para el **ecosistema Apple** — **iPadOS + Apple Pencil**, **macOS** y la vista **Web local** servida por tu propia Mac. Todo funciona *local-first*: tus cuadernos, trazos, fórmulas, flashcards y audios viven primero en tus dispositivos, sin depender de servidores externos ni suscripciones.

---

## 1. Piezas del sistema y cómo trabajan juntas

| Componente | Rol en tu flujo de estudio |
| :--- | :--- |
| **iPad + Apple Pencil** | Lienzo manuscrito a 120 Hz, conversión de escritura a texto y LaTeX, audio sincronizado con el trazo, sonidos de escritura nativos (`AVAudioEngine`) y repaso espaciado FSRS. |
| **Mac (servicios en segundo plano)** | Guarda la bóveda central (`vault/`), compila LaTeX / TikZ / Matplotlib, ejecuta IA opcional (Gemini BYOK) y sirve la app Web en tu red Wi-Fi local. |
| **Navegador Web (`http://<IP-Mac>:8765`)** | Mismos cuadernos y flashcards de tu Mac desde Safari o Chrome sin instalar nada extra. |
| **Widgets Übersicht en el escritorio de macOS** | Dock compacto con estado del servidor, botones rápidos **Abrir Web**, **QR iPad** y **Snip**, más la tarjeta fija **Flashcards** con tu progreso del día. |

### Arranque automático en macOS (`LaunchAgents`)

Cuando inicias sesión en tu Mac, se arrancan solos tres servicios locales:

* `com.kandly.server` — Servidor FastAPI + API local + interfaz Web en `0.0.0.0:8765` con anuncio Bonjour `_kandly._tcp`.
* `com.kandly.vault-daemon` — Sincronización automática de la bóveda (`vault/`) e instantáneas locales en Git.
* `com.kandly.daily` — Mantenimiento y preparación diaria de tarjetas (06:00).

Puedes revisar su estado en cualquier momento desde terminal:

```bash
launchctl list | grep kandly
```

---

## 2. Cómo emparejar tu iPad y tu Mac

Tienes dos formas de conectar ambos dispositivos en la misma red Wi-Fi:

1. **Con el widget de la Mac (más rápido):** haz clic en **QR iPad** en el dock de Kandly en tu escritorio. En el iPad abre **Ajustes → Conectar con tu Mac → Escanear QR de mi Mac**.
2. **Desde terminal:** ejecuta `./Conectar_Kandly_Mac.command` en la raíz del repo para abrir el panel con código QR y dirección local.
3. **Descubrimiento automático Bonjour:** en el iPad entra a **Ajustes → Buscar Mac en Wi-Fi** y elige tu Mac cuando aparezca anunciada por `_kandly._tcp`.

Una vez conectados, las dos plataformas comparten tus cuadernos, páginas y flashcards sin pasar por la nube.

---

## 3. Uso diario del ecosistema completo

### Cuadernos manuscritos y portadas artesanales
* En **Cuadernos** puedes organizar tu material en **Carpetas** y **Cuadernos** con portadas de estilo papelería digital (`Clásica`, `Cuadros`, `Broche` y `Minimal`).
* Al crear o renombrar una carpeta o cuaderno con el **Apple Pencil**, el campo muestra un área de escritura a la izquierda y el texto reconocido **al lado derecho** para que escribas sin tapar lo que se va compilando.
* Dentro del editor cuentas con una barra de herramientas con iconos vectoriales de papelería propios (pluma fuente, estilógrafo técnico, pincel, lápiz de grafito, resaltador, borrador, lazo, regla, texto, LaTeX, imagen y láser) y una pestaña vertical lateral en el borde derecho para navegar entre páginas.

### Conversión de apuntes a documento y flashcards
* **Gemini BYOK (opcional):** usa los modelos configurados en **Ajustes** (`gemini-3.5-flash-lite`, `gemma-4-31b-it` o `gemma-4-26b-a4b-it`) para sintetizar apuntes y crear flashcards de calidad.
* **Modo 100% local (sin IA):** convierte tus manuscritos usando `Apple Vision` + motor local en el dispositivo + diagramas SVG geométricos sin enviar datos a internet.
* Las flashcards creadas en el iPad se sincronizan con la Mac mediante `POST /cards/sync-batch` (idempotente), actualizando al instante tanto la app Web como el widget fijo **Flashcards** del escritorio.

---

## 4. Audio inmersivo y Pomodoro / Temporizador

Kandly integra dos motores procedurales nativos en `AVAudioEngine` (con categoría `.ambient` y `.mixWithOthers` para **no cortar** tu música, pódcast ni grabaciones de clase):

### Sonidos de escritura por herramienta
Actívalos desde el popover de la pluma o en **Ajustes → Estudio y Apple Pencil**:

* **7 perfiles acústicos distintos:** lápiz de grafito, pluma fuente, estilógrafo técnico, pincel, resaltador, borrador y lazo.
* **3 texturas de papel:** `Liso`, `Algodón` y `Cuaderno`.
* **Control de volumen independiente** y clics táctiles suaves al encajar formas geométricas (*hold-to-snap*).
* En la versión **Web**, los mismos perfiles se sintetizan en tiempo real con **Web Audio API**.

### Biblioteca musical de Pomodoro, Temporizador y Cronómetro
Abre el reloj en la barra lateral del editor y despliega **Sonidos**:

* **8 timbres musicales offline** (con vista previa al tocar): *Cuenco Zen*, *Marimba cálida*, *Acorde de piano*, *Campana clásica*, *Arpa suave*, *Gota cristalina*, *Madera japonesa* y *Pulso discreto*.
* **Alertas independientes:** elige un timbre para **Fin de foco** y otro distinto para **Fin de descanso**.
* **4 fondos suaves de concentración** mientras el temporizador corre: *Sin fondo*, *Tic-tac suave*, *Lluvia tenue* y *Biblioteca*.

---

## 5. Respaldos y resistencia si desinstalas Kandly en tu iPad

### ¿Qué pasa si desinstalo Kandly de mi iPad?

* **Tus cuadernos y flashcards sincronizados NO se pierden.** Todo lo que tu iPad ya sincronizó con la Mac vive fuera de la app de iPadOS, dentro de la carpeta local `vault/` de tu Mac:
  * Cuadernos manuscritos y páginas (`vault/notebooks/`).
  * Base de datos de flashcards y repasos FSRS (`vault/knowledge.sqlite`).
  * Gráficos TikZ / Matplotlib y documentos exportados.
  * Historial automático de versiones locales (Git Time Machine en `vault/`).
* Al reinstalar Kandly en el iPad y volver a enlazarla con tu Mac (por QR o Bonjour), recuperas tus cuadernos y tarjetas desde `vault/`.
* **¿Qué sí se puede perder al desinstalar?** Únicamente los trazos, cuadernos o tarjetas que creaste **offline en el iPad** y que todavía **no se habían sincronizado** con tu Mac (ya que iOS elimina el contenedor local de la app al desinstalarla). Antes de desinstalar o cambiar de iPad, asegúrate de que la app muestre conexión con tu Mac y realiza un toque de sincronización.

### Cómo actualizar Kandly en tu iPad sin borrar datos locales

> **Importante:** nunca uses `flutter install` para actualizar una instalación con datos locales en iPad, porque desinstala la app primero y borra su base SQLite local.

En su lugar, compila en modo release e instala **en el mismo sitio** (*in-place*) con `devicectl`:

```bash
cd study_app
flutter build ios --release
xcrun devicectl device install app \
  --device <UDID_DE_TU_IPAD> \
  build/ios/iphoneos/Runner.app
```

Así se actualiza el binario y se conservan tus cuadernos locales, preferencias y audios sin perder nada.
