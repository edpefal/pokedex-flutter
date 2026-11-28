# Pokédex Flutter (mobile + web)

Pokédex con datos de [PokéAPI](https://pokeapi.co/) para iOS, Android y web. Usa Cubit y muestra los datos guardados cuando no hay conexión.

- **Listado** con scroll infinito, 20 Pokémon por página, y estados de carga, error y lista vacía.
- **Detalle** con imagen, tipos, altura, peso, habilidades y stats base, con enlace directo (`/#/pokemon/25`).
- **Offline:** las páginas y los detalles ya visitados se pueden volver a ver sin conexión.
- **Responsive:** dos layouts según el ancho, en vertical y en horizontal.

## Cómo correrlo

### Requisitos

- Flutter 3.44.6 (Dart 3.12.2), la versión usada en el desarrollo. El proyecto pide Dart `^3.12.2`.
- Web: Chrome.
- iOS: macOS con Xcode. iOS 13 o superior.
- Android: Android SDK.

```bash
flutter pub get
```

No hay generación de código, API keys ni variables de entorno.

### Mobile

```bash
flutter devices                 # lista los dispositivos disponibles
flutter run -d <device-id>      # iOS o Android, simulador o físico
```

En un iPhone físico hay que elegir un equipo de firma propio en `ios/Runner.xcworkspace`.

### Web

```bash
flutter run -d chrome
```

`flutter run` abre Chrome con un perfil temporal, así que el caché no se conserva entre ejecuciones. Para probar la persistencia, compila y sirve la app siempre en el mismo puerto:

```bash
flutter build web
python3 -m http.server 8080 --directory build/web
# abrir http://localhost:8080
```

### Cómo probar el modo offline

1. Con conexión, baja algunas páginas del listado y abre algunos detalles.
2. Corta la conexión:
   - **Dispositivo físico:** activa el modo avión y vuelve a abrir la app.
   - **Chrome:** con la compilación servida, bloquea `*://pokeapi.co/*` desde DevTools y recarga.
3. Se ven las páginas y los detalles visitados. Lo no visitado muestra un error con **Retry**.

El simulador de iOS no tiene modo avión. En web, recargar sin ninguna red tiene [limitaciones](#limitaciones-en-web).

### Tests y análisis

```bash
flutter analyze
flutter test
```

## Cómo se desarrolló: spec-driven con Claude Code

Usé **desarrollo guiado por specs** (spec-driven development) con **Claude Code** como asistente de IA. La idea es acordar qué se va a construir antes de escribir código, y revisar lo que la IA hace en pasos pequeños.

La funcionalidad de la app se construyó con las specs de [`specs/`](specs/). El flujo usa dos skills de Claude Code:

| Skill | Qué hace |
|---|---|
| `/spec` | Diseña la spec sin escribir código. Primero hace preguntas para resolver ambigüedades y después guarda un borrador con alcance, plan, criterios de aceptación y decisiones tomadas y descartadas. La aprobación es mía |
| `/spec-impl` | Implementa solo una spec con estado **Aprobado**. Trabaja en una rama propia, sigue el plan y **se detiene después de cada paso** para que revise los cambios antes de continuar |

El ciclo de cada spec es:

```text
/spec ─▶ borrador ─▶ reviso y apruebo ─▶ /spec-impl ─▶ paso ─▶ reviso y hago commit ─▶ siguiente paso
                                                        └──────────────── se repite ──────────────┘
```

Al final se verifican los criterios de aceptación y yo marco la spec como implementada.

Las skills están instaladas en mi configuración de Claude Code y no forman parte del repositorio. En este proyecto, [`/spec-impl` no hace commits](specs/.spec-config.yml): los hago yo. Las reglas de arquitectura que sigue la IA están en [`CLAUDE.md`](CLAUDE.md).

### Ventajas

- **Me obliga a revisar cada cambio de la IA.** El flujo espera mi confirmación después de cada paso, así que reviso diffs pequeños y no un bloque grande de código al final.
- **Las decisiones se toman antes de programar.** Las preguntas de `/spec` sacan las ambigüedades cuando corregirlas todavía es barato.
- **La IA tiene un alcance explícito.** Cada spec dice qué incluye y qué no. Si algo no queda definido, `/spec-impl` debe preguntar en lugar de improvisar.
- **Hay una forma de comprobar el resultado.** Los criterios de aceptación definen cuándo está terminada cada parte.
- **Queda registro del porqué.** Las specs guardan las decisiones y las alternativas descartadas. Las specs antiguas describen el código de su momento y no se reescriben.

Algunos cambios que salieron de esas revisiones:

- Simplifiqué varias veces el caché offline, hasta dejar que solo se use sin conexión.
- Pedí reemplazar las funciones que devolvían widgets por clases, y dejé la regla en `CLAUDE.md`.
- Descarté conservar el Pokémon visible al cambiar de layout, porque la complejidad no lo justificaba.

La pausa por sí sola no garantiza la calidad: el flujo ayuda en la medida en que cada paso se revisa de verdad.

## 1. Arquitectura y escalabilidad

**Arquitectura limpia por feature**, con Cubit en la presentación.

```text
lib/
  core/                 red, errores, caché, router, corte responsive y tema
  features/
    pokemon_list/       data · domain · presentation
    pokemon_detail/     data · domain · presentation
    pokemon_shared/     presentation (la UI que usan las dos)
  injection.dart        composition root (get_it)
  main.dart
```

La regla de dependencias es `presentation → domain ← data`:

- **`domain`** es Dart puro: entidades, contratos de repositorio y use cases. No conoce Flutter, HTTP ni Hive.
- **`data`** implementa esos contratos con DTOs, datasources remotos y locales y repositorios.
- **`presentation`** tiene Cubits, páginas y widgets. Los Cubits solo dependen de use cases.
- `pokemon_list` y `pokemon_detail` **no se importan entre sí**. El router las une, y el listado abre el detalle con la ruta en texto.

**Por qué sirve para un producto real:**

- Cada feature se puede cambiar sin tocar la otra. Si el proyecto creciera, sus carpetas ya marcan por dónde separarlas en paquetes.
- HTTP, caché, datasources y repositorios están detrás de interfaces. Cambiar Hive o `package:http` no afecta al dominio ni a la UI, y los tests usan fakes sin red ni disco.
- **Web** comparte `domain`, `data` y los Cubits con mobile. Lo que cambia según la pantalla se resuelve en la presentación, y las rutas con URL propia ya están en el router.
- `getIt` solo se usa en el composition root, `main.dart` y los builders de ruta. El resto recibe sus dependencias por constructor.

**El costo:** hay más archivos y algunos use cases solo delegan en el repositorio. Para una app de dos pantallas es más estructura de la necesaria; la elegí para mostrar cómo crecería.

## 2. Trade-offs por el timebox

| Decisión | Qué gané | Qué cuesta |
|---|---|---|
| La imagen del listado se arma con el id que viene en la URL de cada ítem | Una sola petición a la API por página, sin pedir el detalle de cada Pokémon | Depende de la estructura del repositorio de sprites de PokeAPI. Si falta una imagen, se ve un placeholder |
| Caché solo como respaldo sin conexión, sin TTL ni stale-while-revalidate | Una política simple y fácil de probar. Antes probé alternativas más complejas y las descarté | Con conexión no se ahorran peticiones a la API, y con red lenta hay que esperar al timeout |
| Adaptadores de Hive escritos a mano | Sin generación de código | Al cambiar un modelo hay que actualizar su adaptador y la versión del caché |
| Un solo corte responsive, en 600 px | Dos layouts claros | Tablet y escritorio comparten layout |
| Priorizar tests de lógica y datos | Cubren las reglas con más riesgo | Layouts y navegación se verificaron a mano |
| Sin soporte propio de teclado | Más tiempo para lo requerido | La experiencia de escritorio está incompleta |
| `PokemonSprite` y las imágenes con `cached_network_image` | Placeholder y caché de imágenes sin código propio | Las imágenes tienen un caché aparte, que la app no controla |

## 3. Estado y side effects: UI → estado → datos

```text
Widget ──evento──▶ Cubit ──▶ Use case ──▶ Repository (contrato en domain)
   ▲                 │                          │
   └──── estado ─────┘               RepositoryImpl (data)
                                       ├─▶ RemoteDataSource ─▶ ApiClient ─▶ PokéAPI
                                       └─▶ LocalDataSource  ─▶ CacheStore ─▶ Hive
```

1. La UI llama a un método del Cubit, por ejemplo `loadMore()` al acercarse al final del scroll.
2. El Cubit llama a un use case y emite un estado.
3. El repositorio decide entre red y caché, y convierte el DTO en una entidad.
4. La UI dibuja el estado con un `switch`.

**Estados:** son `sealed classes` con `equatable`. El listado tiene `Loading`, `Loaded`, `Empty` y `Error`. Cargar la página siguiente, y su error, son campos de `Loaded`, para no perder la lista visible.

**Side effects:** la red y el disco solo existen en `data/`. La navegación la hacen los widgets, no los Cubits. [`PokemonListCubit`](lib/features/pokemon_list/presentation/cubits/pokemon_list_cubit.dart) además controla estos casos:

- Varios eventos de scroll seguidos producen una sola petición.
- Una respuesta que llega tarde, después de recargar la lista, se descarta.
- No se emite después de cerrar el Cubit.
- Un fallo al paginar detiene la carga automática hasta que se pulsa **Retry**.
- Los ids repetidos se omiten, y el siguiente offset se calcula con las páginas cargadas, no con la cantidad de ítems.

**Cómo evito el acoplamiento:** los datasources lanzan excepciones y el repositorio las entrega como un [`Failure`](lib/core/error/failure.dart). La UI nunca ve DTOs ni excepciones de HTTP o Hive, y el texto de cada error se decide en la presentación.

## 4. Offline y caché

**Estrategia: network-first.** El caché solo se usa cuando no hay conexión. Vive en una función, [`networkFirst`](lib/core/cache/network_first.dart), que usan los dos repositorios.

| Situación | Resultado |
|---|---|
| La API responde | Se muestra la respuesta y se guarda |
| Sin conexión o timeout de 10 s, con dato guardado | Se muestra el dato guardado |
| Sin conexión o timeout, sin dato guardado | Error con **Retry** |
| Otro error conocido (404, 5xx, datos inválidos), aunque haya dato guardado | Se muestra el error |
| Error desconocido | Se vuelve a lanzar, sin usar el caché |
| Falla la escritura del caché | Se muestra la respuesta de la API |
| Falla la lectura del caché estando sin conexión | Se muestra el error de conexión |

No uso un detector de conectividad: la falta de conexión se deduce de que la petición falla.

**Qué guardo:** en un `LazyBox` de Hive CE (IndexedDB en web), llamado `pokemon_cache`:

| Clave | Contenido |
|---|---|
| `page:{offset}:{limit}` | Una página del listado |
| `detail:{id}` | Un detalle, solo con los campos que usa la app |
| `schemaVersion` | La versión del formato |

**Versionado e invalidación:**

- Si `schemaVersion` no coincide con `cacheSchemaVersion`, [se borra el caché](lib/core/cache/open_cache_store.dart) al arrancar. No hay migraciones, porque todo se puede volver a descargar.
- Si una entrada no se puede leer o tiene otro tipo, [se borra](lib/core/cache/cache_value_reading.dart) y se trata como inexistente.
- Si el caché no se puede abrir, la app arranca sin él usando `NoCacheStore`.
- Los `typeId` de Hive nunca se cambian ni se reutilizan, y [un test](test/hive_type_ids_test.dart) los comprueba.
- No hay expiración por tiempo.

**Conflictos entre dato cacheado y remoto:** siempre gana el remoto. Si la API responde, su valor reemplaza al guardado. La app es de solo lectura, así que no hay cambios locales que combinar.

## 5. Flutter Web

### Decisiones

**Responsive.** El corte está en 600 px de ancho disponible ([`breakpoints.dart`](lib/core/layout/breakpoints.dart)), sin importar el dispositivo ni la orientación.

| | Menos de 600 px | Desde 600 px |
|---|---|---|
| Listado | Filas | Grid, con más columnas cuanto más ancha la pantalla |
| Detalle | Una columna | Dos columnas, con 960 px de ancho máximo |

El skeleton usa las mismas medidas que el contenido, y las vistas respetan las safe areas en horizontal.

**Navegación.** Con `go_router`, cada detalle tiene su URL. El detalle es una ruta hija de `/` y se abre con `context.go`, así que la URL se actualiza y, también al entrar por un enlace directo, se puede volver al listado. Un id inválido y una ruta desconocida tienen su propia pantalla. Se usa la estrategia de URL con `#`, que no necesita reglas de reescritura en un hosting estático.

**Performance.**

- Una petición a la API por cada página de 20.
- Filas y tarjetas se construyen de forma diferida con `SliverList` y `SliverGrid`.
- La página siguiente se pide cuando quedan menos de 400 px, y también cuando la primera no llena una pantalla grande.
- El caché usa `LazyBox`, que no carga todos los valores en memoria al abrirse.

No hice mediciones de rendimiento.

**Interacción de escritorio.** Hay efecto de hover, cursor de mano, scrollbar y rueda del ratón, también en los márgenes del detalle. El tema claro u oscuro sigue al del sistema.

### Limitaciones en web

| Limitación | Cómo la mitigaría |
|---|---|
| No es una PWA offline. Sin ninguna red, recargar la página no está garantizado: la app, CanvasKit y las fuentes se descargan por red | Un service worker propio para los archivos de la app, y servir CanvasKit y las fuentes desde el mismo origen (`--no-web-resources-cdn`) |
| Sin soporte propio de teclado (foco visible, Enter, Esc, flechas). Solo queda lo que Flutter hace por defecto, que no probé | `Shortcuts`, `Actions` y estilos de foco, y revisar la accesibilidad con lector de pantalla |
| El grid no tiene ancho máximo en monitores grandes | Centrar el contenido con un ancho máximo |
| Al cambiar el ancho, la lista puede mostrar otros Pokémon. Fue una decisión para no agregar complejidad | Guardar el primer índice visible y restaurarlo en el nuevo layout |
| El caché depende del almacenamiento del navegador, que se puede borrar | Tratarlo como un respaldo; la app funciona aunque esté vacío |

## 6. Calidad: tres decisiones de código limpio

### 1. La política de caché está en un solo lugar

Los dos repositorios solo dicen cómo pedir, leer y guardar. La decisión de cuándo usar el caché está en [`networkFirst`](lib/core/cache/network_first.dart), y se puede probar sola.

```dart
final model = await networkFirst<PokemonPageModel>(
  fetch: () => _remoteDataSource.getPokemonPage(offset: offset, limit: limit),
  readCache: () => _localDataSource.getPokemonPage(offset: offset, limit: limit),
  writeCache: (page) =>
      _localDataSource.savePokemonPage(page, offset: offset, limit: limit),
);
return model.toEntity();
```

([`pokemon_repository_impl.dart`](lib/features/pokemon_list/data/repositories/pokemon_repository_impl.dart))

### 2. Estados sellados y `switch` exhaustivo

Si se agrega un estado y la página no lo maneja, el código no compila. Tampoco se pueden representar combinaciones sin sentido, como "cargando" y "vacío" a la vez.

```dart
return switch (state) {
  PokemonListLoading() => const PokemonCollectionSkeleton(),
  PokemonListLoaded() => PokemonCollection(/* ... */),
  PokemonListEmpty() => MessageView(/* ... */),
  PokemonListError(:final failure) => MessageView(/* ... */),
};
```

([`pokedex_page.dart`](lib/features/pokemon_list/presentation/pages/pokedex_page.dart))

### 3. Los errores se traducen sin ocultar bugs

[`toFailure`](lib/core/error/failure_mapper.dart) convierte solo las excepciones conocidas. Cualquier otra se vuelve a lanzar con su traza original, para que un error de programación no se disfrace de "sin conexión".

```dart
return switch (error) {
  NetworkException() || TimeoutException() => const NetworkFailure(),
  HttpStatusException(statusCode: 404) => const NotFoundFailure(),
  // ...
  _ => Error.throwWithStackTrace(error, stackTrace),
};
```

## 7. Testing

Hay **213 tests**, casi todos unitarios, con fakes o mocks (`mocktail`, `bloc_test`) y sin red ni disco reales.

| Qué | Por qué |
|---|---|
| Cubits | Es donde hay más riesgo: llamadas repetidas, respuestas tardías, paginación, reintentos y emisiones después de cerrar |
| Repositorios y `networkFirst` | Cada fila de la política de caché, incluidos los fallos al leer y escribir |
| Apertura del caché | Cambio de versión, datos dañados y arranque sin caché |
| Adaptadores de Hive y `typeId` | Un cambio accidental haría ilegible el caché guardado |
| Modelos y datasources | El formato de PokéAPI, los datos inválidos y las claves del caché |
| `ApiClient` y errores | Códigos HTTP, timeout, JSON inválido y traducción a `Failure` |
| Formatters, validación del id y corte de 600 px | Reglas visibles para el usuario, incluidos los valores límite |
| Inyección de dependencias | Que el contenedor resuelva lo que usa la app |

Solo hay un widget test, de arranque. **No están cubiertos** los layouts, la navegación, `main()` ni `HiveCacheStore` con almacenamiento real. Eso se verificó a mano, siguiendo los criterios de aceptación de las specs, en Chrome y en dispositivos. La última verificación, después de separar las features, comprobó en Chrome y en el simulador de iOS que la versión nueva lee el caché guardado por la anterior. En Android, la versión final se probó a mano en un moto g 30, con una compilación release: sin conexión, con red y en horizontal. En modo avión, instalada encima de una versión anterior, mostró el listado que esa versión había guardado.

**Qué agregaría primero:**

1. **Widget tests de layouts y estados**, a 599 y 600 px, en horizontal y con texto grande. Asegurarían que cada estado se dibuja sin desbordes.
2. **Tests de navegación:** enlace directo, id inválido, regreso y cambio de ancho con el detalle abierto. Este último caso ya produjo un error durante el desarrollo.
3. **Test de integración offline con Hive real:** guardar, cerrar, reabrir sin red y leer. Cubriría lo que hoy se comprueba a mano, incluido el registro de adaptadores.
4. **Test de arquitectura** para las reglas de imports, y ejecutar todo en CI.

## 8. Git

- **Convención:** Conventional Commits (`feat`, `refactor`, `docs`, `chore`).
- **Granularidad:** en general, un commit por paso del plan de cada spec, con su código y sus tests. Cada paso debía dejar la app compilando y los tests pasando.
- **Ramas:** el trabajo se organizó con una rama por spec (`spec-NN-nombre`). Se integró sin squash, para poder revisar paso a paso.
- **Movimientos de archivos:** la separación en features usa `git mv` y commits propios, separados de los cambios de comportamiento. `git log --follow` permite ver el historial anterior de un archivo.

## 9. Pendientes

En orden de prioridad:

| # | Pendiente | Cómo lo implementaría |
|---|---|---|
| 1 | **Pruebas de UI y CI** | Los widget, navegación e integración de la sección 7, con fakes de los use cases y distintos tamaños de pantalla. Un workflow que ejecute `analyze`, `test` y las compilaciones |
| 2 | **Avisar cuando los datos vienen del caché** | Que el repositorio devuelva el origen junto con el dato, que el estado lo incluya y que la UI muestre un aviso con opción de actualizar. Después, recargar al recuperar la conexión |
| 3 | **Teclado y accesibilidad** | Foco visible, Enter para abrir y Esc para volver con `Shortcuts` y `Actions`. Revisar lectores de pantalla y texto grande. Hoy, con el texto al máximo y en horizontal, las tarjetas del grid se ven mal: su alto debería crecer con el texto, como ya hacen las filas |
| 4 | **Offline completo en web** | Service worker propio para la app, CanvasKit, fuentes y sprites visitados, con una estrategia para publicar versiones nuevas |
| 5 | **Límites del caché** | Guardar la fecha de cada entrada y quitar las menos usadas al superar un máximo. Requiere subir `cacheSchemaVersion` |

También quedan fuera la búsqueda, los filtros, los favoritos y una vista de lista y detalle lado a lado.
