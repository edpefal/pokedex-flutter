# SPEC 06 — Separar listado y detalle en dos features

> **Estado:** Implementado
> **Depende de:** SPEC 01, SPEC 02, SPEC 03, SPEC 04, SPEC 05
> **Fecha:** 2026-11-27
> **Objetivo:** Separar la feature `pokemon` en `pokemon_list` y `pokemon_detail`, con lo común en `pokemon_shared`, sin cambiar el comportamiento de la app ni perder el caché guardado.

## Por qué existe esta spec

Hoy `datasources/`, `widgets/` y `formatters/` mezclan archivos del listado y del detalle. Las dos partes ya tienen sus propias entidades, repositorios, use cases y Cubits, así que separarlas en features hace visibles sus límites.

Las SPEC 01 a 05 mencionan "SPEC 06" para el README y los widget tests. Como esas specs no se reescriben, este documento toma el número 06 y el README pasa a una spec posterior.

## Alcance
q
**Incluye:**

- Las features `pokemon_list` y `pokemon_detail`, cada una con `data/`, `domain/` y `presentation/`.
- `pokemon_shared/presentation/` con `PokemonSprite`, `MessageView`, `pokemon_formatters` y `failure_message`.
- Un registro de adaptadores de Hive por feature.
- Mover los tests con la misma estructura y dividir el test de adaptadores.
- Reglas de imports entre features, comprobadas con `grep`.
- Actualizar `CLAUDE.md`.
- Comprobar en Chrome y en el simulador de iOS que se conserva el caché guardado antes del cambio.

**Fuera de alcance (para specs futuras):**

- Renombrar clases o archivos existentes, como `PokemonRepository` a `PokemonListRepository`.
- Cambiar la UI, la lógica, las rutas, los textos o el comportamiento.
- Cambiar `typeId`, el orden de los campos, las claves o `cacheSchemaVersion`.
- Un test que compruebe las reglas de imports.
- Widget tests nuevos.
- Reescribir las specs 01 a 05.
- Separar las features en paquetes de Dart.
- Corregir el grid con el texto al máximo.
- README.

## Modelo de datos

No hay entidades ni datos nuevos. Cambia dónde está el código y cómo se registran los adaptadores.

```dart
// lib/features/pokemon_list/data/adapters/register_pokemon_list_adapters.dart
void registerPokemonListAdapters();

// lib/features/pokemon_detail/data/adapters/register_pokemon_detail_adapters.dart
void registerPokemonDetailAdapters();
```

`main()` llama a las dos antes de abrir el caché. Reemplazan a `registerPokemonAdapters`.

| Feature | Adaptador | `typeId` |
|---|---|---|
| `pokemon_list` | `PokemonPageModelAdapter` | 0 |
| `pokemon_list` | `PokemonSummaryModelAdapter` | 1 |
| `pokemon_detail` | `PokemonDetailModelAdapter` | 2 |
| `pokemon_detail` | `PokemonAbilityAdapter` | 3 |
| `pokemon_detail` | `PokemonStatAdapter` | 4 |

- Las dos features comparten la numeración de `typeId`. El siguiente libre es 5.
- Se conservan el nombre del box `pokemon_cache`, las claves `page:{offset}:{limit}`, `detail:{id}` y `schemaVersion`, y `cacheSchemaVersion = 2`.

## Reparto de archivos

Cada archivo conserva su nombre y su ruta dentro de la feature. Las rutas son relativas a `lib/features/`.

### `pokemon_shared`

```text
pokemon_shared/presentation/
  formatters/   failure_message.dart, pokemon_formatters.dart
  widgets/      message_view.dart, pokemon_sprite.dart
```

No tiene `data/` ni `domain/`, porque no comparte datos ni reglas de negocio.

### `pokemon_list`

```text
pokemon_list/
  data/
    adapters/       pokemon_page_model_adapter.dart, pokemon_summary_model_adapter.dart,
                    register_pokemon_list_adapters.dart
    datasources/    pokemon_local_data_source.dart, pokemon_local_data_source_impl.dart,
                    pokemon_remote_data_source.dart, pokemon_remote_data_source_impl.dart
    models/         pokemon_page_model.dart, pokemon_summary_model.dart
    repositories/   pokemon_repository_impl.dart
  domain/
    entities/       pokemon_page.dart, pokemon_summary.dart
    repositories/   pokemon_repository.dart
    usecases/       get_pokemon_page.dart
  presentation/
    cubits/         pokemon_list_cubit.dart, pokemon_list_state.dart
    pages/          pokedex_page.dart
    widgets/        pokemon_card.dart, pokemon_collection.dart,
                    pokemon_collection_skeleton.dart, pokemon_grid_layout.dart,
                    pokemon_grid_skeleton.dart, pokemon_row.dart,
                    pokemon_row_layout.dart, pokemon_row_skeleton.dart
```

### `pokemon_detail`

```text
pokemon_detail/
  data/
    adapters/       pokemon_ability_adapter.dart, pokemon_detail_model_adapter.dart,
                    pokemon_stat_adapter.dart, register_pokemon_detail_adapters.dart
    datasources/    pokemon_detail_local_data_source.dart,
                    pokemon_detail_local_data_source_impl.dart,
                    pokemon_detail_remote_data_source.dart,
                    pokemon_detail_remote_data_source_impl.dart
    models/         pokemon_detail_model.dart
    repositories/   pokemon_detail_repository_impl.dart
  domain/
    entities/       pokemon_ability.dart, pokemon_detail.dart, pokemon_stat.dart
    repositories/   pokemon_detail_repository.dart
    usecases/       get_pokemon_detail.dart
  presentation/
    cubits/         pokemon_detail_cubit.dart, pokemon_detail_state.dart
    formatters/     detail_failure_message.dart, pokemon_detail_formatters.dart,
                    pokemon_id_parser.dart
    pages/          pokemon_detail_page.dart, pokemon_detail_route.dart
    widgets/        pokemon_detail_view.dart, pokemon_stat_row.dart,
                    pokemon_type_chip.dart
```

`lib/core/` no cambia, salvo los imports de `lib/core/router/app_router.dart`.

## Reglas de imports

Se aplican a `lib/`.

| Desde | Puede importar de otras features | No puede importar |
|---|---|---|
| `pokemon_list` | `pokemon_shared` | `pokemon_detail` |
| `pokemon_detail` | `pokemon_shared` | `pokemon_list` |
| `pokemon_shared` | Nada | `pokemon_list` y `pokemon_detail` |

- Las tres pueden importar `lib/core/`.
- Fuera de `lib/features/`, solo `lib/core/router/app_router.dart`, `lib/injection.dart` y `lib/main.dart` importan `pokemon_list` o `pokemon_detail`.
- El listado sigue abriendo el detalle con la ruta en texto, `context.go('/pokemon/{id}')`, sin importar nada del detalle.
- Dentro de cada feature sigue `presentation → domain ← data`.
- Los tests de la raíz de `test/` pueden importar las dos features.

## Tests

- Cada test se mueve a `test/features/<feature>/`, con la misma ruta que el archivo que prueba.
- `pokemon_formatters_test.dart` y `failure_message_test.dart` van a `pokemon_shared`.
- `pokemon_adapters_test.dart` se divide:

| Archivo | Contenido |
|---|---|
| `test/features/pokemon_list/data/adapters/pokemon_list_adapters_test.dart` | Resumen, páginas y sus datos inválidos. Registra solo los adaptadores del listado |
| `test/features/pokemon_detail/data/adapters/pokemon_detail_adapters_test.dart` | Habilidad, stat, detalles y sus datos inválidos. Registra solo los adaptadores del detalle |
| `test/hive_type_ids_test.dart` | Registra las dos features y comprueba que los `typeId` van del 0 al 4 sin repetirse |

- No se pierde ningún caso. Antes del cambio pasan 213 tests, y después deben pasar al menos 213.

## Plan de implementación

La app compila y los tests pasan al terminar cada paso. Los archivos se mueven con `git mv`.

1. **Punto de partida.** Antes de mover nada, comprobar que pasan los tests y anotar cuántos son. Guardar, fuera del repositorio, la compilación debug para el simulador de iOS y la compilación web de esa versión. Instalar la de iOS en el simulador y servir la web en `localhost:8765`. En las dos, con red, abrir la lista, bajar al menos tres páginas y abrir dos detalles. En el simulador se navega a mano. Anotar qué se visitó. No desinstalar la app, no borrar el simulador ni borrar los datos del navegador.
2. **`pokemon_shared`.** Mover los cuatro archivos y sus dos tests, y ajustar los imports.
3. **`pokemon_detail`.** Mover su código y sus tests. Crear `registerPokemonDetailAdapters`, quitar esos tres adaptadores de `registerPokemonAdapters` y llamar a las dos funciones desde `main()`. Separar los casos del detalle del test de adaptadores. Ajustar `injection.dart`, el router y `test/injection_test.dart`.
4. **`pokemon_list`.** Mover el resto. Reemplazar `registerPokemonAdapters` por `registerPokemonListAdapters`. Terminar de dividir el test de adaptadores y crear `test/hive_type_ids_test.dart`. Ajustar los imports restantes, incluido `test/app_test.dart`. Quitar las carpetas `pokemon`.
5. **`CLAUDE.md`.** Describir las tres features, sus reglas de imports y la numeración compartida de `typeId`.
6. **Verificación.** Ejecutar los comandos de los criterios. En el mismo simulador de iOS:
   1. Compilar la versión nueva con el punto de entrada temporal sin conexión e instalarla **encima** de la anterior con `xcrun simctl install`, sin desinstalarla.
   2. Abrirla y comprobar a mano las páginas y los dos detalles guardados.
   3. Borrar el archivo temporal, instalar encima la versión nueva normal y, con red, recorrer el listado y el detalle.

   En Chrome, servir la compilación nueva en el mismo puerto, bloquear las peticiones a `pokeapi.co` desde DevTools y recargar. Después, con red, recorrer el listado y el detalle.

### Punto de entrada sin conexión

- Es un archivo temporal, `lib/zz_tmp_offline_main.dart`. No se sube a Git y se borra al terminar.
- Ejecuta el `main()` real de la app dentro de `http.runWithClient`, con un cliente que lanza `ClientException` en cada petición. No repite el arranque, para que la prueba también compruebe que `main()` registra los adaptadores de las dos features.
- Antes de dar por válida la prueba, comprobar en los registros que el cliente temporal recibió las peticiones. Si no las recibió, la app sigue usando la red y la prueba no vale.
- Solo hace fallar las peticiones de la API. No comprueba las imágenes sin red.

## Criterios de aceptación

**Código y tests:**

- [ ] `flutter analyze` no reporta problemas.
- [ ] `flutter test` pasa, con al menos 213 tests.
- [ ] No existen `lib/features/pokemon/` ni `test/features/pokemon/`.
- [ ] `grep -rn "features/pokemon/" lib test` no devuelve nada.
- [ ] `grep -rnE "^(import|export) .*pokemon_detail/" lib/features/pokemon_list` no devuelve nada.
- [ ] `grep -rnE "^(import|export) .*pokemon_list/" lib/features/pokemon_detail` no devuelve nada.
- [ ] `grep -rnE "^(import|export) .*pokemon_(list|detail)/" lib/features/pokemon_shared` no devuelve nada.
- [ ] `grep -rlE "^(import|export) .*pokemon_(list|detail)/" lib | grep -v "^lib/features/"` solo devuelve `lib/core/router/app_router.dart`, `lib/injection.dart` y `lib/main.dart`.
- [ ] `grep -rnE "^import .*(package:flutter|package:http|package:hive_ce|/data/|/presentation/)" lib/features/*/domain` no devuelve nada.
- [ ] `grep -rl "package:hive_ce" lib` solo devuelve archivos de `lib/core/cache/` y de las carpetas `data/adapters/`.
- [ ] `grep -rlE "getIt|GetIt" lib` solo devuelve `lib/injection.dart` y `lib/core/router/app_router.dart`.
- [ ] En el diff contra `main` con detección de archivos movidos, dentro de `lib/features/` solo cambian líneas de `import`, aparte de los dos archivos de registro.
- [ ] `git diff main -- lib/core` solo muestra cambios de `import` en `app_router.dart`.
- [ ] Los archivos movidos aparecen como renombrados, y `git log --follow` muestra su historial anterior.
- [ ] Los tests de los `typeId` pasan con los valores 0 a 4, y `cacheSchemaVersion` sigue en 2.
- [ ] Cada test de adaptadores registra solo los de su feature.
- [ ] `CLAUDE.md` describe las tres features y sus reglas.

**Simulador de iOS:**

- [ ] La versión nueva se instala encima de la anterior sin desinstalarla.
- [ ] Con el punto de entrada sin conexión, los registros muestran las peticiones bloqueadas y se ven las páginas y los dos detalles guardados antes del cambio.
- [ ] Con la app normal y con red funcionan el listado, la paginación, la apertura de un detalle y el regreso.
- [ ] No queda `lib/zz_tmp_offline_main.dart`.

**Chrome:**

- [ ] Con las peticiones a `pokeapi.co` bloqueadas, la compilación nueva muestra las páginas y los detalles guardados antes del cambio.
- [ ] Con red funcionan el listado, la paginación, el detalle, el enlace directo `/#/pokemon/25` y el regreso.

## Decisiones

- **Sí:** dos features y una parte compartida. Lo decidió el usuario, para que los límites entre listado y detalle sean visibles. El costo es mover archivos sin agregar funciones. **No:** mantener una sola feature `pokemon`, que también cumplía la arquitectura limpia.
- **Sí:** `pokemon_shared` dentro de `features/` y solo con presentación. **No:** pasar esos archivos a `core/`, porque son específicos de Pokémon o de sus pantallas.
- **Sí:** `pokemon_list` y `pokemon_detail` no se conocen. El router los une.
- **Sí:** un registro de adaptadores por feature. **No:** un registro común, porque la parte compartida tendría que importar las dos features.
- **Sí:** conservar `typeId`, orden de campos, claves y `cacheSchemaVersion`, para no perder el caché. **No:** subir la versión y borrarlo.
- **Sí:** no renombrar clases ni archivos, para que el diff solo muestre movimientos e imports. El costo es que `PokemonRepository` y `PokemonRemoteDataSource` no dicen en su nombre que son del listado.
- **Sí:** comprobar las reglas con `grep`, como en las specs anteriores. Lo eligió el usuario. **No:** un test de arquitectura.
- **Sí:** dividir el test de adaptadores y comprobar los `typeId` en un test de la raíz. Lo eligió el usuario.
- **Sí:** la prueba del caché es obligatoria en el simulador de iOS y en Chrome. Lo decidió el usuario. **No:** exigirla en el moto g 30 ni en un iPhone. Esta spec no comprueba la versión nueva en Android.
- **Sí:** simular la falta de conexión en iOS con un punto de entrada temporal. Lo eligió el usuario, porque el simulador no tiene modo avión. **No:** apagar la red del Mac.
- **Sí:** las specs implementadas no se reescriben. Sus rutas describen el código de su momento.

## Riesgos

| Riesgo | Mitigación |
|---|---|
| Olvidar registrar un grupo de adaptadores. La app arranca, pero no puede guardar o leer esos datos, y los errores del caché se ignoran sin aviso | `main()` llama a las dos funciones, y la prueba en Android y Chrome usa datos del listado y del detalle. Los tests unitarios no ejecutan `main()` |
| Si falta un adaptador, la app trata la entrada como ilegible y **la borra**, así que se pierde el caché de prueba | Si la verificación falla, repetir el paso 1 antes de volver a probar |
| Desinstalar la app, usar `flutter install` o borrar el simulador elimina el caché antes de la prueba | Instalar siempre encima con `xcrun simctl install`, en el mismo simulador |
| La falta de conexión es simulada y solo afecta a la API | Se acepta. No se cambia nada de las imágenes. Los registros confirman que la API estaba bloqueada |
| No se prueba la versión nueva en Android | Se acepta. Solo cambian imports y el registro de adaptadores. Conviene probar Android antes de la entrega |
| `flutter run -d chrome` usa un perfil temporal y no conserva el caché | Probar con compilaciones web servidas en el mismo puerto y en el mismo perfil de Chrome |
| Empezar a mover archivos sin haber guardado la versión anterior | El paso 1 va antes de cualquier cambio |
| Un cambio de código se mezcla con los movimientos | El criterio del diff solo admite cambios de imports y los archivos de registro |
| Hoy `main()` y `HiveCacheStore` no tienen tests | Se verifican a mano en el paso 6 |
| Es una reorganización dentro de un límite de un día, con el README obligatorio pendiente | Si falta tiempo, hacer antes el README. Esta spec no agrega funciones |

## Lo que **no** incluye esta spec

- Renombres de clases o archivos.
- Cambios de UI, lógica o formato del caché.
- Test de arquitectura ni widget tests.
- README.

Cada uno que llegue a hacerse va en su propia spec.
