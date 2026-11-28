# SPEC 04 — Caché y modo offline

> **Estado:** Implementado
> **Depende de:** SPEC 01, SPEC 02, SPEC 03
> **Fecha:** 2026-11-27
> **Objetivo:** Guardar con Hive CE las páginas del listado y los detalles obtenidos de la API, para mostrarlos cuando no haya conexión.

## Por qué existe esta spec

El enunciado pide que la app funcione online, consumiendo la API, y offline, mostrando los datos persistidos previamente.

## Alcance

**Incluye:**

- Caché con Hive CE de las páginas del listado y de los detalles visitados.
- Primero la API: con una respuesta correcta se muestra y se guarda.
- Sin conexión (`NetworkFailure`), se muestran los datos guardados, sin ningún aviso.
- Cualquier otro error se muestra, aunque haya datos guardados.
- `schemaVersion` para todo el caché.
- `TypeAdapter` de Hive CE escritos a mano para guardar los modelos.
- Datasources locales del listado y del detalle, separados.
- Funcionamiento sin caché si el almacenamiento no se puede usar.
- Verificación de las imágenes sin red en móvil.
- Tests de todas las capas nuevas o modificadas, con un caso del repositorio por cada fila de la tabla.

**Fuera de alcance (para specs futuras):**

- TTL, fecha de guardado y mostrar datos guardados sin haber pedido antes a la API.
- Actualizar en segundo plano, reintentar de forma periódica o al volver la conexión.
- Aviso de que se muestran datos guardados e `isFromStaleCache`.
- Total de especies y peticiones a `/pokemon-species`.
- Cambios en el código de las imágenes. `cached_network_image` y el placeholder llegaron en las SPEC 02 y 03.
- Guardar imágenes desde la app en web, service worker propio y recargar la web sin red.
- Precargar páginas o detalles, `connectivity_plus`, actualización manual y borrado del caché desde la app.
- Límite de tamaño y eliminación de entradas antiguas.
- Responsive (SPEC 05), widget tests y README (SPEC 06).

No cambia ningún archivo de `domain/` ni de `presentation/`. El caché queda dentro de `core/` y `data/`.

## Modelo de datos

```dart
// lib/core/cache/cache_store.dart
abstract interface class CacheStore {
  Future<Object?> read(String key);
  Future<void> write(String key, Object value);
  Future<void> delete(String key);
  Future<void> clear();
}

// lib/core/cache/hive_cache_store.dart
final class HiveCacheStore implements CacheStore {}   // sobre un LazyBox
Future<CacheStore> openHiveCacheStore();

// lib/core/cache/no_cache_store.dart
final class NoCacheStore implements CacheStore {}     // no guarda nada

// lib/core/cache/open_cache_store.dart
const cacheSchemaVersion = 2;
Future<CacheStore> openCacheStore(Future<CacheStore> Function() open);

// lib/core/cache/cache_value_reading.dart
extension CacheValueReading on CacheStore {
  Future<T?> readValue<T extends Object>(String key);
}

// lib/core/cache/network_first.dart
Future<T> networkFirst<T>({
  required Future<T> Function() fetch,
  required Future<T?> Function() readCache,
  required Future<void> Function(T value) writeCache,
});

// lib/features/pokemon/data/adapters/ (un archivo por adaptador)
final class PokemonPageModelAdapter extends TypeAdapter<PokemonPageModel> {}       // typeId 0
final class PokemonSummaryModelAdapter extends TypeAdapter<PokemonSummaryModel> {} // typeId 1
final class PokemonDetailModelAdapter extends TypeAdapter<PokemonDetailModel> {}   // typeId 2
final class PokemonAbilityAdapter extends TypeAdapter<PokemonAbility> {}           // typeId 3
final class PokemonStatAdapter extends TypeAdapter<PokemonStat> {}                 // typeId 4

// lib/features/pokemon/data/adapters/register_pokemon_adapters.dart
void registerPokemonAdapters();

// lib/features/pokemon/data/datasources/pokemon_local_data_source.dart
abstract interface class PokemonLocalDataSource {
  Future<PokemonPageModel?> getPokemonPage({
    required int offset,
    required int limit,
  });
  Future<void> savePokemonPage(
    PokemonPageModel page, {
    required int offset,
    required int limit,
  });
}

// lib/features/pokemon/data/datasources/pokemon_detail_local_data_source.dart
abstract interface class PokemonDetailLocalDataSource {
  Future<PokemonDetailModel?> getPokemonDetail(int id);
  Future<void> savePokemonDetail(PokemonDetailModel detail);
}
```

Las implementaciones son `PokemonLocalDataSourceImpl` y `PokemonDetailLocalDataSourceImpl`. Reciben un `CacheStore`. Los dos repositorios reciben además su datasource local.

### Formato guardado

- Hay un solo `LazyBox`, `pokemon_cache`. Cada valor se lee solo cuando se pide.

| Clave | Valor |
|---|---|
| `page:{offset}:{limit}` | Un `PokemonPageModel` |
| `detail:{id}` | Un `PokemonDetailModel` |
| `schemaVersion` | El número de versión, como `int` |

- Solo se guardan los campos de los modelos, no la respuesta completa de la API.
- Cada adaptador escribe y lee sus campos en un orden fijo. No hay generación de código.
- `PokemonAbility` y `PokemonStat` son clases de `domain`. Sus adaptadores están en `data/`, así que `domain` no importa Hive.
- Los `typeId` son únicos y no se reutilizan.
- Al leer una lista, cada elemento se comprueba en ese momento, para que un dato inválido falle al leer y no después.
- La entidad se arma al leer. Por eso, la URL del sprite del listado no se guarda.

### Versión del esquema

- Al abrir, `openCacheStore` compara la versión guardada con `cacheSchemaVersion`.
- Se usa un `LazyBox` para poder leer la versión y borrar el caché sin decodificar las demás entradas. Un box normal las decodifica todas al abrirse, y una entrada con otro formato podría impedir la apertura en cada arranque.
- Si falta o es distinta, borra todo el caché y guarda la versión actual.
- Si abrir, leer la versión, borrar o escribirla falla, devuelve `NoCacheStore`. Así nunca se leen datos de otro formato.
- `cacheSchemaVersion` se sube a mano cada vez que cambia el formato guardado, incluidos los campos de un adaptador o su orden. Es 2 porque las compilaciones de desarrollo de esta spec guardaron cada modelo dentro de un mapa con su fecha.

### Tabla de comportamiento

| # | Situación | Resultado |
|---|---|---|
| 1 | La API responde correctamente | La respuesta, que se guarda y reemplaza lo anterior. No se lee el caché |
| 2 | Sin conexión y hay datos guardados | Los datos guardados, sin error. No se modifican |
| 3 | Sin conexión y no hay datos guardados | Se lanza `NetworkFailure` |
| 4 | 5xx, 404, otro 4xx o datos inválidos, con o sin datos guardados | Se lanza el `Failure`. El caché no se lee ni se modifica |
| 5 | Error desconocido, con o sin datos guardados | El error original, para que salga como bug |
| 6 | Sin conexión y entrada ilegible | Se borra la entrada y se lanza `NetworkFailure` |
| 7 | Sin conexión y falla la lectura del caché | Se lanza `NetworkFailure` |
| 8 | La API responde y falla la escritura del caché | La respuesta de la API, igualmente |

- **Sin conexión** significa que `toFailure` da `NetworkFailure`: falla de red o timeout de 10 segundos, según la SPEC 01. No se usa `connectivity_plus`.
- Lanzar el `Failure` conserva la traza original, igual que en las SPEC 02 y 03.
- `networkFirst` aplica las filas 1 a 5, 7 y 8. La fila 6 la aplica `readValue`: una entrada es ilegible si leerla lanza un error o no es el modelo esperado. Con adaptadores no se puede distinguir un fallo al decodificar de otro fallo de lectura, así que ante cualquiera intenta borrarla. Si borrarla falla, también se trata como ausente.
- La fila 7 cubre cualquier error que el datasource local deje salir.

### Arranque

- `main()` llama a `WidgetsFlutterBinding.ensureInitialized()` y a `registerPokemonAdapters()`, abre el caché con `openCacheStore(openHiveCacheStore)` y pasa el resultado a `configureDependencies(cacheStore: ...)`.
- `openHiveCacheStore` inicializa Hive y abre el box.
- `configureDependencies` registra ese `CacheStore` bajo su interfaz. Los tests le pasan uno falso, sin disco.

## Plan de implementación

Los pasos 1 a 7 se implementaron primero con un TTL de 24 horas. El paso 8 lo quita.

1. **Almacén y versión.** `hive_ce`, `hive_ce_flutter`, `CacheStore`, `NoCacheStore` y `openCacheStore`, con tests.
2. **Adaptadores.** Los cinco adaptadores y `registerPokemonAdapters`, con tests en memoria.
3. **Datasources locales.** Las dos interfaces y sus implementaciones, con tests.
4. **Lógica de caché.** Reemplazada en el paso 8.
5. **Almacén real y arranque.** `HiveCacheStore`, `openHiveCacheStore`, `main` y composition root.
6. **Detalle con caché.** Conectar el repositorio del detalle con su datasource local.
7. **Lista con caché.** Conectar el repositorio del listado con su datasource local.
8. **Sin TTL.** Reemplazar `cacheFirst` por `networkFirst`. Quitar `CacheEntry`, el reloj y los `Stream`. Guardar directamente los modelos y subir `cacheSchemaVersion` a 2. Devolver `domain/` y `presentation/` a como estaban antes de esta spec. Tests de cada repositorio, con un caso por fila; la fila 6 usa el datasource local real sobre un almacén falso. Prueba manual en Chrome: con la API bloqueada se ven los datos guardados.
9. **Verificación en dispositivos.** Sin cambios de código previstos. Probar el modo avión en un teléfono Android y en iOS.

## Criterios de aceptación

- [ ] `flutter analyze` termina sin problemas y `flutter test` pasa.
- [ ] Cada fila de la tabla tiene un test en el repositorio del listado y otro en el del detalle.
- [ ] El borrado por cambio de `schemaVersion` y el uso de `NoCacheStore` ante un fallo están cubiertos por tests.
- [ ] Con red, abrir la lista o un detalle pide los datos a la API, aunque estén guardados.
- [ ] Un 5xx, un 404 o datos inválidos muestran el error aunque haya datos guardados, verificado por tests.
- [ ] En Chrome, con las peticiones a `pokeapi.co` bloqueadas después de cargar la app, un detalle ya visitado se sigue viendo, sin avisos.
- [ ] En un teléfono Android en modo avión, después de cerrar y abrir la app, se ven las páginas ya cargadas y los detalles ya visitados.
- [ ] Lo mismo se cumple en iOS.
- [ ] Sin red, un detalle nunca visitado muestra "Check your connection and try again." con **Retry**.
- [ ] Sin red, al llegar a una página nunca cargada, la lista sigue visible con el error y **Retry** al final.
- [ ] Sin red y sin caché, la primera carga de la lista muestra el error y **Retry**.
- [ ] En el teléfono y sin red, las imágenes ya vistas aparecen y las demás muestran el placeholder.
- [ ] `git diff main -- lib/features/pokemon/domain lib/features/pokemon/presentation` no muestra cambios.
- [ ] Ningún archivo de `domain/` importa `flutter`, `http`, `hive_ce`, `data/` ni `presentation/`.
- [ ] `grep -rl "package:hive_ce" lib/` solo devuelve archivos de `lib/core/cache/` y `lib/features/pokemon/data/adapters/`.
- [ ] Cada adaptador tiene un test que escribe y lee su clase.
- [ ] `pubspec.yaml` no incluye `hive_ce_generator` ni `build_runner`.
- [ ] `grep -rlE "getIt|GetIt" lib/` solo devuelve `lib/injection.dart`, `lib/core/router/app_router.dart` y, si lo usa, `lib/main.dart`.

## Decisiones

- **Sí:** primero la API, y el caché solo sin conexión. Lo decidió el usuario, para que sea lo más simple posible. El costo es que con red se repiten las peticiones, incluida la respuesta de cientos de KB de cada detalle, y que con una API que no responde se espera hasta 10 segundos antes de ver lo guardado.
- **No:** TTL de 24 horas, datos al instante ni actualización en segundo plano. Se implementaron en los pasos 4, 6 y 7 y el usuario los quitó. El enunciado no los pide, y obligaban a usar `Stream` y a complicar los Cubits.
- **Sí:** un error de la API se muestra aunque haya datos guardados. Lo decidió el usuario, y reemplaza su decisión anterior de mostrar siempre los datos disponibles. **No:** usar lo guardado ante un 404, un 5xx o datos inválidos.
- **Sí:** el timeout cuenta como falta de conexión, porque la SPEC 01 lo convierte en `NetworkFailure`.
- **Sí:** un error desconocido sigue saliendo como bug, para no ocultar fallos del código.
- **Sí:** sin aviso. Lo decidió el usuario: la experiencia debe ser transparente.
- **Sí:** no se pide ni se guarda el total de especies. Lo decidió el usuario. La app muestra todas las entradas de `/pokemon` y `next` ya viene en cada página guardada.
- **Sí:** un problema del caché nunca impide usar la app con red: entrada ilegible, fallo al leer o escribir, o almacenamiento que no abre.
- **Sí:** las imágenes solo se verifican.
- **Sí:** `TypeAdapter` en un solo box. Lo decidió el usuario: Hive devuelve directamente los modelos. **No:** textos JSON.
- **Sí:** adaptadores escritos a mano. Lo eligió el usuario, para no usar generación de código. El costo es mantener a mano el orden de los campos. **No:** `hive_ce_generator` ni `build_runner`.
- **Sí:** `LazyBox`, para que una entrada con otro formato no impida abrir el caché ni comprobar su versión.
- **Sí:** `CacheStore` como interfaz que guarda objetos y no depende de Hive. Permite probar sin disco, como pide `CLAUDE.md`, y usar `NoCacheStore` como respaldo.
- **Sí:** un datasource local para el listado y otro para el detalle, como los datasources remotos de la SPEC 03.
- **Sí:** la lógica de la tabla vive una sola vez en `networkFirst` y la usan los dos repositorios.
- **Sí:** tests de todas las capas. Lo eligió el usuario.

## Riesgos

| Riesgo | Mitigación |
|---|---|
| Con una conexión que no responde, se espera hasta 10 segundos antes de ver lo guardado | Se acepta. Es el timeout de `HttpApiClient`. |
| Si la API está caída (5xx), no se ve lo guardado | Se acepta. El caché es solo para cuando no hay conexión. |
| `NetworkFailure` también incluye otros fallos del transporte, como TLS o CORS en web, y entonces se muestra lo guardado | Se acepta. La app no los puede distinguir de la falta de conexión. |
| Páginas guardadas en momentos distintos. Si cambió el catálogo, sin red el listado puede repetir u omitir elementos | El Cubit ya filtra los ids repetidos. Las omisiones se explican en el README. |
| Sin aviso, el usuario no sabe que ve datos guardados, quizá antiguos | Se acepta. Los datos casi no cambian. |
| Un cambio de formato sin subir `cacheSchemaVersion` | Las entradas que no se puedan leer se borran. Aun así, la versión se sube con cada cambio. |
| Un adaptador escrito a mano escribe y lee en distinto orden. Si dos campos tienen el mismo tipo, como `height` y `weight`, no habría error | Un test por adaptador, con valores distintos en cada campo. |
| El formato binario no se puede revisar a simple vista | Se acepta. |
| `HiveCacheStore` usa disco o IndexedDB y no tiene tests unitarios | Solo envuelve el box, y se verifica en Chrome, Android e iOS. |
| El navegador puede borrar o bloquear el almacenamiento | La app funciona con red mediante `NoCacheStore` o pidiendo de nuevo los datos. |
| El caché crece sin límite | Solo guarda campos usados y lo visitado. No se limita en esta spec. |
| En web no se garantiza que la app abra sin red | Fuera de alcance. Se explica en el README. |

## Lo que **no** incluye esta spec

- TTL, actualización en segundo plano, aviso de datos guardados ni actualización manual.
- Total de especies.
- Imágenes sin red en web, service worker ni recarga de la web sin conexión.
- Responsive, widget tests ni README.

Cada uno que llegue a hacerse va en su propia spec.
