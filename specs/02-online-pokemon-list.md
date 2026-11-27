# SPEC 02 — Listado online de Pokémon

> **Estado:** Implementado
> **Depende de:** SPEC 01
> **Fecha:** 2026-11-27
> **Objetivo:** Mostrar desde la API el listado de Pokémon, paginado con scroll infinito, con sus estados y con todas las entradas de la API.

## Por qué existe esta spec

Es la primera feature y recorre todas las capas de `CLAUDE.md`: datasource, repositorio, use case, Cubit y UI. También resuelve el punto que señala el enunciado: el listado no trae imágenes y no se deben disparar cientos de peticiones para obtenerlas.

## Alcance

**Incluye:**

- Datasource remoto para `GET /pokemon?limit=20&offset=m`.
- Id tomado de la `url` de cada resultado y URL del sprite pixelado armada con ese id, sin pedir ningún detalle.
- Listado completo, incluidas las formas alternativas (ids desde 10001). El final se detecta con el campo `next`.
- Repositorio (contrato e implementación) y use case `GetPokemonPage`.
- `PokemonListCubit` con carga inicial, scroll infinito, protección contra cargas dobles y reintento.
- Estados loading, loaded, empty y error.
- Skeleton en la primera carga y spinner al final del grid al cargar más.
- Mensaje de error según el tipo de `Failure`, con botón **Retry**.
- Carga automática de la siguiente página si la primera no llena la pantalla.
- Grid básico de tarjetas con sprite, número (`#0025`) y nombre (`Pikachu`).
- `cached_network_image`, con placeholder mientras carga y si la imagen falla.
- Permiso `INTERNET` en el manifest principal de Android.
- Registro de las dependencias nuevas y tests.

**Fuera de alcance (para specs futuras):**

- Pantalla de detalle y navegación al tocar una tarjeta (SPEC 03).
- Hive, caché de datos, TTL, aviso de datos vencidos y funcionamiento offline (SPEC 04).
- Breakpoints, layouts por ancho, landscape, hover, scrollbar, teclado y conservar el scroll (SPEC 05).
- Widget tests de los estados del listado y README (SPEC 06).
- Búsqueda, filtros, favoritos y actualización manual.

## Modelo de datos

```dart
// domain/entities/pokemon_summary.dart
final class PokemonSummary extends Equatable {
  final int id;
  final String name;      // tal como llega de la API: "mr-mime"
  final String spriteUrl;
}

// domain/entities/pokemon_page.dart
final class PokemonPage extends Equatable {
  final List<PokemonSummary> items;
  final bool hasMore;
}

// domain/repositories/pokemon_repository.dart
abstract interface class PokemonRepository {
  Future<PokemonPage> getPokemonPage({
    required int offset,
    required int limit,
  });
}

// domain/usecases/get_pokemon_page.dart
class GetPokemonPage {
  Future<PokemonPage> call({required int offset, int limit = 20});
}

// data/datasources/pokemon_remote_data_source.dart
abstract interface class PokemonRemoteDataSource {
  Future<PokemonPageModel> getPokemonPage({
    required int offset,
    required int limit,
  });
}

// data/models/pokemon_page_model.dart
final class PokemonPageModel {
  factory PokemonPageModel.fromJson(Map<String, dynamic> json); // { next, results }
  PokemonPage toEntity();
}

// data/models/pokemon_summary_model.dart
final class PokemonSummaryModel {
  factory PokemonSummaryModel.fromJson(Map<String, dynamic> json); // { name, url }
  PokemonSummary toEntity();
}

// presentation/cubits/pokemon_list_state.dart
sealed class PokemonListState extends Equatable {}
final class PokemonListLoading extends PokemonListState {}
final class PokemonListLoaded extends PokemonListState {
  final List<PokemonSummary> items;
  final bool hasMore;
  final bool isLoadingMore;
  final Failure? loadMoreFailure;
}
final class PokemonListEmpty extends PokemonListState {}
final class PokemonListError extends PokemonListState {
  final Failure failure;
}
```

Las rutas son relativas a `lib/features/pokemon/`.

### Datos

- El id es el último segmento no vacío de la `url`: `.../pokemon/25/` → `25`. Si no es un número, se lanza `FormatException`.
- El sprite es `https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon/{id}.png`. La URL se arma en `data/`.
- `PokemonRepositoryImpl` convierte los errores así: `catch (e, s) { Error.throwWithStackTrace(toFailure(e, s), s); }`.

### Fin del listado

- `PokemonPageModel.toEntity()` calcula `hasMore` así: `next != null && results.isNotEmpty`.
- La segunda condición evita pedir páginas sin fin si la API devolviera una vacía.
- `GetPokemonPage` llama al repositorio y devuelve su resultado. Existe porque los Cubits solo dependen de use cases.

### Comportamiento del Cubit

| Acción | Resultado |
|---|---|
| `loadFirstPage()` con respuesta con elementos | `Loading` → `Loaded` |
| `loadFirstPage()` con respuesta sin elementos | `Loading` → `Empty` |
| `loadFirstPage()` con `Failure` | `Loading` → `Error` |
| `loadFirstPage()` con una carga inicial en curso | Se ignora |
| `loadMore()` correcto | `isLoadingMore` y después se agregan los elementos |
| `loadMore()` con `Failure` | Se conserva la lista y se guarda `loadMoreFailure` |
| `loadMore()` sin `Loaded`, cargando, sin `hasMore` o con `loadMoreFailure` | Se ignora |
| `retryLoadMore()` | Limpia `loadMoreFailure` y vuelve a pedir la misma página |
| La lista se recarga mientras `loadMore()` espera | La respuesta anterior se descarta, tanto si trae una página como un `Failure` |

- El offset de la siguiente página es la cantidad de páginas cargadas por 20, no la cantidad de elementos.
- Los elementos con un id que ya está en la lista no se agregan.
- Si el Cubit se cerró mientras esperaba, no emite.
- Para detectar una respuesta anterior, `loadMore()` comprueba que el estado siga siendo el mismo objeto que emitió antes de esperar. Hoy la pantalla no permite recargar durante una carga adicional, así que es una protección.

### Textos de la interfaz

| Caso | Texto |
|---|---|
| `NetworkFailure` | Check your connection and try again. |
| `ServerFailure` | The server is having problems. Try again later. |
| `NotFoundFailure` | We couldn’t find that data. |
| `DataFailure` | We couldn’t read the data. |
| Lista vacía | No Pokémon found. |
| Botón | Retry |

- El mensaje se elige con un `switch` sobre `Failure` **sin `_`**.
- El número se muestra con 4 dígitos como mínimo: `25` → `#0025`.
- El nombre cambia los guiones por espacios y pone en mayúscula cada palabra: `mr-mime` → `Mr Mime`.

## Plan de implementación

1. **Paquetes y permiso.** Agregar `flutter_bloc` y `cached_network_image`; y `mocktail` y `bloc_test` como dependencias de desarrollo. Agregar `<uses-permission android:name="android.permission.INTERNET"/>` a `android/app/src/main/AndroidManifest.xml`. Prueba: la app sigue arrancando.
2. **Entidades y modelos.** Crear `PokemonSummary`, `PokemonPage`, `PokemonSummaryModel` y `PokemonPageModel`. Crear los tests de los modelos: id, URL del sprite, URL sin barra final, id no numérico, JSON incompleto y `hasMore` con `next` presente, con `next` nulo y con `results` vacío.
3. **Datasource.** Crear `PokemonRemoteDataSource` y `PokemonRemoteDataSourceImpl`, que usa `ApiClient`. Tests con un `ApiClient` falso: ruta pedida y lectura de la respuesta.
4. **Repositorio.** Crear `PokemonRepository` y `PokemonRepositoryImpl`. Tests: conversión a entidades y conversión a `Failure` con la traza original.
5. **Use case.** Crear `GetPokemonPage`. Tests: pasa `offset` y `limit` al repositorio, devuelve la página y deja salir el `Failure`.
6. **Cubit.** Crear `PokemonListState` y `PokemonListCubit`. Tests con `bloc_test` y `mocktail`: un caso por fila de la tabla de comportamiento, más offsets y duplicados.
7. **Widgets y formato.** Crear en `presentation/` las funciones de número, nombre y mensaje de error, con sus tests. Crear `PokemonSprite` (`cached_network_image`, `FilterQuality.none` y placeholder), `PokemonCard`, `PokemonGridSkeleton` y la vista de mensaje con **Retry**. La app todavía no los usa.
8. **Pantalla y conexión.** `PokedexPage` dibuja cada estado. El grid usa un `CustomScrollView` con `SliverGrid`, y un pie con spinner o con el error de carga adicional. Pide más cuando quedan menos de 400 px de scroll, también si el contenido no llena la pantalla o cambia el tamaño de la ventana. Registrar en `lib/injection.dart` el datasource, el repositorio y el use case como lazy singletons, y el Cubit con `registerFactory`. En `app_router.dart`, la ruta `/` usa `BlocProvider(create: (_) => getIt<PokemonListCubit>()..loadFirstPage())`. Actualizar `test/injection_test.dart`. Actualizar `test/app_test.dart` para registrar en `getIt` un Cubit con un use case falso que devuelve una página vacía, con `getIt.reset()` en `tearDown`. Prueba manual: la lista carga en Chrome y pagina al hacer scroll.

## Criterios de aceptación

- [ ] `flutter analyze` termina sin problemas y `flutter test` pasa.
- [ ] La app muestra los primeros 20 Pokémon con sprite, número `#0001` y nombre `Bulbasaur`.
- [ ] Al hacer scroll hacia el final se cargan más páginas.
- [ ] Después de `#1025 Pecharunt` aparecen las formas alternativas, empezando por `#10001 Deoxys Attack`.
- [ ] Cuando la respuesta trae `next` nulo, no hay spinner ni más peticiones, verificado por tests.
- [ ] Cargar una página hace una petición a `/pokemon` y ninguna a `/pokemon/{id}`, verificado en la pestaña Network de Chrome.
- [ ] Durante la primera carga se ve el skeleton, y al cargar más, un spinner al final.
- [ ] Sin red, la primera carga muestra "Check your connection and try again." y **Retry**; con red otra vez, **Retry** carga la lista.
- [ ] Si falla una carga adicional, la lista sigue visible con el error y **Retry** al final, y el scroll no reintenta solo.
- [ ] En una ventana alta, si la primera página no llena la pantalla, se carga la siguiente sin hacer scroll.
- [ ] La lista vacía muestra "No Pokémon found." y **Retry**, que vuelve a llamar a `loadFirstPage()`.
- [ ] Una imagen que falla muestra el placeholder.
- [ ] Dos llamadas seguidas a `loadMore()` hacen una sola petición, verificado por test.
- [ ] El fin del listado y la obtención del id están cubiertos por tests.
- [ ] El repositorio lanza el `Failure` con la traza original, verificado por test.
- [ ] En un teléfono Android, `flutter run --release` carga la lista.
- [ ] La lista carga en iOS.
- [ ] Ningún archivo de `domain/` importa `flutter`, `http`, `data/` ni `presentation/`.
- [ ] `grep -rlE "getIt|GetIt" lib/` solo devuelve `lib/injection.dart` y `lib/core/router/app_router.dart`.

## Decisiones

- **Sí:** el id sale de la `url` y el sprite se arma con él. Una página cuesta una petición. **No:** pedir el detalle de cada Pokémon.
- **Sí:** solo sprites pixelados, que pesan menos de 2 KB en las muestras medidas. **No:** `official-artwork`, que pesa más de 100 KB por imagen.
- **Sí:** mostrar todas las entradas de `/pokemon`, incluidas las formas alternativas. Lo decidió el usuario, que quiere todos los Pokémon. El 2026-11-27 eran 1351: 1025 especies y 326 formas. **No:** cortar en el total de `/pokemon-species`, como proponía el diseño original.
- **Sí:** `hasMore` sale del campo `next`. Sin corte, `next` describe exactamente el listado y no hace falta ninguna petición extra.
- **Sí:** `GetPokemonPage` existe aunque solo reenvíe la llamada, para cumplir la regla de `CLAUDE.md`. Es el lugar donde iría la lógica de negocio futura.
- **Sí:** `cached_network_image` desde esta spec, por decisión del usuario. En móvil guarda las imágenes en disco; en web dependen del caché del navegador. **No:** `Image.network` para cambiarlo en la SPEC 04.
- **Sí:** skeleton en la primera carga y spinner al cargar más. El skeleton es estático. **No:** un paquete de efecto shimmer.
- **Sí:** mensaje según el tipo de `Failure`. **No:** un mensaje genérico, porque no distingue la falta de red de un error de datos.
- **Sí:** nombre `Mr Mime` y número `#0025`. Hay más de 1000 entradas, y los ids de las formas tienen 5 dígitos (`#10001`). El nombre ocupa como máximo 2 líneas y después se corta con puntos suspensivos. Se acepta que algunos nombres, como `Ho Oh`, pierdan el guion oficial.
- **Sí:** grid con `SliverGridDelegateWithMaxCrossAxisExtent` de 180 px. Es una sola configuración y evita tarjetas enormes en Chrome. Los breakpoints llegan en la SPEC 05.
- **Sí:** el umbral de scroll es de 400 px.
- **Sí:** se descarta la respuesta de `loadMore()` si la lista se recargó mientras tanto, para no mezclar páginas de dos cargas. Se agregó en el paso 6 y tiene test.
- **Sí:** la lista vacía tiene **Retry**, para que no sea una pantalla sin salida.
- **Sí:** el smoke test ahora usa `getIt` con fakes y `getIt.reset()`, porque la ruta `/` obtiene el Cubit del contenedor. Reemplaza el criterio de la SPEC 01 y lo permite `CLAUDE.md`. El fake devuelve una página vacía para no cargar imágenes en el test.

## Riesgos

| Riesgo | Mitigación |
|---|---|
| Algunas formas no tienen sprite pixelado. El 2026-11-27 faltaban 9 de 326: Zygarde Mega y 8 variantes de Koraidon y Miraidon | Se muestra el placeholder. |
| Los números saltan de `#1025` a `#10001`, y las formas parecen especies repetidas | Se acepta y se explica en el README. |
| El scroll dispara muchas veces la carga adicional | El Cubit ignora llamadas mientras carga o tras un fallo. |
| Los repositorios de sprites son ajenos a la API y pueden cambiar sus rutas | Hay placeholder, y la URL se arma en un solo lugar. |
| `cached_network_image` usa plugins que no funcionan en tests | Los tests de esta spec no cargan imágenes. Los widget tests de la SPEC 06 deben resolverlo. |

## Lo que **no** incluye esta spec

- Pantalla de detalle ni navegación desde las tarjetas.
- Caché de datos, Hive ni modo offline.
- Responsive, landscape ni interacción de escritorio.
- Widget tests de los estados ni README.
- Búsqueda, filtros, favoritos ni actualización manual.

Cada uno que llegue a hacerse va en su propia spec.
