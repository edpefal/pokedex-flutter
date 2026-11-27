# SPEC 04 — Caché y modo offline

> **Estado:** Aprobado
> **Depende de:** SPEC 01, SPEC 02, SPEC 03
> **Fecha:** 2026-11-27
> **Objetivo:** Guardar con Hive CE las páginas del listado y los detalles visitados, usarlos durante 24 horas y, una vez vencidos, mostrarlos al instante mientras se actualizan sin que el usuario lo note.

## Por qué existe esta spec

El enunciado pide que los datos cargados antes estén disponibles sin conexión. Los datos de PokéAPI casi no cambian, así que guardarlos también evita peticiones repetidas, entre ellas la respuesta de cientos de KB de cada detalle.

## Alcance

**Incluye:**

- Caché con Hive CE de las páginas del listado y de los detalles visitados.
- Estrategia de caché primero con un TTL de 24 horas.
- Datos vencidos al instante y actualización en segundo plano, sin ningún aviso.
- Si la actualización falla con un error conocido, se conservan los datos vencidos.
- Repositorios y use cases que entregan un `Stream`, y Cubits que actualizan la pantalla cuando llegan los datos nuevos.
- `cachedAt` en cada entrada y `schemaVersion` para todo el caché.
- Datasources locales del listado y del detalle, separados.
- Reloj inyectable.
- Funcionamiento sin caché si el almacenamiento no se puede usar.
- Verificación de las imágenes sin red en móvil.
- Tests de todas las capas nuevas o modificadas, con un caso del repositorio por cada fila de la tabla.

**Fuera de alcance (para specs futuras):**

- Aviso de datos vencidos, botón para reintentar desde ese aviso e `isFromStaleCache`.
- Actualizar datos vigentes, reintentar de forma periódica o al volver la conexión.
- Total de especies y peticiones a `/pokemon-species`.
- Cambios en el código de las imágenes. `cached_network_image` y el placeholder llegaron en las SPEC 02 y 03.
- Guardar imágenes desde la app en web, service worker propio y recargar la web sin red.
- Precargar páginas o detalles, `connectivity_plus`, actualización manual y borrado del caché desde la app.
- Límite de tamaño y eliminación de entradas antiguas.
- Responsive (SPEC 05), widget tests y README (SPEC 06).

No cambian las entidades, los estados, las páginas ni los widgets. Sí cambian los contratos de los repositorios, los use cases y los dos Cubits.

## Modelo de datos

```dart
// lib/core/cache/cache_store.dart
abstract interface class CacheStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
  Future<void> clear();
}

// lib/core/cache/hive_cache_store.dart
final class HiveCacheStore implements CacheStore {}   // sobre un Box<String>

// lib/core/cache/no_cache_store.dart
final class NoCacheStore implements CacheStore {}     // no guarda nada

// lib/core/cache/open_cache_store.dart
const cacheSchemaVersion = 1;
Future<CacheStore> openCacheStore(Future<CacheStore> Function() open);

// lib/core/cache/cache_entry.dart
final class CacheEntry<T> {
  final T value;
  final DateTime cachedAt;   // UTC
}

// lib/core/cache/cache_first.dart
typedef Clock = DateTime Function();
const cacheTtl = Duration(hours: 24);

Stream<T> cacheFirst<T>({
  required Future<CacheEntry<T>?> Function() readCache,
  required Future<T> Function() fetch,
  required Future<void> Function(CacheEntry<T> entry) writeCache,
  required Clock now,
});

// domain/repositories/ (cambian)
Stream<PokemonPage> getPokemonPage({required int offset, required int limit});
Stream<PokemonDetail> getPokemonDetail(int id);

// domain/usecases/ (cambian)
class GetPokemonPage {
  Stream<PokemonPage> call({required int offset, int limit = pokemonPageSize});
}
class GetPokemonDetail {
  Stream<PokemonDetail> call(int id);
}

// lib/features/pokemon/data/datasources/pokemon_local_data_source.dart
abstract interface class PokemonLocalDataSource {
  Future<CacheEntry<PokemonPageModel>?> getPokemonPage({
    required int offset,
    required int limit,
  });
  Future<void> savePokemonPage(
    CacheEntry<PokemonPageModel> entry, {
    required int offset,
    required int limit,
  });
}

// lib/features/pokemon/data/datasources/pokemon_detail_local_data_source.dart
abstract interface class PokemonDetailLocalDataSource {
  Future<CacheEntry<PokemonDetailModel>?> getPokemonDetail(int id);
  Future<void> savePokemonDetail(CacheEntry<PokemonDetailModel> entry);
}
```

Las implementaciones son `PokemonLocalDataSourceImpl` y `PokemonDetailLocalDataSourceImpl`. Reciben un `CacheStore`.

Los dos repositorios reciben además su datasource local y un `Clock`.

### Formato guardado

- Hay un solo box, `pokemon_cache`. Cada valor es un texto JSON, sin adaptadores ni generación de código.
- Cada entrada tiene la forma `{ "cachedAt": "2026-11-27T18:00:00.000Z", "data": { ... } }`.

| Clave | Contenido de `data` |
|---|---|
| `page:{offset}:{limit}` | `next` y los `results`, con `id` y `name` |
| `detail:{id}` | Los campos de `PokemonDetailModel` |
| `schemaVersion` | El número de versión, como texto y sin envoltura |

- Solo se guardan los campos que usa la app, no la respuesta completa de la API.
- `PokemonPageModel`, `PokemonSummaryModel` y `PokemonDetailModel` agregan `toCacheJson()` y `fromCacheJson()`. `fromJson` sigue leyendo la respuesta de la API.
- La entidad se arma al leer. Por eso, la URL del sprite del listado no se guarda.

### Versión del esquema

- Al abrir, `openCacheStore` compara la versión guardada con `cacheSchemaVersion`.
- Si falta o es distinta, borra todo el caché y guarda la versión actual.
- Si abrir, leer la versión, borrar o escribirla falla, devuelve `NoCacheStore`. Así nunca se leen datos de otro formato.
- `cacheSchemaVersion` se sube a mano cada vez que cambia el formato guardado.

### Tabla de comportamiento

Una entrada está **vigente** si su antigüedad es de 0 o más y menor de 24 horas. Está **vencida** si tiene 24 horas o más, o si `cachedAt` está en el futuro porque cambió el reloj del dispositivo.

Cada llamada entrega uno o dos valores por un `Stream` y después lo cierra.

| # | Situación | Resultado del `Stream` |
|---|---|---|
| 1 | Entrada vigente | La entrada. No se consulta la API |
| 2 | Sin entrada y respuesta correcta | La respuesta, que se guarda |
| 3 | Sin entrada y error de la API | El `Failure` como error |
| 4 | Entrada vencida y respuesta correcta | Primero la vencida y después la nueva, que la reemplaza con otro `cachedAt` |
| 5 | Entrada vencida y falta de red, timeout o 5xx | Solo la vencida, sin error |
| 6 | Entrada vencida y 404, otro 4xx o datos inválidos | Solo la vencida, sin error |
| 7 | Se pide a la API y se produce un error desconocido | El error original, para que salga como bug. Si había una entrada vencida, ya se entregó antes |
| 8 | Entrada ilegible | Se borra y se pide a la API, como en las filas 2 y 3 |
| 9 | Falla la lectura del caché | Se pide a la API, como en las filas 2 y 3 |
| 10 | Falla la escritura del caché | La respuesta de la API, igualmente |

- Un error de la API es conocido si `toFailure` lo convierte en `Failure`.
- La entrada vencida se entrega **antes** de pedir a la API.
- La respuesta nueva se guarda **antes** de entregarla. Así queda guardada aunque la pantalla ya se haya cerrado.
- Si la actualización falla, la entrada no se modifica: ni se borra ni se renueva `cachedAt`. La siguiente llamada vuelve a pedir a la API.
- Los errores conservan la traza original, igual que en las SPEC 02 y 03.
- `cacheFirst` aplica las filas 1 a 7, 9 y 10. La fila 8 la aplica el datasource local: una entrada es ilegible si el texto no es JSON, `cachedAt` no es una fecha o `data` no tiene la forma esperada. Si borrarla falla, también se trata como ausente.

### Cubits

Los Cubits escuchan el `Stream` con `await for` y siguen capturando `Failure`. Si el Cubit se cerró, no emiten.

**`PokemonDetailCubit`:**

| Acción | Resultado |
|---|---|
| `loadDetail(id)` con un valor | `Loading` → `Loaded` |
| `loadDetail(id)` con dos valores | `Loading` → `Loaded` vencido → `Loaded` nuevo. Si son iguales, no hay otro cambio en pantalla |
| `loadDetail(id)` con `Failure` | `Loading` → `Error` |

El resto de su comportamiento sigue como en la SPEC 03.

**`PokemonListCubit`:**

- Guarda cada página por separado, en orden. Los elementos del estado se arman uniendo las páginas y omitiendo los ids repetidos. `hasMore` es el de la última página.
- El offset de la siguiente página es la cantidad de páginas guardadas por `pokemonPageSize`.
- El **primer** valor de una llamada agrega su página y termina la carga: quita el skeleton o el spinner. Un **segundo** valor reemplaza esa misma página.
- La actualización en segundo plano no bloquea cargar la página siguiente. Puede haber varias actualizaciones a la vez.
- Al reemplazar una página se conservan `isLoadingMore` y `loadMoreFailure`, y no se mueve el scroll.
- Después de cada reemplazo, si no quedan elementos se emite `Empty`.
- `loadFirstPage()` se ignora solo hasta recibir su primer valor o su error.
- Cada `loadFirstPage()` empieza una **generación** nueva. Se descarta todo lo que llegue de una generación anterior. Reemplaza la comparación con `identical` de la SPEC 02, porque una actualización en segundo plano cambia el estado y haría descartar una página que se está cargando.

### Arranque

- `main()` llama a `WidgetsFlutterBinding.ensureInitialized()`, abre el caché y pasa el resultado a `configureDependencies(cacheStore: ...)`.
- `configureDependencies` registra ese `CacheStore` bajo su interfaz. Los tests le pasan uno falso, sin disco.

## Plan de implementación

1. **Almacén y versión.** Agregar `hive_ce` y `hive_ce_flutter`. Crear `CacheStore`, `NoCacheStore`, `CacheEntry` y `openCacheStore`. Tests con un almacén falso: versión igual, ausente y distinta, y cada fallo que termina en `NoCacheStore`.
2. **Modelos.** Agregar `toCacheJson()` y `fromCacheJson()` a los tres modelos. Tests: lo guardado se lee igual, incluidos `next` nulo, `spriteUrl` nulo, habilidades vacías y datos con forma inválida.
3. **Datasources locales.** Crear las dos interfaces y sus implementaciones. Tests con un almacén falso: claves, `cachedAt` en UTC, entrada ausente, y entrada ilegible que se borra, también si el borrado falla.
4. **Lógica de caché.** Crear `Clock`, `cacheTtl` y `cacheFirst`. Tests de sus filas, con un reloj falso y comprobando el orden de lo que entrega; que guarda antes de entregar el valor nuevo; y los límites: justo antes de 24 horas, justo a las 24 horas y `cachedAt` en el futuro.
5. **Almacén real y arranque.** Crear `HiveCacheStore`. Actualizar `lib/main.dart`, `lib/injection.dart` y `test/injection_test.dart` para abrir el caché y registrarlo. Los repositorios todavía no lo usan. Prueba manual: la app arranca igual en Chrome.
6. **Detalle con caché.** Cambiar a `Stream` el contrato, `PokemonDetailRepositoryImpl`, `GetPokemonDetail` y `PokemonDetailCubit`, y registrar su datasource local. Tests del repositorio, con un caso por cada fila; la fila 8 usa el datasource local real sobre un almacén falso. Actualizar los tests del use case y del Cubit. Prueba manual: en Chrome, un detalle ya visto no se vuelve a pedir al recargar.
7. **Lista con caché.** Lo mismo para el listado, con `PokemonListCubit` guardando las páginas por separado y usando generaciones. Tests del repositorio por fila. Tests del Cubit: reemplazo de una página sin cambiar las demás, actualización mientras carga la siguiente o con `loadMoreFailure`, descarte de una generación anterior, ids repetidos, cambio de `hasMore` y paso a `Empty`. Actualizar `test/app_test.dart`.
8. **Verificación en dispositivos.** Sin cambios de código previstos. Probar el modo avión en un teléfono Android y en iOS, la actualización de datos vencidos y el borrado del caché al subir `cacheSchemaVersion`.

## Criterios de aceptación

- [ ] `flutter analyze` termina sin problemas y `flutter test` pasa.
- [ ] Cada fila de la tabla tiene un test en el repositorio del listado y otro en el del detalle.
- [ ] Los límites del TTL están cubiertos por tests con un reloj falso.
- [ ] Un test comprueba que la entrada vencida se entrega antes de que responda la API.
- [ ] Un test comprueba que la respuesta nueva queda guardada aunque se deje de escuchar el `Stream` al recibirla.
- [ ] Cada punto de **Cubits** está cubierto por tests.
- [ ] El borrado por cambio de `schemaVersion` y el uso de `NoCacheStore` ante un fallo están cubiertos por tests.
- [ ] En Chrome, al recargar la app con red y datos vigentes, la pestaña Network no muestra peticiones a `pokeapi.co` para las páginas y detalles ya vistos.
- [ ] En un teléfono Android en modo avión, después de cerrar y abrir la app, se ven las páginas ya cargadas y los detalles ya visitados.
- [ ] Lo mismo se cumple en iOS.
- [ ] En un teléfono en modo avión y con la fecha adelantada más de 24 horas, esos datos se siguen viendo, sin avisos ni mensajes.
- [ ] Con la fecha adelantada más de 24 horas y una red lenta simulada en Chrome o en el dispositivo, los datos guardados se ven sin esperar la respuesta de la API.
- [ ] En ese caso, con red, la pestaña Network muestra la petición de actualización, y la lista no cambia su posición de scroll.
- [ ] Sin red, un detalle nunca visitado muestra "Check your connection and try again." con **Retry**.
- [ ] Sin red, al llegar a una página nunca cargada, la lista sigue visible con el error y **Retry** al final.
- [ ] Sin red y sin caché, la primera carga de la lista muestra el error y **Retry**.
- [ ] En el teléfono y sin red, las imágenes ya vistas aparecen y las demás muestran el placeholder.
- [ ] Ningún archivo de `domain/` importa `flutter`, `http`, `hive_ce`, `data/` ni `presentation/`.
- [ ] `grep -rl "package:hive_ce" lib/` solo devuelve archivos de `lib/core/cache/`.
- [ ] `grep -rlE "getIt|GetIt" lib/` solo devuelve `lib/injection.dart`, `lib/core/router/app_router.dart` y, si lo usa, `lib/main.dart`.
- [ ] No cambia ningún archivo de `domain/entities/`, `presentation/pages/`, `presentation/widgets/` ni los archivos de estados.

## Decisiones

- **Sí:** caché primero con un TTL de 24 horas. Responde sin red con datos vigentes y los datos casi no cambian. **No:** caché sin TTL ni sincronizar todo el catálogo. **No:** actualizar en cada llamada los datos vigentes.
- **Sí:** los datos vencidos se muestran al instante y se actualizan en segundo plano. Lo decidió el usuario: si hay datos, no se espera para verlos. El costo es que cambian los repositorios, los use cases y los Cubits, y que la pantalla puede cambiar mientras se lee. **No:** pedir primero a la API y usar los vencidos solo si falla, como proponía el diseño original. El usuario lo eligió al principio y después lo cambió.
- **Sí:** `Stream` para entregar los dos resultados. Es parte de Dart, así que `domain` sigue sin dependencias. **No:** dos métodos separados ni un callback, porque obligan al Cubit a conocer las reglas del caché.
- **Sí:** el Cubit del listado guarda las páginas por separado, para poder reemplazar una sin tocar las demás.
- **Sí:** los datos vencidos se muestran ante cualquier error conocido de la API, incluido el 404. Lo decidió el usuario: si hay datos, hay que mostrarlos. **No:** mostrar el error ante 4xx o datos inválidos, como proponía el diseño original.
- **Sí:** un error desconocido sigue saliendo como bug, para no ocultar fallos del código.
- **Sí:** sin aviso. Lo decidió el usuario: la experiencia debe ser transparente. **No:** el aviso con **Retry** del diseño original y de la descripción inicial de esta spec.
- **Sí:** quitar `isFromStaleCache`, porque sin aviso no lo usa nadie. Por eso no hay tests de reintento desde el aviso. **No:** guardarlo sin mostrarlo.
- **Sí:** si la actualización falla, se vuelve a intentar en la siguiente llamada: al reabrir un detalle, o la lista al reiniciar la app o recargar la web. **No:** más reintentos en la misma pantalla.
- **Sí:** no se pide ni se guarda el total de especies. Lo decidió el usuario. La app muestra todas las entradas de `/pokemon` y `next` ya viene en cada página guardada.
- **Sí:** un problema del caché nunca impide usar la app con red: entrada ilegible, fallo al leer o escribir, o almacenamiento que no abre.
- **Sí:** las imágenes solo se verifican. **No:** igualar su caducidad a la de los datos.
- **Sí:** textos JSON en un solo box. **No:** `TypeAdapter`, porque requiere generación de código o adaptadores escritos a mano.
- **Sí:** `CacheStore` como interfaz. Permite probar sin disco, como pide `CLAUDE.md`, y usar `NoCacheStore` como respaldo.
- **Sí:** un datasource local para el listado y otro para el detalle, como los datasources remotos de la SPEC 03.
- **Sí:** la lógica de la tabla vive una sola vez en `cacheFirst` y la usan los dos repositorios. **No:** repetirla en cada repositorio.
- **Sí:** reloj inyectable, para probar el TTL sin esperar.
- **Sí:** tests de todas las capas. Lo eligió el usuario.

## Riesgos

| Riesgo | Mitigación |
|---|---|
| Cada página vence por separado. Si cambia el catálogo, el listado puede repetir u omitir elementos | El Cubit ya filtra los ids repetidos. Las omisiones se explican en el README. |
| Sin aviso, el usuario no sabe que ve datos antiguos, quizá de un Pokémon que la API ya no devuelve | Se acepta. Los datos casi no cambian. |
| La pantalla cambia mientras se lee, al llegar datos nuevos | Se acepta. Los datos casi no cambian, y si son iguales no se ve ningún cambio. La lista no mueve el scroll. |
| Varias actualizaciones en segundo plano llegan en desorden, o después de recargar | Cada una reemplaza solo su página y se descartan las de una generación anterior. Tiene tests. |
| Al recorrer sin red muchas páginas vencidas se lanzan muchas peticiones que fallan | Se acepta. Cada una termina como máximo a los 10 segundos y no afecta la pantalla. |
| Cambiar los contratos obliga a tocar código y tests que ya funcionan | Los pasos 6 y 7 cambian una feature completa cada uno, y la app queda funcionando después de cada paso. |
| Un cambio de formato sin subir `cacheSchemaVersion` | Las entradas que no se puedan leer se borran. Aun así, la versión se sube con cada cambio. |
| `HiveCacheStore` usa disco o IndexedDB y no tiene tests unitarios | Solo envuelve el box, y se verifica en Chrome, Android e iOS. |
| El navegador puede borrar o bloquear el almacenamiento | La app funciona con red mediante `NoCacheStore` o pidiendo de nuevo los datos. |
| El caché crece sin límite | Solo guarda campos usados y lo visitado. No se limita en esta spec. |
| En web no se garantiza que la app abra sin red | Fuera de alcance. Se explica en el README. |

## Lo que **no** incluye esta spec

- Aviso de datos vencidos, reintentos periódicos ni actualización manual.
- Total de especies.
- Imágenes sin red en web, service worker ni recarga de la web sin conexión.
- Responsive, widget tests ni README.

Cada uno que llegue a hacerse va en su propia spec.
