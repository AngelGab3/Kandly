# Instalación nativa de Kandly en iPad (sin Xcode, con Sideloadly)

Esta guía explica cómo compilar el `.ipa` sin firmar de Kandly en la nube (GitHub Actions) e instalarlo de forma nativa en tu iPad desde una Mac sin Xcode usando **Sideloadly** y un **Apple ID gratuito**.

---

## Requisitos

- **En la Mac**:
  - [Sideloadly](https://sideloadly.io/) instalado (no requiere Xcode).
  - Un **Apple ID gratuito** (recomendable activar la autenticación de dos factores).
  - Cable USB-C / Lightning para la primera instalación.
- **En el iPad**:
  - iPadOS 13.0 o superior.
- **En GitHub**:
  - Haber hecho `git push` de los cambios al repositorio `AngelGab3/Kandly`.

---

## 1. Compilar y descargar el `.ipa` desde GitHub Actions

El workflow `.github/workflows/ios_build.yml` (`Kandly iOS Unsigned IPA`) solo se ejecuta manualmente (`workflow_dispatch`) o al publicar un tag `v*`, para no consumir minutos en cada commit.

1. Abre el repositorio en GitHub y entra en la pestaña **Actions**.
2. En la barra lateral izquierda, selecciona **Kandly iOS Unsigned IPA**.
3. Haz clic en **Run workflow** (selecciona la rama `main`) y vuelve a pulsar **Run workflow**.
   - *Alternativa*: crear y subir un tag con formato `v*` (por ejemplo, `v1.0.0`) dispara la compilación automáticamente.
4. Espera a que el job `Build unsigned iOS IPA (Sideloadly)` termine en verde.
5. En la parte inferior del resumen de la ejecución, sección **Artifacts**, descarga **`Kandly-unsigned-ipa`** (disponible durante **14 días**).
6. Descomprime el archivo `.zip` descargado en tu Mac para obtener **`Kandly-unsigned.ipa`**.

---

## 2. Firmar e instalar con Sideloadly en la Mac

1. Conecta el iPad a la Mac por cable USB. Si el iPad pregunta *"¿Confiar en este ordenador?"*, pulsa **Confiar** e introduce tu código.
2. Abre **Sideloadly** en la Mac:
   - En **iDevice**, verifica que aparezca tu iPad.
   - Arrastra **`Kandly-unsigned.ipa`** al icono **IPA** de Sideloadly.
   - En **Apple ID**, introduce el correo de tu Apple ID gratuito.
   - Deja las opciones avanzadas por defecto (Sideloadly firmará la app y ajustará el certificado gratuito automáticamente).
   - *Nota sobre Anisette*: si Sideloadly solicita soporte de Anisette (Local Anisette o plugin de Mail según tu versión de macOS), sigue el asistente que muestra la propia aplicación.
3. Pulsa **Start**.
4. Si es la primera vez, introduce la contraseña de tu Apple ID y el código de verificación de dos factores (2FA).
5. Cuando el estado muestre **`Done`**, el icono de **Kandly** aparecerá en la pantalla de inicio del iPad.

---

## 3. Activar el Modo desarrollador y confiar en el perfil en el iPad

Antes de poder abrir Kandly por primera vez en iPadOS:

1. **Activar el Modo desarrollador** *(en iPadOS 16 o superior)*:
   - Ve a **Ajustes → Privacidad y seguridad → Modo desarrollador**.
   - Activa el interruptor y **reinicia el iPad** cuando lo solicite.
   - Tras reiniciar, confirma que deseas activar el Modo desarrollador e introduce el código del iPad.
2. **Confiar en tu certificado de desarrollador**:
   - Ve a **Ajustes → General → VPN y gestión de dispositivos**.
   - En la sección *App de desarrollador*, pulsa sobre tu Apple ID.
   - Pulsa **Confiar en "<tu Apple ID>"** y confirma **Confiar**.

Ya puedes abrir Kandly de forma nativa en el iPad.

---

## 4. Configuración inicial dentro de Kandly

El repositorio es público y el `.ipa` generado **no contiene claves ni tokens**.

1. Abre Kandly y entra en **Ajustes** (icono de engranaje).
2. Introduce la URL de tu proyecto Supabase, la `anon key` y tu correo/contraseña para iniciar sesión (o la URL de tu *Local Mirror* si usas el worker en tu red local).
3. Los tokens de sesión se guardan de forma segura en el **Keychain** local del iPad (`flutter_secure_storage`) y los datos de estudio en la base SQLite local (Drift).

---

## 5. Renovación cada 7 días (sin perder datos)

Los certificados firmados con un Apple ID gratuito caducan a los **7 días**; pasado ese plazo, la app dejará de abrir hasta que se vuelva a firmar.

### Opción A: Renovación automática por Wi‑Fi con Sideloadly (recomendada)

1. Conecta el iPad por cable a la Mac una vez, abre **Finder**, selecciona el iPad en la barra lateral y marca **"Mostrar este iPad cuando esté en Wi‑Fi"** (y pulsa *Aplicar*).
2. Asegúrate de que el daemon de Sideloadly esté activo en la barra de menús de macOS y que en Sideloadly esté habilitada la opción de **Auto-refresh** para Kandly.
3. Siempre que la Mac y el iPad estén en la misma red Wi‑Fi, Sideloadly intentará refrescar la firma antes de que pasen los 7 días sin conectar el cable.

### Opción B: Renovación manual

1. Conecta el iPad a la Mac por cable (o selecciona el dispositivo por Wi‑Fi en Sideloadly).
2. Arrastra el mismo `Kandly-unsigned.ipa` (o una nueva versión compilada) a Sideloadly con el **mismo Apple ID** y pulsa **Start**.

> [!WARNING]
> **¡No desinstales Kandly antes de renovar o actualizar!**
> Reinstala siempre **encima de la app existente** usando el **mismo Apple ID** y el mismo bundle ID (`com.angelgab3.kandly`). Si borras la app del iPad, iPadOS eliminará su contenedor local: la base de datos SQLite de Drift (progreso offline y cola de sincronización pendiente), la caché de gráficos y las preferencias.

---

## 6. Límites de la cuenta gratuita de Apple

- **Máximo 3 apps firmadas activas** de forma simultánea por dispositivo con una cuenta gratuita (contando Sideloadly u otras apps instaladas por sideloading).
- **Máximo 10 App IDs cada 7 días** por Apple ID. Kandly solo registra **1 App ID** (`com.angelgab3.kandly`), salvo que cambies el identificador o uses extensiones adicionales (que este proyecto no incluye).
- **Capacidades**: este proyecto evita deliberadamente capacidades de pago (Push Notifications remotas, iCloud/CloudKit, App Groups y Associated Domains). Las **notificaciones locales**, el acceso al **micrófono**, el **Keychain estándar** y la base de datos **SQLite local** funcionan completamente con una cuenta gratuita.
