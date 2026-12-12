# CTRL

CTRL es un juego de retos de programación y lógica para Android y iOS. Resuelve pequeños acertijos, avanza por los niveles y consulta tu progreso, tiempo medio de resolución y racha de actividad.

La aplicación Flutter está en este directorio, `app/`. Este README explica qué ofrece y cómo ejecutarla. La [guía técnica para desarrollo e IA](AGENTS.md) describe su arquitectura y las convenciones para continuar el proyecto o crear uno nuevo. Las rutas de archivos de este documento son relativas a `app/`, salvo indicación contraria.

## Qué puedes hacer

- Resolver los **125 niveles incluidos**, con retos de sintaxis, predicción de resultados, lógica, palabras ocultas y complejidad algorítmica.
- Construir respuestas con un teclado de diez opciones y consultar las pistas disponibles.
- Continuar desde el primer nivel pendiente y volver a jugar los niveles desbloqueados.
- Ver cuántos retos has completado, tu tiempo medio y tu racha de días con niveles resueltos.
- Cambiar tu nombre, elegir entre español, inglés, francés, alemán y japonés y activar o desactivar el sonido de victoria.
- Apoyar el proyecto mediante donaciones dentro de la app, cuando la tienda esté disponible.
- Restablecer los datos desde Ajustes, previa confirmación.

Los niveles y el progreso se guardan en el dispositivo. El juego no necesita una cuenta ni un servidor propio para funcionar. Las donaciones requieren acceso a la tienda; los enlaces de privacidad y términos se abren externamente.

La interfaz actual utiliza un tema oscuro y tipografía JetBrains Mono. El soporte nativo configurado es Android desde API 29 e iOS desde la versión 15.0. La carpeta [`../web/`](../web/) es un proyecto independiente, no una versión web de la app Flutter.

## Cómo jugar

1. Abre la app y pulsa el botón de jugar para comenzar o continuar.
2. Lee el reto y toca las opciones del teclado para formar tu respuesta. Puedes borrarla y volver a intentarlo.
3. Consulta la bombilla si necesitas una pista y envía la respuesta.
4. Al acertar, continúa al siguiente nivel. Desde la lista de niveles puedes repetir los ya desbloqueados.

Las respuestas se comparan exactamente, incluidos espacios y mayúsculas. Los intentos se registran mientras el nivel está pendiente; repetir un nivel completado conserva sus estadísticas. La racha aumenta al resolver niveles en días consecutivos, una vez por día.

## Ejecutar el proyecto

Necesitas Flutter **3.50.1 o superior**, con Dart compatible con **`^3.14.0`**, y las herramientas de Android o iOS. Para iOS necesitas macOS, Xcode y CocoaPods.

### 1. Preparar el acceso a MSBX

La app depende de **MSBX**, el paquete de utilidades y componentes del propietario, distribuido bajo términos de uso propietarios. [`pubspec.yaml`](pubspec.yaml) lo obtiene desde Git:

```yaml
msbx:
  git:
    url: https://github.com/msbxstudio/MSBX-Flutter.git
    ref: main
```

Necesitas Git instalado y acceso al repositorio. La autenticación Git solo es necesaria si el acceso técnico al repositorio o la configuración de tu entorno la exige; la licencia permite descargar, instalar e integrar MSBX sin modificaciones, sin autorización individual. `flutter pub get` descarga el paquete y lo guarda en la caché de Pub; no necesitas clonar MSBX en una carpeta junto a CTRL. El archivo `pubspec.lock` conserva el commit concreto utilizado, aunque la rama `main` avance.

MSBX aporta contratos, excepciones, validación y componentes reutilizables. Su `README.md` y `AGENTS.md`, correspondientes a la revisión utilizada, complementan la documentación de CTRL.

### Licencia de MSBX

La licencia proporcionada por el propietario permite usar MSBX sin modificaciones con fines personales, académicos, profesionales o comerciales, integrarlo en aplicaciones y redistribuirlo, completo o en partes sin modificar, como código fuente o compilado. También permite utilizarlo con herramientas automatizadas e IA y mantener forks o copias sin modificar, sin autorización individual.

Las copias y distribuciones deben conservar los avisos aplicables de autoría, licencia y procedencia e incluir una copia de sus términos. Las modificaciones del código, documentación o recursos originales y la distribución de versiones modificadas requieren autorización previa, expresa y escrita, salvo los permisos reconocidos por los términos de GitHub o la legislación aplicable. La licencia de MSBX no concede derechos sobre el código independiente de la app ni lo obliga a adoptar sus términos.

Que MSBX sea accesible en un repositorio público no lo convierte en software de código abierto ni de dominio público. Este resumen corresponde al `LICENSE` facilitado el 8 de diciembre de 2026; consulta los términos completos y comprueba la licencia de la revisión que distribuyas. La [guía técnica](AGENTS.md#licencia-de-msbx-y-alcance-de-los-permisos) detalla cómo trabajar con esta dependencia.

### 2. Preparar los recursos locales

Además de los archivos versionados, la app necesita:

| Archivo | Uso |
| --- | --- |
| `assets/fonts/JetBrainsMono.ttf` | Tipografía de la interfaz. |
| `assets/audio/success.mp3` | Sonido al completar un nivel. |

Estos archivos existen en el entorno revisado, pero `.gitignore` excluye las fuentes y los audios. Una copia nueva del repositorio debe recibirlos por el canal acordado con el propietario, con los nombres indicados. Los retos, traducciones e imágenes SVG sí están versionados.

### 3. Instalar dependencias y arrancar

Desde la raíz del repositorio:

```sh
cd app
flutter pub get
flutter devices
flutter run -d <id-del-dispositivo>
```

Si tu terminal ya está en `app/`, omite `cd app`. Sustituye `<id-del-dispositivo>` por uno de los identificadores de `flutter devices`. Puedes usar un dispositivo o emulador Android, o un dispositivo o simulador iOS compatible. Para abrir el proyecto nativo de iOS utiliza `ios/Runner.xcworkspace` después de preparar sus dependencias.

No hay un archivo `.env` ni credenciales de backend que configurar para jugar. Las compras y la firma de distribución requieren la configuración correspondiente de las tiendas.

## Datos, ajustes y donaciones

El catálogo, el jugador y su progreso se guardan en SQLite; el idioma y la preferencia de sonido, en el almacenamiento de preferencias del dispositivo. No hay sincronización de progreso entre dispositivos implementada.

Restablecer la app elimina el progreso y el nombre personalizado, vuelve a cargar los niveles y restaura el idioma inglés y el sonido activado. La operación no gestiona ni revierte transacciones de las tiendas.

Las donaciones son consumibles y pueden repetirse. Sus precios se obtienen de la tienda en su moneda y formato; si no están disponibles, Ajustes muestra `—` y el resto de la pantalla sigue funcionando. No se requieren donaciones para desbloquear los niveles incluidos.

## Comprobaciones de desarrollo

Desde `app/`, con dependencias y recursos preparados:

```sh
flutter analyze --no-pub
flutter test --no-pub
```

Los tests cubren persistencia y migraciones, progreso, regresiones de controladores, traducciones, compras simuladas y el ciclo de vida del audio. Las compras reales y el comportamiento nativo deben comprobarse también en sus plataformas.

## Si algo no arranca

| Problema | Qué revisar |
| --- | --- |
| Pub no puede descargar `msbx` | Git instalado, conexión, URL del manifiesto y acceso al repositorio; autenticación si corresponde. |
| Falla la carga de fuente o sonido | Los dos recursos locales indicados arriba. |
| El SDK no reconoce la sintaxis Dart | Las versiones de Flutter y Dart exigidas por el manifiesto. |
| No aparece un dispositivo | `flutter devices` y la instalación de las herramientas de su plataforma. |
| La tienda no devuelve precios o rechaza una donación | La configuración de productos y el entorno de prueba de la tienda. |
| Falla la compilación de distribución | La firma Android o iOS y las credenciales locales correspondientes. |

Para trabajar en el código, empieza por [AGENTS.md](AGENTS.md). La versión de la app, las dependencias y los recursos declarados se consultan en [`pubspec.yaml`](pubspec.yaml).
