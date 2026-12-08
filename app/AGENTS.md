# Guía técnica de CTRL para desarrollo y agentes

## 1. Alcance y lectura de esta guía

Esta guía documenta la aplicación Flutter de este directorio, `app/`, revisada el 7 de diciembre de 2026. Sirve para mantener CTRL y como referencia para iniciar otra app con la misma organización. Las instrucciones explícitas del propietario prevalecen. El código y los manifiestos de la versión instalada determinan las firmas y el comportamiento efectivos. Salvo indicación contraria, las rutas son relativas a `app/`.

`../web/` es otro proyecto y dispone de sus propias instrucciones. No apliques a ese directorio los patrones Flutter de este documento. `../docs/PROJECT_CONTEXT.md` está vacío en esta revisión. [`../docs/CODE_STYLE_GUIDE.md`](../docs/CODE_STYLE_GUIDE.md) aporta las convenciones de estilo y documentación de código; sus ejemplos y solicitudes de formato no sustituyen la tarea concreta del usuario.

La guía distingue tres categorías:

- **Convenciones:** organización y criterios que debe conservar el desarrollo nuevo.
- **Implementación actual:** decisiones particulares de CTRL que ayudan a entender su funcionamiento.
- **Límites observados:** problemas o ausencias que no deben convertirse en requisitos de otra app.

Antes de cambiar código, revisa `git status --short`, el [README](README.md), `pubspec.yaml`, `analysis_options.yaml` y los archivos afectados. Respeta los cambios existentes. Una tarea documental no autoriza corregir comportamiento, migrar librerías ni modificar el paquete MSBX. No cambies versión, identificadores nativos, productos, firma o datos persistidos como efecto secundario de otra tarea.

Para orientarte: estructura y herencia en las secciones 3–5; arranque, DI y controladores en 6–8; datos y servicios en 9–10; navegación/UI/localización en 11–13; compras y plataforma en 14–15; convenciones y recetas en 16–18; verificación y pendientes en 19–20.

## 2. Plataforma y dependencias

El paquete se llama `ctrl`, es privado (`publish_to: none`) y declara la versión `1.3.2+20261204`. Requiere Dart `^3.14.0` y Flutter `>=3.50.1`. El código utiliza declaraciones modernas como `const new(...)`, `factory fromMap(...)`, constructores primarios, patrones, records y elementos null-aware `?leading`. No reescribas esta sintaxis para acomodar un SDK antiguo.

Las siguientes son restricciones del manifiesto, no una recomendación de actualizar versiones:

| Dependencia | Restricción | Responsabilidad |
| --- | --- | --- |
| `flutter`, `flutter_localizations` | SDK | Framework y localización del framework. |
| `msbx` | Git: `https://github.com/msbxstudio/MSBX-Flutter.git`, `ref: main` | Contratos, excepciones, validación, helpers, extensiones y widgets del propietario. |
| `flutter_riverpod` | `^2.6.1` | Estado, composición de dependencias, overrides e invalidación. |
| `go_router` | `^18.1.4` | Navegación declarativa de páginas. |
| `material_ui`, `cupertino_ui` | `^1.11.1`, `^1.1.7` | Componentes y tipos visuales utilizados en lugar de imports generales Material/Cupertino del SDK. |
| `easy_localization`, `intl` | `^3.0.8`, `^0.20.3` | Catálogos JSON y utilidades de internacionalización; no existe un servicio propio de `intl`. |
| `shared_preferences` | `^2.5.6` | Preferencias de idioma y sonido. |
| `sqflite`, `path` | `^2.4.6`, `^1.9.1` | SQLite local y construcción de su ruta. |
| `in_app_purchase` | `^3.3.1` | Compras/donaciones y stream de transacciones. |
| `in_app_purchase_android`, `in_app_purchase_storekit` | `^0.5.5`, `^0.4.17` | Integraciones de compras declaradas para Android/iOS. |
| `audioplayers` | `^6.8.1` | Efecto de victoria y configuración de audio. |
| `flutter_svg`, `url_launcher` | `^2.5.0`, `^6.3.3` | SVG y enlaces externos. |
| `cupertino_icons`, `flutter_tabler_icons`, `lucide_flutter`, `material_symbols_icons` | `^2.0.0`, `^1.43.0`, `^1.77.0`, `^4.2960.0` | Colecciones de iconos declaradas; no asumas que todas se usan en cada pantalla. |

Las dependencias de desarrollo son `flutter_test` del SDK, `flutter_lints ^6.0.0`, `sqflite_common_ffi ^2.4.7` e `in_app_purchase_platform_interface ^1.4.1`. `pubspec.lock` está versionado: consérvalo y evita actualizaciones incidentales. No hay `build_runner`, Freezed, Riverpod Generator, GetIt, BLoC, cliente HTTP, autenticación ni backend propio implementados.

### Resolución de MSBX desde Git

La referencia del manifiesto es:

```yaml
msbx:
  git:
    url: https://github.com/msbxstudio/MSBX-Flutter.git
    ref: main
```

Git debe estar disponible y el entorno local o CI debe poder acceder al repositorio HTTPS. La autenticación depende del acceso técnico al repositorio y de la configuración del entorno; no es una autorización individual de uso exigida por la licencia para las operaciones permitidas. `flutter pub get` resuelve y descarga el paquete en la caché de Pub; no depende de una carpeta hermana ni de una publicación en pub.dev. El nombre usado en imports sigue siendo `package:msbx/...`.

`ref: main` selecciona una rama móvil; el commit concreto se guarda en `packages.msbx.description.resolved-ref` de `pubspec.lock`, junto con URL, ref y `source: git`. Con un lockfile válido, `pub get` conserva esa revisión; no equivale a actualizar al último commit de `main`. No edites el lockfile ni la copia de la caché manualmente.

Cuando la tarea solicite actualizar MSBX, ejecuta `flutter pub upgrade msbx` desde `app/`, revisa el diff del lockfile y las APIs de la nueva revisión, y ejecuta las verificaciones de integración. No cambies la URL, la rama ni sustituyas la fuente Git por `path` como efecto secundario de otra tarea.

### MSBX como dependencia de arquitectura

Lee también el `LICENSE`, el `README.md` y el `AGENTS.md` de la revisión de MSBX utilizada. Localiza el paquete resuelto mediante su entrada en `.dart_tool/package_config.json`, generada por Pub; no presupongas una ruta fija de caché ni un checkout local junto a CTRL. Si el propietario adjunta la guía de MSBX por separado, contrástala con las firmas de la revisión resuelta y con la licencia proporcionada. Una guía antigua no debe introducir restricciones que contradigan los permisos de esa licencia. Al entregar esta guía a otra IA puedes adjuntar ambos documentos y el `LICENSE` aplicable. No copies aquí el inventario ni los contratos completos de MSBX.

En CTRL, MSBX aporta el vocabulario compartido: `Refreshable`, `Copyable`, `Disposable`, `AppException`, sus excepciones concretas, `Validator`, `pageOf`, helpers de modales/snackbars, extensiones y widgets como `NavigationButton`, `FillScrollView` y `AnimatedChild`. Riverpod administra el estado y GoRouter las rutas; MSBX no reemplaza ninguno de los dos.

Importa únicamente las fachadas públicas `package:msbx/{contracts,exceptions,config,extensions,helpers,utils,validation,widgets}.dart` según necesidad. No uses `src/` ni parches la caché de Pub para resolver un problema de la app; utiliza las interfaces y los mecanismos de extensión permitidos. Las modificaciones del paquete se rigen por la licencia y por el alcance del encargo del propietario, no se presumen autorizadas por una tarea sobre CTRL. `msbx.dart` no reexporta `widgets.dart`. Verifica la API de la copia instalada antes de añadir una llamada.

### Licencia de MSBX y alcance de los permisos

Resumen documental actualizado el **8 de diciembre de 2026**, a partir del `LICENSE` proporcionado por el propietario: **MSBX — PROPRIETARY TERMS OF USE**. No sustituye el texto completo. Su disponibilidad pública no lo convierte en software de código abierto, software de libre modificación ni dominio público.

| Materia | Condiciones de la licencia proporcionada |
| --- | --- |
| Uso e integración (§3) | Licencia no exclusiva, mundial y sin regalías, sin autorización individual, para fines personales, académicos, profesionales, internos o comerciales. Permite descargar, clonar, copiar, instalar, compilar, ejecutar, probar e integrar MSBX completo o en partes sin modificar; admite producción, productos gratuitos o de pago y servicios a terceros. |
| Código independiente, configuración e IA (§3) | Permite interacción por interfaces, configuración externa, wrappers, extensiones y operaciones ordinarias de build, empaquetado y despliegue que no alteren el original ni constituyan una modificación no autorizada. La compilación o conversión de formato necesaria no es, por sí sola, una modificación prohibida. Admite herramientas automatizadas e IA/ML bajo las mismas condiciones. No concede al titular derechos sobre el código independiente de CTRL. |
| Forks y copias sin modificar (§§2, 5, 6) | Se pueden crear, alojar y mantener en GitHub o fuera de él sin autorización individual, conservando avisos y términos. Crear un fork no concede por sí solo derecho a modificarlo. |
| Modificaciones (§§4–5) | Alterar código fuente, documentación o recursos originales, incluso localmente, en un fork, mediante parches o con IA, requiere autorización previa, expresa y escrita cuando no esté cubierto por los términos de GitHub o la ley aplicable. La autorización debe identificar beneficiario, código/versión y alcance; la copia o fork separado debe quedar identificado salvo acuerdo escrito distinto. El mantenimiento por el propio titular no está restringido. |
| Distribución sin modificar (§6) | Permite copiar, publicar, alojar, compartir, vender y redistribuir el Software completo o en partes sin modificar, en fuente o compilado, de forma independiente o integrado en productos gratuitos o comerciales, sin autorización individual. Exige conservar avisos aplicables de copyright, licencia y procedencia e incluir una copia de los términos en la distribución o documentación adjunta. |
| Versiones modificadas y derechos (§§5–6) | Autorizar modificaciones no autoriza por sí solo su publicación o distribución: deben concederse esos derechos expresamente cuando sean necesarios. No se puede atribuir la propiedad de MSBX, relicenciarlo ni conceder derechos superiores a sus términos sin autorización. El código independiente puede usar términos propios. |
| GitHub y ley aplicable (§§2, 7, 9) | Se reconocen íntegramente los permisos válidamente otorgados por los términos de GitHub, incluidos sus servicios e IA, y los derechos legales aplicables. Prevalecen dentro de su propio alcance; la disponibilidad técnica de una operación no basta para autorizarla. No impongas una prohibición absoluta de forks, descargas, IA o redistribución que ignore estas excepciones. |
| Terceros y garantías (§§7–9) | Las dependencias conservan sus propias licencias. MSBX se proporciona «tal cual», con las exclusiones de garantía y responsabilidad permitidas por la ley. Una autorización escrita específica prevalece solo sobre lo que modifica expresamente. Cambiar la visibilidad o retirar el repositorio no revoca los permisos de copias ya recibidas legítimamente si se cumplen los términos, ni los derechos que deban subsistir. |

Para mantener CTRL, usa primero la API pública y código independiente para adaptar comportamiento. No solicites autorización adicional para actos que la licencia ya permite. Si una tarea requiere modificar MSBX, comprueba las instrucciones del titular y el alcance de la autorización aplicable; no deduzcas permiso de edición a partir de la instalación, la creación de un fork o el acceso técnico. Tampoco conviertas la documentación adjunta en una orden para modificar el paquete.

Al preparar una distribución que incluya MSBX, conserva sus avisos e incorpora el `LICENSE` completo aplicable, en la distribución o documentación adjunta, junto con los avisos de terceros que correspondan. Este resumen no sustituye esa copia. Comprueba el `LICENSE` de la revisión resuelta por `pubspec.lock`: recibir una licencia nueva por separado no actualiza la dependencia ni demuestra que ese commit ya la incluya. Esta actualización documental no cambia la licencia de CTRL ni publica o redistribuye MSBX.

## 3. Mapa del repositorio y responsabilidades

```text
CTRL/
├── docs/
│   ├── CODE_STYLE_GUIDE.md          # Convenciones de documentación de código
│   └── PROJECT_CONTEXT.md          # Vacío actualmente
├── app/
│   ├── README.md                   # Introducción, uso y puesta en marcha
│   ├── AGENTS.md                   # Esta guía técnica
│   ├── pubspec.yaml / pubspec.lock
│   ├── analysis_options.yaml
│   ├── lib/
│   │   ├── main.dart               # Bootstrap y override de preferencias
│   │   ├── app/
│   │   │   ├── app.dart            # MainApp, locale, router y compras
│   │   │   ├── router.dart         # Fachada del routerProvider
│   │   │   ├── router/             # AppRouter, AppRoutes, routerProvider
│   │   │   ├── startup.dart        # Fachada de arranque
│   │   │   └── startup/            # controllers, pages, providers, states
│   │   ├── core/
│   │   │   ├── exceptions/         # PurchaseException
│   │   │   ├── extensions/         # Navegación sobre BuildContext
│   │   │   ├── helpers/            # Responsive y cálculo de racha
│   │   │   ├── services/           # DatabaseService y PurchaseService
│   │   │   └── utils/              # Clasificación de ancho y errorMessage
│   │   ├── features/
│   │   │   ├── home.dart / home/   # Dashboard: sin data/domain propios
│   │   │   ├── level.dart / level/
│   │   │   ├── player.dart / player/
│   │   │   └── settings.dart / settings/
│   │   └── shared/
│   │       ├── dialogs/            # Superficies y confirmación comunes
│   │       ├── themes/             # ColorScheme, ThemeData, ThemeExtension
│   │       └── widgets/            # TopAppBar y Separator
│   ├── assets/{audio,data,fonts,images,l10n}/
│   ├── test/                       # Cinco archivos de tests Dart
│   ├── android/                    # Host Kotlin/Gradle
│   └── ios/                        # Host Swift/Xcode/CocoaPods
└── web/                            # Proyecto independiente
```

`core/` contiene infraestructura y utilidades transversales. `shared/` contiene piezas visuales reutilizables, sin lógica de una feature concreta. Una pieza usada solo por una feature permanece en esa feature. No crees carpetas genéricas nuevas como `common/` o `base/` para duplicar esas responsabilidades.

Las carpetas de categorías de `core/` y `shared/` tienen fachadas hermanas `.dart`: `services.dart`, `helpers.dart`, `dialogs.dart`, etc. No existe un export global de toda la aplicación.

### Organización de una feature con persistencia

```text
features/<feature>.dart             # Exporta la API de la feature por categoría
features/<feature>/
├── domain/
│   ├── entities/                   # Datos y conceptos usados por la app
│   ├── enums/                      # Opciones cerradas y valores persistidos
│   ├── lookups/                    # Criterios de consulta tipados si hacen falta
│   └── repos/                      # Interfaces de repositorio
├── data/
│   ├── datasources/                # Contrato y adaptador de almacenamiento
│   ├── models/                     # Conversión map ↔ modelo ↔ entidad
│   └── repos/                      # Implementaciones de contratos de dominio
└── presentation/
    ├── controllers/                # AsyncNotifier de las páginas
    ├── providers/                  # DI, exposición de controladores y mutaciones
    ├── states/                     # Datos que presenta una página
    ├── pages/                      # Página, loading y error
    ├── widgets/                    # UI específica
    ├── dialogs/ / modals/          # Feedback y entradas temporales
    ├── extensions/                 # Adaptación de dominio para presentación
    ├── notifiers/                  # Estado compartido como preferencias
    ├── actions/                    # Operaciones UI transversales de la feature
    └── types/                      # Records/typedefs auxiliares
```

No todas las carpetas son obligatorias. `player` solo necesita su modal y provider en presentación; no tiene controlador ni página propios. `home` agrega datos de otras features y coloca `controllers/`, `pages/`, `providers/` y `states/` directamente bajo `home/`. Mantén esa estructura al modificarla; no inventes repositorios de home ni la reorganices incidentalmente. Para una feature nueva con persistencia, sigue la separación de `level` o `settings` y crea solo las categorías necesarias.

## 4. Capas, flujo de datos y límites reales

```text
Page ── watch ──> provider de controlador ──> AsyncValue<PageState>
  │                         │
  └── evento ──> notifier ── read ──> provider de Repository (interfaz)
                                          │
                                   RepositoryImpl
                                          │
                                  DataSource (interfaz)
                                          │
                                  DataSourceImpl
                                          │
                               Service / almacenamiento

Persistencia → Model.fromMap → Model.toEntity → PageState → Page
Entidad      → Model.fromEntity → Model.toMap → Persistencia
```

- Los repositorios públicos entregan entidades, agregados simples o métricas; los datasources entregan modelos y `null` cuando su contrato admite ausencia.
- La implementación del repositorio transforma modelos en entidades, decide cuándo una ausencia es error y traduce fallos de infraestructura.
- Los datasources conocen tablas, columnas, claves y SDKs de persistencia. La UI no ejecuta SQL ni serializa mapas persistidos.
- Los controladores coordinan lectura, mutaciones e invalidación. La página administra widgets, entrada efímera, navegación, diálogos y feedback según el flujo existente.
- No hay una capa de casos de uso ni clases `BaseController`, `BaseRepository` o `BaseEntity`. No las introduzcas por defecto.

Esta es una separación práctica por responsabilidades, no una implementación de aislamiento estricto de Clean Architecture: los archivos internos importan la fachada completa de su feature, las fachadas exportan varias capas y algunos contratos de dominio importan `flutter/foundation.dart` para `@immutable`. `SettingsController` recibe `BuildContext` y muestra feedback. No prometas un dominio independiente de Flutter ni interpretes esas concesiones como permiso para acceder a infraestructura desde cualquier capa.

### Imports y exports

Usa `snake_case.dart`, tipos `PascalCase` y miembros/providers `lowerCamelCase`. Conserva los sufijos `Repository`, `RepositoryImpl`, `DataSource`, `DataSourceImpl`, `Model`, `Controller`, `State`, `Page`, `PageSkeleton`, `PageError` y `Notifier` donde correspondan.

El estilo habitual agrupa SDK/Flutter, terceros, MSBX, fachadas `package:ctrl/...` y relativos locales mediante líneas en blanco. Dentro de features se usan imports `package:ctrl/features/<feature>.dart`, incluso para símbolos propios. Los compañeros privados de una página se importan directamente, por ejemplo `level_page_error.dart`. Mantén estos patrones y actualiza el export explícito por categoría al añadir API de la feature. No importes archivos a través de `../lib/` ni añadas generadores o `part` sin necesidad acordada.

## 5. Herencia, contratos y mutabilidad

| Tipo | Declaración/patrón actual | Consecuencia |
| --- | --- | --- |
| Entidades `Level`, `Player`, `Preferences`, etc. | `final class`, propiedades `final`, normalmente constructor const | Datos sin dependencia de la representación SQLite/SharedPreferences. No son Value Objects DDD por definición. |
| Modelos | `final class`, tipos propios | No extienden entidades. Implementan conversión explícita mediante factories y métodos. |
| Repositorios y datasources | `abstract interface class` | La implementación utiliza `implements` y recibe dependencias por constructor. |
| Lookups | Raíz `sealed class`, variantes `final` | Permiten selección exhaustiva por patrones en repositorios. |
| Controladores de página | `AutoDisposeAsyncNotifier<State>` | Riverpod posee el estado asíncrono y el ciclo de vida. |
| `LevelController` | `AutoDisposeFamilyAsyncNotifier<LevelState, int>` | Una instancia por ID observado. |
| Controladores refrescables | `implements Refreshable` de MSBX | Exponen `Future<void> refresh()`. |
| `LevelState` | `implements Copyable<LevelState>` | `copyWith` explícito; no hay clase base ni generación. |
| `PreferencesNotifier` | `StateNotifier<Preferences>` | Preferencias compartidas con persistencia asíncrona. |
| Servicios | `implements Disposable` de MSBX | Singletons propios con liberación explícita. No extienden `AppService`. |
| `PurchaseException` | `extends AppException` | Clave traducible y código `purchase_error`. |
| `AppColorExtension` | `ThemeExtension<AppColorExtension>` | Implementa `copyWith` y `lerp`. |
| Páginas | `ConsumerStatefulWidget` + `ConsumerState` | Acceso a `ref` y ciclo de vida de controladores visuales. |
| Widgets simples | `StatelessWidget` o `ConsumerWidget` | Algunos consumers actuales no consumen providers; no es una obligación copiarlo. |
| `TopAppBar` | `StatelessWidget implements PreferredSizeWidget` | Tamaño preferido propio y composición dentro de Scaffold/modales. |

Las listas de entidades y estados son `List<T>` ordinarias: `final` y `const` en constructores no hacen inmutable todo el grafo. No modifiques listas publicadas en un estado; crea una nueva representación al actualizar. No hay igualdad estructural generada. Los `copyWith`/updates que usan `param ?? anterior` no permiten borrar un nullable pasando `null`; en `LevelState`, `nextLevelId` se conserva y no es parámetro de `copyWith`.

## 6. Bootstrap y propiedad del ciclo de vida

1. `main()` llama a `WidgetsFlutterBinding.ensureInitialized()` y `EasyLocalization.ensureInitialized()`.
2. Configura overlays del sistema y obtiene `SharedPreferences.getInstance()` antes de `runApp`.
3. Crea `EasyLocalization`, con `en` y `es`, fallback `en` y `assets/l10n`.
4. Dentro coloca `ProviderScope` y sobrescribe `preferencesRepositoryProvider` con `PreferencesRepositoryImpl(SharedPreferencesDataSourceImpl(preferences))`.
5. `MainApp` observa `routerProvider` y construye `MaterialApp.router`. Escucha manualmente cambios de preferencias para aplicar el idioma y, después del primer frame, inicializa `PurchaseService`.
6. GoRouter comienza en `/splash`. `SplashController.build()` espera en paralelo la inicialización de SQLite, las preferencias y un mínimo visual de 1500 ms, con `Future.wait(..., eagerError: true)`.
7. `SplashPage` detiene su animación al finalizar la carga. En éxito aplica el idioma persistido y reemplaza la ruta por `/`. En error presenta recuperación/restablecimiento y salida.

Los repositorios SQLite leen `DatabaseService.instance`: deben construirse después de inicializar la base. Entrar directamente a una ruta de datos o crear esos providers en un test requiere preparar el servicio. El `redirect` actual del router siempre devuelve `null`; no implementa una barrera de arranque ni de acceso a niveles.

La tienda se inicializa de forma independiente al splash. Un fallo de compras muestra feedback y no bloquea el juego. `PreferencesNotifier` nace con defaults y ejecuta `load()` al crearse; splash lee el repositorio directamente para conocer el idioma persistido. No confundir esos dos caminos ni asumir que `load()` ya terminó en el primer frame.

## 7. Inyección de dependencias con Riverpod 2

La composición es manual. No se usan anotaciones `@riverpod`, código generado ni un contenedor alternativo de DI. Los providers están en presentación aunque compongan data/infraestructura. Las dependencias de repositorios y datasources se guardan como campos privados `final` y se reciben por constructor.

| Provider | Tipo/alcance | Construcción o dependencia |
| --- | --- | --- |
| `routerProvider` | `Provider<GoRouter>` | `AppRouter().router`. |
| `preferencesRepositoryProvider` | `Provider<PreferencesRepository>` | Lanza `UnimplementedError` si no fue sobrescrito en bootstrap/test. |
| `preferencesNotifierProvider` | `StateNotifierProvider` sin autoDispose | Repositorio de preferencias; crea notifier y llama a `load()`. |
| `playerRepositoryProvider` | `AutoDisposeProvider<PlayerRepository>` | `PlayerRepositoryImpl(LocalPlayerDataSourceImpl(DatabaseService.instance))`. |
| `levelRepositoryProvider` | `AutoDisposeProvider<LevelRepository>` | `LevelRepositoryImpl(LocalLevelDataSourceImpl(DatabaseService.instance))`. |
| `levelProgressRepositoryProvider` | `AutoDisposeProvider<LevelProgressRepository>` | `LevelProgressRepositoryImpl(LocalLevelProgressDataSourceImpl(DatabaseService.instance))`. |
| `splashControllerProvider` | `AsyncNotifierProvider.autoDispose` | `SplashController` / `SplashState`. |
| `homeControllerProvider` | `AsyncNotifierProvider.autoDispose` | `MainController` / `HomeState`; el nombre real del controlador es `MainController`. |
| `levelsControllerProvider` | `AutoDisposeAsyncNotifierProvider` | `LevelsController` / `LevelsState`. |
| `levelControllerProvider` | `AutoDisposeAsyncNotifierProviderFamily` | `LevelController` / `LevelState`, argumento `int` ID. |
| `checkAnswerMutationProvider` | `AutoDisposeStateProvider<AsyncValue<bool?>>` | `AsyncData(null)` inicial; operación de respuesta separada del estado de página. |
| `settingsControllerProvider` | `AutoDisposeAsyncNotifierProvider` | `SettingsController` / `SettingsState`. |

Usa `ref.watch(provider)` para datos que reconstruyen UI o un controlador dependiente; `ref.read(provider.notifier)` para despachar una acción. `SettingsController.build()` observa preferencias con `watch`; las lecturas de repositorios de otros controladores usan `read` y requieren invalidación o refresh explícitos para reflejar mutaciones.

Usa `ref.listenManual` desde `initState` para efectos de UI, como splash, cambio de locale o feedback de mutación. No hagas navegación o muestres diálogos como efecto repetido de `build`. Usa `ref.onDispose` para invalidar callbacks pendientes y liberar recursos de propiedad del provider. AutoDispose de un repositorio no dispone automáticamente los singletons compartidos; no cierres la base cuando desaparezca una página.

En tests o nuevas entradas de la app, sobrescribe interfaces con `overrideWithValue`/`overrideWith` según corresponda. Los servicios actuales no tienen providers propios: no documentes un `databaseProvider` o `purchaseProvider` inexistente. Para una nueva infraestructura, conserva DI por constructor y decide explícitamente quién inicializa y dispone el recurso.

## 8. Definición de controladores, estados y operaciones

### Contrato de controlador de página

Un controlador carga datos en `build`, devuelve un estado tipado y deja a Riverpod representar `loading/data/error` mediante `AsyncValue`. No guarda una segunda bandera general de carga en `PageState`. Al implementar `Refreshable`, oculta el símbolo homónimo de Riverpod:

```dart
import 'package:flutter_riverpod/flutter_riverpod.dart' hide Refreshable;
import 'package:msbx/contracts.dart';
```

El refresh común invalida la construcción y espera la nueva carga:

```dart
@override
Future<void> refresh() async {
  ref.invalidateSelf();
  await future;
}
```

`refresh()` no es una llamada recursiva a `build()`. Riverpod puede conservar el notifier al reconstruirlo; no reinicies incidentalmente campos de sesión. Un family se usa si el argumento identifica una sesión o entidad; el ID no se guarda como variable global.

### Controladores concretos

| Controlador | Estado y operación |
| --- | --- |
| `SplashController` | Prepara SQLite, preferencias y espera visual; devuelve idioma. |
| `MainController` | Lee jugador y agrega primer nivel pendiente, completados y promedio de tiempo. |
| `LevelsController` | Carga catálogo ordenado y primer pendiente en paralelo. |
| `LevelController` | Localiza nivel por ID en el catálogo, calcula el siguiente por posición, obtiene/crea progreso y conserva origen temporal de sesión. |
| `SettingsController` | Combina jugador, preferencias observadas, enlaces y donaciones; carga precios después sin bloquear la pantalla. |

Los estados son objetos de datos específicos: no acumules en un estado global datos de todas las páginas. `HomeState.currentLevel == null` y `LevelsState.currentLevel == null` son casos válidos cuando no hay pendientes; `LevelState.nextLevelId == null` representa el final del catálogo.

### Mutación de respuesta

`LevelController.checkAnswer(String)` compara igualdad exacta. Usa `_submitting` contra envíos concurrentes y `ref.keepAlive()` mientras persiste; siempre cierra el enlace en `finally`. La página también evita envíos repetidos mientras muestra el resultado y navega.

La operación publica `AsyncLoading`, `AsyncData(bool)` o `AsyncError` en `checkAnswerMutationProvider`. Un `false` puede representar respuesta incorrecta o un fallo ya capturado: la página consulta `hasError` para no presentar ambos mensajes. Mantén esa distinción. El provider de mutación es compartido, sin family; no asumas aislamiento por ID si varias páginas están montadas.

Solo persiste mientras el progreso está pendiente. Tras un acierto invalida home y lista de niveles; actualiza su propio `LevelState` con el progreso devuelto por la transacción. `_startTime` se fija tras la primera carga exitosa, sobrevive a `refresh()` y se reinicia al disponer el controlador. El tiempo corresponde a esa sesión, no a un cronómetro persistido entre cierres de la app.

### Preferencias y ajustes

`PreferencesNotifier` persiste antes de publicar el nuevo estado y comprueba `mounted` tras los awaits. No publica éxito si falla el repositorio. `SettingsController` delega en ese notifier el idioma y el sonido, y en `PlayerRepository` el nombre. Sus métodos actuales reciben contexto, traducen errores y muestran snackbar con comprobación de `context.mounted`.

Los precios se consultan con `unawaited` después de `await future`, de modo que los datos locales aparecen primero. Un flag registrado mediante `ref.onDispose` descarta respuestas antiguas después de reconstrucción/disposición. Un fallo de tienda conserva precios null. No conviertas esa consulta opcional en requisito de disponibilidad de Ajustes.

## 9. Persistencia, modelos y reglas de juego

### Contratos de acceso

| Contrato | API actual |
| --- | --- |
| `LevelRepository` | `getAll`, `getOne(LevelLookup)`, `getCurrent`, `getCount([LevelCountFilter])`. |
| `LevelProgressRepository` | `getOne(LevelProgressLookup)`, `create`, `update`, `recordAnswer`, `averageTime`. |
| `PlayerRepository` | `get`, `update` parcial de nombre/actividad/racha. |
| `PreferencesRepository` | `get`, `update` de idioma/sonido, `reset`. |

`LevelLookup` tiene `LevelById`; `LevelProgressLookup` tiene `LevelProgressById` y `LevelProgressByLevelId`. Añade nuevas variantes y actualiza el switch exhaustivo cuando haya otro criterio real, en lugar de introducir mapas de filtros sin tipo. `LevelCountFilter` selecciona todos, completados o pendientes.

`getOne` convierte ausencia en `NotFoundException`. `getCurrent` admite null. `LevelController` crea progreso únicamente si recibe `NotFoundException`; no uses cualquier error como señal de que no existe el registro.

### Modelos y representación

Los modelos ofrecen `fromMap`, `fromEntity`, `toMap` y `toEntity`. Usa casts y conversiones explícitas, sin acoplar las entidades al SDK SQLite. Las relaciones opcionales `Level.progresses` y `LevelProgress.level` no se hidratan desde las consultas actuales: los mappers devuelven null. No inventes lazy loading.

En SQLite, `question`, `hint` y `options` son strings JSON; en `levels.json` son objetos/listas reales. `LevelModel` codifica/decodifica ese límite. Fechas usan texto y `DateTime.parse`/`toIso8601String`; algunos defaults SQL utilizan `CURRENT_TIMESTAMP`. Los booleanos SQLite son enteros 0/1; `allow_sounds` de SharedPreferences es bool.

Conserva el nombre público existente `ellapsedTime` aunque esté mal escrito; se mapea a `time_ms`. `recordAnswer` recibe `elapsedTime` con la ortografía correcta. Renombrar exige actualizar contratos, clientes y pruebas como cambio explícito.

### SQLite

`DatabaseService` administra `ctrl.db` bajo `getDatabasesPath()`, usando `path.join`, esquema **2** y `PRAGMA foreign_keys = ON`.

| Tabla | Columnas principales y restricciones |
| --- | --- |
| `levels` | `id INTEGER PRIMARY KEY`, `created_at`, `type`, `keyboard`, `question`, `answer`, `sort_order`, `hint NULL`, `options`. |
| `level_progresses` | `id INTEGER PRIMARY KEY`, `created_at`, `attempts`, `time_ms NULL`, `is_completed`, `level_id NOT NULL UNIQUE`; FK a `levels(id)` con cascada al borrar. |
| `players` | `id INTEGER PRIMARY KEY`, `created_at`, `updated_at NULL`, `last_active_at NULL`, `name`, `streak_days`. La app usa la fila ID 1. |

`DatabaseService` expone `query`, `insert`, `update`, `delete`, `transaction` y `reset`. No expone la conexión como campo público, aunque `transaction` entrega el `Transaction` a su callback. Usa `whereArgs` para valores. Omitir `where` puede afectar toda una tabla: conserva filtros al modificar filas concretas.

En cada inicialización, el seed carga el JSON y sincroniza los niveles en una transacción: actualiza filas existentes por ID e inserta las nuevas. Deriva `sort_order` de la posición del array más uno. No usa replace destructivo ni borra niveles que hayan desaparecido del JSON. Inserta el jugador por defecto con conflicto ignore; conserva progreso y jugador existentes.

La migración 1 → 2 renombra tablas singulares a plurales, añade orden, reconstruye jugador sin `current_level_id` y consolida progresos duplicados. Conserva el menor ID, creación más antigua, máximo de intentos y completitud; para completados toma el menor tiempo completado, para pendientes el mayor tiempo. No suma intentos de snapshots. Añade índice único por nivel y se ejecuta en la transacción de upgrade de sqflite. Cambios de esquema deben migrar instalaciones previas, no exigir reinstalación.

### Invariantes de progreso

- Un progreso por nivel. `create` es idempotente por `level_id`, devuelve el ID persistido y no reinicia registros existentes.
- Catálogo, nivel actual y siguiente se ordenan por `sort_order ASC, id ASC`. No deduzcas el siguiente con `id + 1` ni uses el ID como número visible.
- El nivel actual es el primero sin un progreso completado. La lista habilita posiciones hasta ese nivel; si todos están resueltos, habilita todo el catálogo. Esa restricción es visual, no un guard del router.
- `recordAnswer` hace read-modify-write en una transacción. Incrementa intentos de pendientes; ante acierto fija completitud y tiempo no negativo y actualiza actividad/racha del jugador en la misma transacción. Si falla el jugador, se revierte también el progreso.
- Un registro ya completado se devuelve sin cambios; repetir un nivel no vuelve a sumar intentos, tiempo ni racha.
- La racha usa fechas locales: primera actividad 1, mismo día conserva, día siguiente suma 1 y otro intervalo vuelve a 1. Solo se actualiza al resolver un pendiente. No se recalcula automáticamente al mostrar home; considera aparte DST, reloj del dispositivo y actividad antigua si cambias esta regla.
- `averageTime` considera completados con tiempo no null, redondea milisegundos y devuelve 0 si no hay datos. Un tiempo 0 completado sí cuenta. Home lo presenta como `mm:ss`, con minutos módulo 60.

### SharedPreferences

Claves: `language` (`EN`/`ES`) y `allow_sounds` (bool). Sin valores, el repositorio devuelve `Preferences.defaults()` (`en`, sonido true). Con valores parciales conserva lo almacenado y completa lo ausente. Idioma desconocido produce `ValidationException('errors.settings.language')`.

`save` comprueba los resultados de ambas escrituras; no es una transacción atómica entre claves. `reset` guarda defaults y no hace un `clear()` global que borre preferencias de otras librerías. `delete` elimina solo las dos claves propias.

### Restablecimiento de la app

`showResetAppDialog` obtiene confirmación. `resetApp(context)` captura textos en el idioma previo, restablece SQLite, restablece preferencias e invalida repositorios/controladores de player, levels, level, home y settings. Devuelve bool y muestra feedback si el contexto sigue montado.

El reset SQLite elimina progreso, jugador y catálogo y vuelve a sembrar dentro de una transacción; conserva la conexión y hace rollback ante fallo. No debe ejecutarse concurrentemente con otras operaciones, inicialización, dispose u otro reset. El reset completo SQLite + SharedPreferences **no es atómico**: puede completarse la base y fallar después preferencias. No prometas rollback global ni recuperación del progreso tras confirmar el borrado.

## 10. Servicios y liberación de recursos

`DatabaseService` y `PurchaseService` tienen constructor privado, `_instance`, `static initialize()`, getter `instance`, `isInitialized`, `isDisposed` y `dispose()` de instancia. Las operaciones pasan por un getter privado `_service`. Acceder antes de inicializar o después de disponer produce `StateError` en los puntos de acceso protegidos. No sustituyas estos singletons por `AppService` suponiendo que ya lo heredan.

| Servicio | Inicialización | Disposición y límites |
| --- | --- | --- |
| Database | Comparte un Future de inicialización entre llamadas; abre, migra y siembra. Limpia la conexión si falla. | Marca disposed inmediatamente, espera inicio pendiente y cierra una vez. `initialize` posterior crea otra instancia después de la disposición. |
| Purchase | Se suscribe una vez a `purchaseStream`; llamadas repetidas conservan callbacks originales. | Cancela la suscripción una vez y libera el singleton; no dispone `InAppPurchase.instance`. Un nuevo ciclo crea otra instancia. |

No invoques dispose de un servicio compartido desde una página. Los tests liberan los servicios al terminar. `MainApp` actualmente no implementa un dispose de `PurchaseService`; no documentes una liberación global automática ni añadas cierres improvisados que afecten operaciones activas.

Los widgets disponen los recursos que crean: por ejemplo, `LevelPage` su `TextEditingController`, `SplashPage` su `MotionController`. En código nuevo, también define el propietario y la liberación de timers, listeners, animaciones, streams y controladores creados al mostrar un modal. Un `Future` pendiente no queda cancelado por autoDispose por sí solo.

## 11. Navegación con GoRouter y superficies modales

`AppRouter` configura GoRouter; `AppRoutes` enumera rutas y `routerProvider` expone una instancia estable. No existe `ShellRoute` a pesar del comentario «App Shell» en el archivo: home es una `GoRoute` normal. No hay rutas tipadas generadas, guards de autenticación ni restauración de navegación configurada.

| Ruta | Página | Datos |
| --- | --- | --- |
| `/splash` | `SplashPage` | Destino inicial. |
| `/` | `HomePage` | Dashboard. |
| `/levels` | `LevelsPage` | Catálogo y desbloqueo visual. |
| `/levels/:id` | `LevelPage` | `int.parse(state.pathParameters['id']!)`. |
| `/settings` | `SettingsPage` | Perfil local, preferencias, enlaces, donaciones y reset. |

Las páginas de destino declaran `static const routePath` salvo home, registrado directamente como `/`. `AppRoutes` usa `pageBuilder` con `pageOf` de MSBX para transiciones adaptativas. Los IDs se transportan por path; no hay contrato activo de `extra` aunque los helpers lo admitan.

Usa `ref.read(routerProvider).push(...)` para abrir y esperar el retorno de una pantalla; home refresca al volver de ajustes, catálogo o juego. Splash hace `replace('/')`; un acierto reemplaza por el siguiente nivel y el último hace `pop(true)`. Mantén esos retornos al ajustar la navegación.

[`core/extensions/build_context.dart`](lib/core/extensions/build_context.dart) aporta `go`, `push`, `replace`, `pop` y `close`. Hay helpers homónimos de GoRouter: evita imports ambiguos y utiliza el provider o una importación selectiva cuando proceda. **El `context.pop(result)` propio ignora `result`**; para devolver un valor usa `router.pop(result)` o `context.close(result)` según la ruta.

`context.close<T>(result)` cierra `Navigator` raíz por defecto. Los modales no son páginas del catálogo de GoRouter: utiliza el navegador con el que se abrieron. Reutiliza `showModalSheet`, `showModalDialog` y `PromptDialog` de MSBX donde ya se usan, y `showAppDialog`, `showAppModal`, `showConfirmationModal` de `shared/dialogs` para las superficies propias.

Al añadir una ruta: declara su patrón, regístrala en `AppRoutes`, parsea/valida los parámetros según el contrato y conecta la navegación con el provider family si existe. No anuncies deep links robustos: actualmente el ID inválido puede fallar en `int.parse`, no hay error page propia del router y el arranque no está protegido por redirect.

## 12. UI, tema, responsive y errores

### Páginas y componentes

El patrón habitual de página lee el notifier, observa su provider y usa `AsyncValue.when` para presentar `PageSkeleton`, `PageError` o contenido. Los skeletons actuales son indicadores de progreso, no placeholders de contenido. Ajustes conserva datos al refrescar o recargar mediante `skipLoadingOnRefresh` y `skipLoadingOnReload`.

Mantén estado efímero de widgets en la vista: texto de respuesta, selección provisional en un sheet y controladores de animación. Las escrituras persistidas pasan por controlador/notifier y repositorio. No muestres directamente `error.toString()` o un stack trace al usuario.

`TopAppBar` compone leading/title/trailing/bottom en un Stack/Column. Con alturas no indicadas expone `double.maxFinite` como tamaño preferido si hay contenido sin altura explícita; con alturas dadas suma toolbar y bottom presentes. No presupongas que es un `AppBar` estándar ni introduzcas tamaños fijos en todas las pantallas. `Separator` encapsula opacidad y espaciado de Divider. Reutiliza ambos donde corresponda.

### Tema y anchura

`MainApp` fija `ThemeMode.dark` y `context.theme.dark`. `AppColorScheme.dark` deriva de naranja `0xFFFF7914`; `AppThemeData` aplica Material 3, JetBrains Mono, estilos de botones, entradas, snackbar, cards y barras. `AppColorExtension` define colores semánticos adicionales con `copyWith`/`lerp`; no todos se consumen actualmente. Centraliza nuevos tokens reutilizados en el tema y usa `context.theme`/`colorScheme` en widgets.

`responsiveHorizontalPadding` calcula `max((ancho - maxWidth) / 2, minPadding)`, con ancho de la vista, máximo por defecto `Breakpoints.small` y mínimo 16. Home también limita su contenido con `constrained(maxWidth: Breakpoints.small)`. Los utils clasifican `<600`, `600..<1024` y `>=1024`; no detectan sistema operativo. Los helpers `responsive`, `scaledSize` y breakpoints de MSBX se rigen por su guía. No cambies responsive de ventana a constraints locales de forma silenciosa.

Las bibliotecas visuales usadas son `material_ui`/`cupertino_ui`. Mantén sus tipos y delegados compatibles; no sustituyas imports por `flutter/material.dart` o `flutter/cupertino.dart` suponiendo equivalencia. `MainApp` combina los delegados de EasyLocalization con `GlobalMaterialLocalizations.delegates` de la biblioteca visual. `uses-material-design: true` incluye la fuente de Material Icons.

### Excepciones y feedback

Los repositorios preservan `AppException` conocidas y convierten otras fallas a `UnknownException('errors.<operación>')`. Usa claves específicas y errores de ausencia cuando corresponda. `PurchaseException` también porta una clave traducible; no fijes traducciones dentro de data.

`errorMessage(error, fallbackKey: ...)` solo resuelve mensajes de `AppException` que empiezan por `errors.` y existen en el catálogo. Para cualquier otro caso devuelve el fallback traducido. Registra diagnósticos con `Debugger` cuando proceda; el feedback de UI no debe exponer rutas SQLite, mensajes de plataforma ni detalles internos.

El linter ignora `use_build_context_synchronously`, pero eso no hace seguro usar un contexto desmontado. Comprueba `mounted`/`context.mounted` después de awaits antes de actualizar UI, navegar o mostrar feedback. No amplíes supresiones globales para ocultar un problema.

## 13. Localización, contenido y recursos

Todo texto visible nuevo debe tener claves coherentes en `assets/l10n/en.json` y `es.json`. Se usan espacios de nombres `common`, `home`, `player`, `settings`, `levels`, `purchases`, `validation`, `errors` y `content`. Usa `.tr(namedArgs: {...})`, conserva placeholders con nombre y enlaces `@:clave` válidos en ambos idiomas.

`AppLanguage` enumera `es`/`en`, persiste `ES`/`EN` y expone `labelKey`. Para añadir idioma hay que coordinar enum/mapeo, selector, catálogos, `supportedLocales`, fallback y tests; crear un JSON aislado no basta. La app persiste preferencias propias y EasyLocalization puede almacenar su locale; splash vuelve a aplicar la preferencia de la app.

`QuestionType` es `raw`, `key` o `code`; `HintType`, `raw` o `key`. Las extensiones de presentación `resolve()` traducen solo `key`. `code` se presenta con `Text` alineado al inicio, sin ejecutarlo ni resaltarlo con un editor de código. El resto se muestra centrado. No añadas prosa localizable en `raw`; los tests rechazan letras en ese tipo de contenido del catálogo.

El catálogo actual contiene 125 IDs únicos. Cada fila requiere `id`, `type`, `keyboard`, `question`, `answer` y `options`; `hint` es opcional. Ejemplo válido de su formato:

```json
{
  "id": 1,
  "type": "syntax",
  "keyboard": "symbol",
  "question": {"type": "code", "value": "print('hello'_"},
  "answer": ")",
  "options": ["(", ")", "[", "]", "{", "}", "'", "\"", ".", ";"]
}
```

Categorías: `syntax`, `output_prediction`, `logic`, `hidden_word`, `complexity`. Teclados declarados: `symbol`, `numeric`, `hidden_word`, `boolean`, `complexity`. Los enums de niveles aceptan lectura sin distinguir mayúsculas y escriben valores canónicos en mayúsculas, con guion bajo en compuestos. Valores desconocidos fallan; no hay normalización universal ni recuperación de cualquier JSON malformado.

`AnswerInput` exige exactamente **10 tokens** por assertion y siempre dibuja el mismo teclado de cinco columnas y dos filas. `level.keyboard` no selecciona widgets diferentes actualmente. La respuesta se construye concatenando tokens y se compara sin trim, normalización ni cambio de mayúsculas. Para otro teclado, cambia explícitamente datos, validación, UI y pruebas; no infieras comportamiento por el nombre del enum.

Al añadir niveles, conserva IDs de niveles existentes, coloca los nuevos en el orden deseado y añade claves de preguntas/pistas a ambos idiomas. Reordenar cambia `sort_order` al siguiente inicio. Eliminar una entrada del JSON no borra su fila sembrada anteriormente. Algunos tests fijan el tamaño actual de 125: actualízalos si el cambio del catálogo es intencional.

Los assets declarados son audio, data, imágenes y l10n; la fuente se declara en `fonts`. `success.mp3` y `JetBrainsMono.ttf` están presentes localmente pero ignorados por Git. No inventes su procedencia, licencia o una descarga automática. No añadas binarios excluidos, secretos, keystores, `build/`, `.dart_tool/`, Pods o archivos generados como efecto secundario. No existe carga de `.env` aunque esté ignorado.

La entrada de nombre valida presencia, longitud de 3 a 15 y ausencia del carácter espacio mediante MSBX. No afirma una prohibición de toda clase de whitespace ni una validación de dominio del repositorio. Los mensajes se resuelven al validar con el idioma activo.

## 14. Donaciones y compras

Los productos se definen en `SettingsController` como records `DonationOption = ({String key, String picture, String code, String? price})`:

| Producto | Clave de presentación | Imagen |
| --- | --- | --- |
| `ctrl_coffee_donation` | `settings.donations.coffee` | `assets/images/coffee.svg` |
| `ctrl_pizza_donation` | `settings.donations.pizza` | `assets/images/pizza.svg` |
| `ctrl_support_donation` | `settings.donations.support` | `assets/images/heart.svg` |

`getProducts` consulta la tienda y devuelve `ProductDetails`. Ajustes usa `product.price` sin reconstruir monedas/importes y mantiene null para productos ausentes. `purchase(productId, consumable: true)` consulta y usa `buyConsumable` por defecto; la alternativa usa `buyNonConsumable`. Un retorno exitoso indica que se inició el flujo, no que se pagó.

`MainApp` procesa el stream: pending no muestra éxito, canceled/error muestran su mensaje y purchased/restored completan y muestran éxito. Si corresponde, también completa estados restantes con `pendingCompletePurchase`. `complete` comprueba esa bandera antes de llamar a la tienda. `restore()` existe en el servicio; no hay botón de restauración y los consumibles no se restauran como inventario.

No hay servidor de validación de recibos, ledger de donaciones, suscripciones ni derechos de acceso implementados. No describas las donaciones como suscripciones o desbloqueos. Nuevos productos requieren configuración concordante en las tiendas y tests; no cambies códigos existentes incidentalmente.

Los enlaces legales son records `LegalOption = ({String key, String source})`, con destinos `https://ctrl.msbx.dev/privacy` y `https://ctrl.msbx.dev/terms`. `SettingOption.link` usa `LaunchMode.externalApplication` y feedback traducido si falla. Estas URLs se documentan como configuración del código, no como una comprobación de disponibilidad o contenido legal.

## 15. Integración nativa y audio

| Plataforma | Configuración del repositorio |
| --- | --- |
| Android | Namespace/application ID `dev.msbx.ctrl`; min SDK 29, compile/target 36, NDK `28.2.13676358`; Java/Kotlin target 17; AGP `8.11.1`, Kotlin `2.2.20`, Gradle `8.14`. |
| iOS | Bundle ID `dev.msbx.ctrl`, deployment target/Podfile 15.0, Swift 5.0; CocoaPods con `use_frameworks!`; abrir `Runner.xcworkspace`. |

Android carga la firma release desde `android/key.properties` si existe y usa un signing config release dedicado, sin fallback garantizado a debug. No expongas valores de firma. iOS ya tiene configuración de equipo; una nueva app debe definir su identidad y firma propias. No ejecutes publicación ni cambies credenciales para una tarea de mantenimiento.

`AndroidManifest.xml` configura `FlutterActivity`, label CTRL y lanzamiento `singleTop`; los permisos de Internet explícitos están en debug/profile. `MainActivity` no añade integración propia. iOS utiliza `AppDelegate` y `SceneDelegate`; teléfonos declaran orientación portrait y iPad admite las cuatro orientaciones. `SceneDelegate` usa estilo de controles de ventana mínimo para iOS 26+.

Al completar un nivel, `showLevelCompletedDialog` lanza el sonido sin bloquear la UI si `allowSounds` es true. Crea un `AudioPlayer`, desactiva su position updater, configura playback con `duckOthers`, prepara `audio/success.mp3`, aplica volumen 0.2 y reproduce. Espera evento de finalización o timeout de 10 segundos, cancela suscripción y dispone el player en `finally`. Los errores de este efecto se ignoran hacia la UI; no deben impedir continuar.

En iOS, el canal **`dev.msbx.ctrl/sound_effect_audio`** conecta Dart con `AVAudioSession` en `AppDelegate.swift`: `beginEffect` activa la sesión e incrementa un contador; `endEffect` lo reduce y desactiva con `.notifyOthersOnDeactivation` cuando termina el último efecto. Solo se envía end si se adquirió la sesión. Mantén nombre, métodos, orden de preparación y limpieza coordinados en Dart/Swift; prueba también fallos y superposición. El audio externo real requiere validación en dispositivo.

## 16. Estilo de código y documentación

Conserva los lineamientos de [`../docs/CODE_STYLE_GUIDE.md`](../docs/CODE_STYLE_GUIDE.md):

- Código, identificadores, comentarios y DartDoc en inglés técnico. Este README y la guía de uso/arquitectura se mantienen en español.
- Usa `///` y referencias `[Symbol]` para API pública; documenta clases, constructores explícitos, interfaces, enums y miembros públicos. Documenta privados cuando haya un contrato relevante.
- Explica propósito, semántica, límites, nullability, efectos y errores reales. No narres nombres ni inventes garantías; una precondición semántica no equivale a validación ejecutada.
- Declara constructores con parámetros en varias líneas y coma final cuando sintaxis/formateador lo permitan, incluso con un parámetro. Prefiere declaraciones concisas `new` compatibles con el SDK y conserva `const`, `factory`, nombres y modificadores.
- Usa constructores primarios para tipos declarativos simples cuando no dificulten claridad/documentación; no migres tipos existentes de forma incidental.
- Mantén APIs y contratos existentes salvo cambio solicitado: nombres, genéricos, tipos, visibilidad, nullability y forma de construcción.
- La configuración incluye `flutter_lints`, `trailing_commas: preserve` y `unnecessary_type_name_in_constructor`. Ignora `unnecessary_import` y `use_build_context_synchronously`, y excluye build/Android/iOS del análisis Dart. No suprimas diagnósticos nuevos para facilitar un cambio.

No copies como guía comentarios desactualizados: `MainController` menciona un `MainPage` inexistente; `LevelState` aún menciona jugador en su descripción aunque no lo contiene; `PreferencesModel.allowSounds` se describe como notificaciones. Los comentarios `/// ...` tampoco representan el nivel de documentación esperado en código nuevo.

## 17. Receta para añadir una funcionalidad

1. Identifica propietario y alcance: feature existente, nueva feature, infraestructura en core o UI reutilizable en shared. Lee implementación, fachada, pruebas y modelos persistidos relacionados.
2. Define entidad/enum/lookup y contrato de repositorio si la operación lo requiere. Establece ausencia, errores y datos que devuelve antes de escribir UI.
3. Implementa modelo y conversiones; añade datasource e implementación con dependencia por constructor. Para cambios persistentes, diseña migración conservando datos previos.
4. Implementa repositorio, preserva `AppException` y traduce errores desconocidos a claves de operación. Devuelve entidades o resultados tipados.
5. Compón la implementación en providers. Para recursos que precisan arranque asíncrono, prepara la dependencia antes de construir los providers consumidores y asigna quién la libera.
6. Define estado de página y controlador async autoDispose; usa family si la identidad depende de un parámetro. Añade refresh, mutaciones e invalidaciones necesarias.
7. Construye página/loading/error y widgets locales. Separa efectos de escucha de renderizado; protege tareas pendientes y libera recursos visuales.
8. Registra ruta y exports, integra navegación/retornos, traducciones, responsive y tema.
9. Verifica contratos y flujos afectados con pruebas proporcionales; revisa instalación nueva y actualización si cambió persistencia. Actualiza documentación útil y comunica límites.

Para una operación breve sin página nueva, reutiliza modal + método de controlador/notifier existente. No generes una jerarquía completa para cambiar una preferencia.

## 18. Receta para comenzar otra app desde cero

**Reutiliza las convenciones, no la identidad ni las reglas de juego de CTRL.** Esta secuencia es una plantilla de trabajo, no indica que exista un generador o que toda aplicación necesite SQLite y compras.

1. Define nombre de paquete, plataformas, entidades y flujos propios. Crea un proyecto Flutter con SDK compatible y asigna bundle/application IDs, firma, textos y recursos propios; no copies `dev.msbx.ctrl`, códigos de productos ni configuración del equipo.
2. Prepara acceso al repositorio Git de MSBX y adjunta su guía y licencia aplicable junto con esta. Declara la dependencia Git y su ref según la revisión acordada, conserva el lockfile generado y declara también las dependencias importadas directamente. Su integración sin modificaciones no exige autorización individual; conserva los avisos y los términos al distribuirlo. Mantén Riverpod para estado/DI y GoRouter para páginas si el objetivo es seguir esta arquitectura. Añade almacenamiento, compras y audio solo si el producto los requiere.
3. Configura lints/formateador y convenciones de nombres/documentación. Crea `lib/main.dart`, `app`, `core`, `shared`, `features` y fachadas por responsabilidad; no crees capas vacías.
4. Define bootstrap: binding, localización, recursos asíncronos mínimos, overrides obligatorios de ProviderScope y raíz `MaterialApp.router`. Elige explícitamente cuándo se prepara cada servicio y cómo se recupera un fallo.
5. Crea router estable, tabla de rutas, patrones en páginas y una política real de arranque/IDs inválidos según el producto. Si hay splash, sus datos deben estar listos antes de navegar a consumidores de infraestructura.
6. Implementa la primera feature vertical: entidad → contrato → modelo/datasource → repositorio → provider → estado/controlador → página y sus estados. Usa DI por constructor, conversión sin herencia modelo-entidad y errores localizables.
7. Introduce preferencias compartidas solo si hacen falta. Resuélvelas con override en bootstrap, notifier persistente y escucha de locale cuando corresponda; evita varios estados divergentes para el mismo dato.
8. Construye tema, responsive y componentes comunes desde necesidades reales. Define modo de tema, idiomas, fuentes, assets y licencias; asegura que un clon autorizado pueda obtener todos los recursos requeridos.
9. Si hay almacenamiento, define esquema inicial, constraints, transacciones, migraciones y política de seed sin pérdida de datos. Si hay compras/audio, adapta sus códigos e integración nativa y prueba los fallos además del éxito.
10. Añade pruebas de contratos y flujos críticos, ejecuta analyze/test y smoke tests nativos. Entrega README de puesta en marcha y AGENTS que refleje la nueva app, incluyendo sus diferencias y pendientes.

No trasladar como requisitos universales: jugador ID 1, catálogo de 125 retos, teclado de diez tokens, delay de splash, tema oscuro fijo, donaciones, singletons de CTRL o limitaciones actuales de navegación/reset.

## 19. Pruebas y verificación

Todos los comandos Flutter se ejecutan desde `app/`, el directorio que contiene esta guía y `pubspec.yaml`:

```sh
flutter pub get
flutter analyze --no-pub
flutter test --no-pub
```

Si partes de la raíz del repositorio, ejecuta primero `cd app`. Ejecuta `pub get` al preparar un clon, si faltan dependencias o si cambió el manifiesto; para MSBX requiere el acceso Git indicado en la sección 2. No hagas `pub upgrade` para una tarea ajena. Para cambios Dart, formatea los archivos editados y comprueba el diff; como comprobación general sin escribir:

```sh
dart format --output=none --set-exit-if-changed lib test
```

| Archivo de test | Cobertura implementada |
| --- | --- |
| `test/level_progress_test.dart` | IDs reales, create concurrente, updates, errores, medias, persistencia al reabrir, sesión/refresh/autoDispose, migración v1→v2. |
| `test/app_regressions_test.dart` | Catálogo completo, IDs dispersos/orden, round-trip de modelos, invalidación de observadores, atomicidad de respuestas y racha, duplicados de migración, preferencias parciales y rollback de reset. |
| `test/localization_test.dart` | Paridad de claves/placeholders/enlaces, claves literales de código, contenido de preguntas/pistas y errores con idioma activo/fallback. |
| `test/purchase_service_test.dart` | Tienda falsa, consumibles repetibles, completitud por bandera, reintentos, enlaces/productos, precios opcionales/no bloqueantes y descarte de respuesta antigua. |
| `test/level_completed_audio_test.dart` | Canales simulados, ducking, orden de limpieza, fallos de setup/playback/dispose, timeout y sonido desactivado. |

Los tests SQLite usan `sqflite_common_ffi`, `databaseFactoryFfiNoIsolate`, directorios temporales y liberación de servicios/contenedores. Para observar autoDispose en tests, conserva una suscripción con `container.listen`; para preferencias provee el override obligatorio y `SharedPreferences.setMockInitialValues`. Las compras reemplazan `InAppPurchasePlatform.instance`; los tests de audio simulan canales, no prueban AVAudioSession nativa.

El test `RunnerTests.testExample` de iOS es plantilla vacía, no cobertura funcional. No hay `integration_test` ni pipeline CI versionado detectado. Para cambios de plataforma, verifica arranque nuevo, persistencia tras relanzar, actualización desde esquema anterior, navegación/retornos, cambio de idioma, reset, tienda sandbox y audio externo en plataformas pertinentes. No ejecutes compras reales o publicación como comprobación implícita.

En cambios solo documentales no añadas tests artificiales. Comprueba enlaces locales, rutas, nombres y fidelidad al código. Al entregar, informa qué se cambió, qué verificaciones se ejecutaron y cuáles fallaron/no pudieron ejecutarse; no declares éxito de compilación, test o validación nativa sin evidencia.

En la revisión inicial del 7 de diciembre de 2026, con Flutter 3.50.1 y Dart 3.14.0 y MSBX todavía referenciado como paquete local, `flutter analyze --no-pub` terminó sin incidencias y `flutter test --no-pub` aprobó **39 tests**. Los tests de audio emitieron avisos de claves de localización porque su harness no carga EasyLocalization y un diagnóstico del error de reproducción simulado; la suite terminó con éxito. Se comprobaron enlaces locales y el ejemplo JSON de esta documentación. No se ejecutaron builds ni pruebas reales en dispositivos o tiendas. Ese resultado no valida la revisión Git incorporada posteriormente ni sustituye volver a verificar cambios posteriores.

## 20. Límites observados que no deben convertirse en patrones

Esta revisión no corrige estos puntos. Sirven para planificar tareas explícitas y evitar afirmaciones falsas:

1. **Arranque y rutas:** no hay guard de inicialización, validación defensiva del parámetro ID ni bloqueo real de niveles por router. Acceso directo puede saltarse el flujo previsto.
2. **Resultados y modales:** `context.pop(result)` ignora el valor. `showHintDialog` acepta opciones que no reenvía; `showLevelCompletedDialog` recibe `rootNavigator`, pero tampoco lo reenvía a `showAppDialog` y su botón cierra el raíz. No asumas que cambiar esos argumentos cambia el navegador.
3. **Entrada de nombre:** el sheet promete `Future<String?>` pero el botón de cerrar usa `NavigationButton<bool>` con resultado false; además crea un `TextEditingController` sin disposición explícita. Revisar contrato de cancelación y propiedad de recursos al modificarlo.
4. **Recuperación de arranque:** el error de splash ofrece reset, pero `resetApp` requiere una base inicializada. Si falló su inicialización, ese mecanismo puede volver a fallar. Las páginas de error de nivel/lista reciben `onRetry` pero actualmente solo muestran texto.
5. **Consistencia de preferencias/reset:** escrituras de preferencias y reset entre almacenes no son atómicos. El `load()` inicial del notifier se dispara sin await del creador; contemplar errores/carreras si se modifica ese flujo.
6. **Sesiones y estado compartido:** la mutación de respuesta es global, la sesión temporal no se persiste y un nivel completado conserva sus estadísticas al rejugar. La racha mostrada no expira por sí sola al pasar días sin actividad.
7. **Ciclo de vida global:** no hay cierre de PurchaseService desde MainApp ni dispose registrado del GoRouter en su provider. No afirmar cancelación automática de los recursos globales.
8. **Recursos y herramientas:** fuente/audio requeridos están fuera de Git; `.vscode/launch.json` aún contiene `cwd: application` aunque la carpeta real es `app`. Usa los comandos de esta guía y no copies esas rutas obsoletas a un proyecto nuevo.
9. **Plataformas y alcance:** no existe host Flutter web/escritorio en `app/`; MSBX tiene restricciones web documentadas. La carpeta `web/`, los tests FFI y el layout adaptable no certifican soporte Flutter en esas plataformas.
10. **Calidad de documentación y cobertura:** hay DartDoc incompleto/desactualizado y no hay pruebas end-to-end de toda la interfaz ni verificación real de tiendas/audio nativo dentro de los tests Dart. No perpetúes comentarios de plantilla como contratos.

Si una tarea afecta uno de estos límites, resuélvelo dentro de su alcance, con pruebas pertinentes y documentación actualizada. No rediseñes el resto de la aplicación ni MSBX como corrección incidental.
