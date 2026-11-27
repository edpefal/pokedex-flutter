# SPEC 01 — Base del proyecto

> **Estado:** Implementado
> **Depende de:** ninguna
> **Fecha:** 2026-11-26
> **Objetivo:** Crear el proyecto Flutter para iOS, Android y web con arquitectura limpia por feature y la base técnica compartida (tema, rutas, cliente HTTP y errores).

## Por qué existe esta spec

Las specs 02 a 05 usan las mismas piezas: el cliente HTTP, los tipos de error, el router y el tema. Si se definen aquí, cada feature solo agrega lo suyo. También se confirma desde el principio que el proyecto corre en las tres plataformas, para no encontrar problemas de configuración al final del día.

## Principios de arquitectura

Todo el proyecto usa **arquitectura limpia** y **prefiere abstracciones a implementaciones directas**. Las reglas completas están en `CLAUDE.md`. En resumen:

- Las dependencias van `presentation → domain ← data`, y `domain` es Dart puro.
- Repositorios, datasources y servicios de `core` se definen como `abstract interface class`, con su implementación aparte.
- Hay un use case por acción. Los Cubits solo dependen de use cases.
- Las implementaciones concretas solo se registran en el composition root, `lib/injection.dart`, con `get_it` y bajo su interfaz. El resto recibe interfaces por constructor, y ninguna clase llama a `getIt`.

Esta spec aplica esas reglas a la base técnica. `ApiClient` es una interfaz y `HttpApiClient`, su implementación con `http`.

## Alcance

**Incluye:**

- `CLAUDE.md` con las reglas de arquitectura y las convenciones del proyecto.
- Proyecto creado con `flutter create`, nombre `pokedex`, organización `com.draftea` y plataformas iOS, Android y web.
- Lints de `flutter_lints`, el valor por defecto de `flutter create`.
- Estructura `lib/core/` y `lib/features/pokemon/`.
- Tema Material 3 claro y oscuro, a partir de un color semilla rojo, que sigue el modo del sistema.
- `go_router` con la ruta `/`, que muestra una pantalla Pokédex vacía, y una pantalla para rutas desconocidas.
- Estrategia de URL hash en web.
- Interfaz `ApiClient` en `lib/core/network/api_client.dart`.
- `HttpApiClient` en `lib/core/network/http_api_client.dart`, sobre el paquete `http`, con base URL de PokéAPI y timeout de 10 s.
- `Failure` sellado con 4 tipos y la función `toFailure` para convertir excepciones.
- Composition root con `get_it` en `lib/injection.dart`. `main.dart` llama a `configureDependencies()` y arranca la app.
- Tests unitarios de `HttpApiClient`, `toFailure` y `configureDependencies`, y un smoke test de la app.
- `docs/superpowers/` agregado a `.gitignore`, para dejar el documento de diseño fuera de Git.

**Fuera de alcance (para specs futuras):**

- Entidades, repositorios, use cases y datasources de Pokémon (SPEC 02 y SPEC 03).
- Ruta `/pokemon/:id` y pantalla de detalle (SPEC 03).
- Listado, Cubits y `flutter_bloc` (SPEC 02).
- Hive, caché, reloj inyectable e imágenes (SPEC 04).
- Breakpoints y responsive (SPEC 05).
- Textos que la UI muestra para cada `Failure`. Se definen en la presentación de cada feature.
- README (SPEC 06).

## Modelo de datos

```dart
// lib/core/network/api_client.dart
abstract interface class ApiClient {
  /// `path` es relativo a la base URL, por ejemplo `pokemon?limit=20&offset=0`.
  Future<Map<String, dynamic>> getJson(String path);
}

// lib/core/network/http_api_client.dart
final class HttpApiClient implements ApiClient {
  HttpApiClient({
    required http.Client client,
    String baseUrl = 'https://pokeapi.co/api/v2/',
    Duration timeout = const Duration(seconds: 10),
  });
}

// lib/core/network/http_status_exception.dart
class HttpStatusException implements Exception {
  const HttpStatusException(this.statusCode);
  final int statusCode;
}

// lib/core/network/network_exception.dart
class NetworkException implements Exception {
  const NetworkException();
}

// lib/core/error/failure.dart
sealed class Failure extends Equatable {
  const Failure();
}

final class NetworkFailure extends Failure {}   // sin conexión, timeout, error de red en web
final class ServerFailure extends Failure {     // 5xx
  const ServerFailure(this.statusCode);
  final int statusCode;
}
final class NotFoundFailure extends Failure {}  // 404
final class DataFailure extends Failure {}      // otro 4xx, JSON inválido o con forma inesperada
```

Convenciones:

- Fuera de `lib/injection.dart` y de los tests de `HttpApiClient`, el código depende de `ApiClient`, nunca de `HttpApiClient`.

```dart
// lib/injection.dart
final getIt = GetIt.instance;

void configureDependencies() {
  getIt
    ..registerLazySingleton<http.Client>(http.Client.new)
    ..registerLazySingleton<ApiClient>(() => HttpApiClient(client: getIt()));
}
```
- `ApiClient` no conoce `Failure`. `HttpApiClient` convierte en `NetworkException` cualquier `Exception` que salga de la petición, incluidas `http.ClientException` y `HandshakeException`. Deja pasar `TimeoutException`, los `Error` y las excepciones de JSON, y lanza `HttpStatusException` para cualquier respuesta que no sea 2xx.
- `toFailure(Object error, StackTrace stackTrace)` hace la conversión. En la SPEC 02, el repositorio la llama y lanza el `Failure` con la traza original: `catch (e, s) { Error.throwWithStackTrace(toFailure(e, s), s); }`.

| Excepción | Failure |
|---|---|
| `NetworkException`, `TimeoutException` | `NetworkFailure` |
| `HttpStatusException` con 404 | `NotFoundFailure` |
| `HttpStatusException` con 5xx | `ServerFailure(statusCode)` |
| `HttpStatusException` con otro código | `DataFailure` |
| `FormatException`, `TypeError` | `DataFailure` |
| Cualquier otra | No se convierte; se vuelve a lanzar como bug, con su traza original |

## Plan de implementación

1. **Crear el proyecto.** En la raíz del repo, ejecutar `flutter create --org com.draftea --project-name pokedex --platforms ios,android,web .`. Reemplazar el contador por una app mínima que muestre el texto "Pokédex". Borrar el `test/widget_test.dart` generado. Agregar `docs/superpowers/` a `.gitignore`. Comprobar que `CLAUDE.md` siga intacto. Prueba manual: `flutter run -d chrome` muestra "Pokédex".
2. **Tema.** Crear `lib/core/theme/app_theme.dart` con `AppTheme.light` y `AppTheme.dark`, ambos con `ColorScheme.fromSeed` rojo y Material 3. Crear `lib/app.dart` con `PokedexApp`, que usa `MaterialApp` con `theme`, `darkTheme` y `themeMode: ThemeMode.system`. Prueba manual: al cambiar el modo del sistema, cambia el tema.
3. **Rutas.** Agregar `go_router`. Crear `lib/features/pokemon/presentation/pages/pokedex_page.dart`, un `Scaffold` con AppBar "Pokédex" y cuerpo vacío. Crear `lib/core/router/not_found_page.dart` con un mensaje y un botón que lleva a `/`. Crear `lib/core/router/app_router.dart` con `createAppRouter()`, que define la ruta `/` y un `errorBuilder` hacia `NotFoundPage`. Cambiar `PokedexApp` a `MaterialApp.router`. Prueba manual: en Chrome, `/#/` muestra Pokédex y `/#/no-existe` muestra la pantalla de ruta desconocida.
4. **Errores.** Agregar `equatable`. Crear `lib/core/network/network_exception.dart`, `lib/core/network/http_status_exception.dart`, `lib/core/error/failure.dart` y `lib/core/error/failure_mapper.dart`, que contiene `toFailure`. Crear `test/core/error/failure_mapper_test.dart` con un caso por fila de la tabla de conversión.
5. **Cliente HTTP.** Agregar `http`. Crear la interfaz en `lib/core/network/api_client.dart` y la implementación en `lib/core/network/http_api_client.dart`. Crear `test/core/network/http_api_client_test.dart` con `MockClient` de `package:http/testing.dart`. Debe cubrir una respuesta 200 con JSON, 404, 500, JSON inválido, timeout, `ClientException` y otra `Exception` de la petición convertidas en `NetworkException`, y un `Error` que no se convierte.
6. **Composition root.** Agregar `get_it`. Crear `lib/injection.dart` con `getIt` y `configureDependencies()`, que registra `http.Client` y `ApiClient` → `HttpApiClient` como lazy singletons. `main()` llama a `configureDependencies()` y monta `PokedexApp(router: createAppRouter())`. `PokedexApp` no recibe `ApiClient`: desde la SPEC 02, las features lo obtienen del contenedor en los builders de ruta. Crear `test/injection_test.dart`: después de `configureDependencies()`, `getIt<ApiClient>()` es un `HttpApiClient`, con `getIt.reset()` en `tearDown`. Crear `test/app_test.dart`, que monta `PokedexApp` con el router, sin `getIt` ni `http`, y comprueba que aparece "Pokédex".

## Criterios de aceptación

- [ ] Existe `CLAUDE.md` con las reglas de arquitectura limpia y las convenciones.
- [ ] `flutter analyze` termina sin problemas.
- [ ] `flutter test` pasa todos los tests.
- [ ] El bundle id de iOS y el `applicationId` de Android son `com.draftea.pokedex`.
- [ ] El proyecto solo tiene las carpetas de plataforma `ios/`, `android/` y `web/`.
- [ ] `flutter run -d chrome` abre la pantalla Pokédex en `/#/`.
- [ ] En Chrome, la URL `/#/no-existe` muestra la pantalla de ruta desconocida, y su botón vuelve a `/#/`.
- [ ] La app abre la pantalla Pokédex en iOS Simulator.
- [ ] La app abre la pantalla Pokédex en un teléfono Android físico.
- [ ] Con el sistema en modo oscuro, la app usa el tema oscuro.
- [ ] `toFailure` cumple cada fila de la tabla de conversión, verificado por tests.
- [ ] Al volver a lanzar un error desconocido, `toFailure` conserva la traza recibida, verificado por test.
- [ ] `HttpApiClient` lanza `TimeoutException` si la respuesta tarda más que el timeout configurado, verificado por test.
- [ ] `HttpApiClient` convierte en `NetworkException` una `Exception` de la petición que no sea `ClientException`, y no convierte un `Error`, verificado por tests.
- [ ] `grep -rl "package:http/" lib/` solo devuelve `lib/core/network/http_api_client.dart` y `lib/injection.dart`.
- [ ] `grep -rl "HttpApiClient" lib/` solo devuelve `lib/core/network/http_api_client.dart` y `lib/injection.dart`.
- [ ] `grep -rlE "getIt|GetIt" lib/` solo devuelve `lib/injection.dart` y `lib/main.dart`.
- [ ] `getIt<ApiClient>()` devuelve un `HttpApiClient` después de `configureDependencies()`, verificado por test.
- [ ] El smoke test no usa `getIt` ni importa `package:http`.
- [ ] `git status` no muestra `docs/superpowers/`.

## Decisiones

- **Sí:** arquitectura limpia con use cases. Lo pidió el usuario. Las capas quedan completas y los Cubits no conocen el repositorio. **No:** que el Cubit use directamente el repositorio, como proponía el diseño original. Se descarta por el pedido de arquitectura limpia, a costa de unas dos clases pequeñas por feature.
- **Sí:** se prefieren las abstracciones a las implementaciones directas. **Sí:** la interfaz `ApiClient` con la implementación `HttpApiClient`. Se puede sustituir con un fake en tests o cambiar a `dio` sin tocar los datasources.
- **Sí:** `get_it` solo en el composition root. Lo eligió el usuario. Centraliza el armado y escala con más features. Las dependencias siguen visibles en los constructores. **No:** llamar a `getIt` dentro de clases, porque un service locator esconde dependencias. **No:** `injectable`, porque requiere generación de código. **No:** armar las dependencias a mano en `main.dart`, como proponía el diseño original.
- **Sí:** se usa `registerLazySingleton` para servicios, datasources, repositorios y use cases, y `registerFactory` para Cubits desde la SPEC 02. Los Cubits tienen estado y vida propia, así que cada pantalla crea el suyo.
- **Sí:** las reglas viven en `CLAUDE.md`, porque `/spec` y `/spec-impl` lo leen al empezar. Esta spec incluye un resumen.
- **Sí:** organización `com.draftea` y nombre `pokedex`. Lo eligió el usuario.
- **Sí:** `flutter_lints`. Es el estándar y no se discute. **No:** `very_good_analysis`, porque sus avisos consumirían tiempo en un día.
- **Sí:** Material 3 claro y oscuro con `ColorScheme.fromSeed`. El modo oscuro cuesta casi nada. **No:** solo claro.
- **Sí:** el datasource lanza excepciones y el repositorio las convierte en `Failure`. El Cubit hace `catch` de `Failure`. **No:** `Result<T>`, porque agrega un tipo propio y más código en cada llamada.
- **Sí:** 4 tipos de `Failure`. `NotFoundFailure` permite decir "This Pokémon doesn’t exist" en la SPEC 03. `ServerFailure` y `NetworkFailure` permiten usar datos vencidos en la SPEC 04.
- **Sí:** se usan las excepciones estándar más dos propias, `HttpStatusException` y `NetworkException`. **No:** una jerarquía de excepciones propia, porque duplicaría `Failure`.
- **Sí:** `HttpApiClient` convierte `http.ClientException` en `NetworkException`. Así `toFailure` no depende de `package:http`, y cambiar de cliente solo afecta a la implementación. Se decidió en el paso 4, porque la tabla original contradecía el criterio sobre dónde se puede importar `package:http`. **No:** importar `package:http` en `failure_mapper.dart`.
- **Sí:** `TypeError` se convierte en `DataFailure`, porque un JSON con forma inesperada produce errores de cast. **No:** convertir cualquier otra excepción. Un error desconocido es un bug y no debe ocultarse como falta de conexión.
- **Sí:** `HttpApiClient` trata como `NetworkException` cualquier `Exception` de la petición, salvo `TimeoutException`. Con `http` 1.6.0 se comprobó en macOS que un fallo de TLS llega como `HandshakeException` y no como `ClientException`. Sin este cambio se trataría como un bug. El `try` solo envuelve la petición, no la lectura del JSON, y los `Error` siguen saliendo. El costo es que cualquier otra `Exception` rara de la petición también se verá como un fallo de red. **No:** atrapar solo `TlsException`, porque obliga a importar `dart:io`, que no está disponible en navegadores.
- **Sí:** `toFailure` recibe el `StackTrace` y usa `Error.throwWithStackTrace`. **No:** `throw error`, porque crea una traza nueva que apunta a `failure_mapper.dart` y oculta el origen del bug. Se comprobó con un ejemplo durante el paso 4.
- **Sí:** la estrategia de URL hash, que es el valor por defecto de Flutter web. No se llama a `usePathUrlStrategy`. Las URLs recargan sin configurar el servidor.
- **Sí:** solo existen `/` y la pantalla de ruta desconocida. **No:** `/pokemon/:id` vacía. Llega con su pantalla en la SPEC 03.
- **Sí:** cada spec agrega solo los paquetes que usa. `flutter_bloc` llega en la SPEC 02 y `hive_ce` en la SPEC 04.
- **Sí:** se verifica en Chrome, iOS Simulator y un teléfono Android físico, el dispositivo que tiene el usuario. **No:** crear un emulador de Android.
- **Sí:** `docs/superpowers/` queda fuera de Git, por decisión del usuario. Las decisiones que importan para la entrega se registran en estas specs.

## Riesgos

| Riesgo | Mitigación |
|---|---|
| El teléfono Android no se detecta o falla el build de Gradle | Verificar Android en esta spec, con la app vacía, para resolverlo antes de que haya funcionalidad encima. |
| En web, un error de CORS se ve como `ClientException` y se reportaría como `NetworkFailure` | PokéAPI y el repo de sprites responden con `access-control-allow-origin: *`. Se documenta como limitación de web. |
| `flutter create .` en un repo que ya tiene archivos | Solo existen `CLAUDE.md`, `docs/` y `specs/`, que no chocan con lo generado. |
| Un test que olvide `getIt.reset()` deja registros que afectan a otros tests | Usar `getIt.reset()` en `tearDown`. Los tests unitarios usan constructores con fakes, sin contenedor. |
| Demasiadas capas para el tiempo disponible | Las interfaces son de uno o dos métodos y los use cases solo tienen `call`. Si falta tiempo, se recortan detalles visuales, no capas. |

## Lo que **no** incluye esta spec

- Entidades, repositorios, use cases y datasources de Pokémon.
- Listado, detalle ni ninguna llamada real a PokéAPI desde la UI.
- `flutter_bloc`, Cubits, Hive y caché.
- Responsive y breakpoints.
- Textos de error visibles para el usuario.
- README.

Cada uno llega en su propia spec.
