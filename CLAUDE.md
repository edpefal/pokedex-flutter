# Pokédex Flutter (mobile + web)

Prueba técnica: Pokédex con PokéAPI para iOS, Android y web, con Cubit y soporte offline. Las specs de cada parte están en `specs/`.

## Arquitectura (obligatoria)

Arquitectura limpia por feature. **Se prefieren las abstracciones a las implementaciones directas.**

```text
lib/
  core/                      código compartido (red, errores, tema, router)
  features/<feature>/
    domain/                  entidades, contratos de repositorio, use cases
    data/                    modelos (DTO), datasources, implementaciones de repositorio
    presentation/            cubits, páginas, widgets
  injection.dart             composition root (get_it)
  main.dart                  registra los adaptadores de Hive, abre el caché, llama a configureDependencies() y arranca la app
```

### Features

| Feature | Contiene |
|---|---|
| `pokemon_list` | El listado paginado, con sus capas `data`, `domain` y `presentation` |
| `pokemon_detail` | El detalle, con sus capas `data`, `domain` y `presentation` |
| `pokemon_shared` | La UI que usan las dos: `PokemonSprite`, `MessageView`, `pokemon_formatters` y `failure_message`. Solo tiene `presentation` |

- **Imports entre features:** `pokemon_list` y `pokemon_detail` no se importan entre sí. Las dos pueden importar `pokemon_shared`, y `pokemon_shared` no importa ninguna de ellas. Las tres pueden importar `core/`.
- Algo va a `pokemon_shared` solo si lo usan las dos features. Si lo usa una, se queda en ella.
- Fuera de `lib/features/`, solo `lib/core/router/app_router.dart`, `lib/injection.dart` y `lib/main.dart` importan `pokemon_list` o `pokemon_detail`. El listado abre el detalle con la ruta en texto, sin importar nada del detalle.
- Los tests de cada feature están en `test/features/<feature>/`, con la misma ruta que el archivo que prueban. Los tests de la raíz de `test/` pueden importar las dos features.

### Adaptadores de Hive

- Cada feature tiene sus adaptadores en `data/adapters/` y un registro propio: `registerPokemonListAdapters()` y `registerPokemonDetailAdapters()`. `main()` llama a los dos antes de abrir el caché. Si falta uno, la app arranca, pero ese caché falla sin avisar.
- Las features **comparten la numeración de `typeId`**. Un `typeId` nunca se cambia ni se reutiliza. Hoy `pokemon_list` usa 0 y 1, y `pokemon_detail`, 2, 3 y 4. El siguiente libre es 5. `test/hive_type_ids_test.dart` los comprueba, y hay que agregarle cada adaptador nuevo.
- Si cambian los campos de un adaptador, su orden o las claves, se sube `cacheSchemaVersion`.

- **Regla de dependencias:** `presentation → domain ← data`. `domain` es Dart puro. No importa `flutter`, `http` ni `hive_ce`, ni código de `data/` o `presentation/`.
- **Abstracciones primero:**
  - El contrato de cada repositorio es una `abstract interface class` en `domain/repositories/`. Su implementación es `XxxRepositoryImpl` en `data/repositories/`.
  - Cada datasource tiene una interfaz y una implementación en `data/datasources/`, por ejemplo `PokemonRemoteDataSource` y `PokemonRemoteDataSourceImpl`.
  - Los servicios de `core` también tienen interfaz e implementación. Por ejemplo, `ApiClient` con `HttpApiClient`.
- **Use cases:** uno por acción en `domain/usecases/`, con el método `call`. Los Cubits solo dependen de use cases, nunca de repositorios ni datasources.
- **Composition root con `get_it`:** las implementaciones concretas solo se registran en `lib/injection.dart`, siempre bajo su interfaz. Por ejemplo, `registerLazySingleton<ApiClient>(() => HttpApiClient(client: getIt()))`.
  - Se usa `registerLazySingleton` para servicios, datasources, repositorios y use cases, y `registerFactory` para Cubits.
  - `getIt` solo se usa en `lib/injection.dart`, en `lib/main.dart` y en los builders de ruta de `lib/core/router/app_router.dart`, por ejemplo `BlocProvider(create: (_) => getIt<XCubit>())`.
  - Páginas, widgets, Cubits, use cases, repositorios y datasources **nunca** llaman a `getIt`. Reciben sus dependencias por constructor, tipadas como la interfaz.
  - Sin `injectable`, porque requiere generación de código.
- **Modelos:** los DTO viven en `data/models/` con `fromJson` y se convierten en entidades de `domain/entities/`. La UI nunca ve DTOs ni excepciones.
- **Errores:** el datasource lanza excepciones. El repositorio las convierte en `Failure` con `toFailure` (`lib/core/error/`) y lo lanza con la traza original: `catch (e, s) { Error.throwWithStackTrace(toFailure(e, s), s); }`. El Cubit captura `Failure`.
- **Estados:** sealed classes con `equatable`, sin generación de código.
- **Widgets:** no se usan funciones ni métodos que devuelvan widgets, como `Widget _footer()`. Cada pieza de UI va en su propia clase de widget, privada si solo se usa en su archivo. Sí se permiten `build` y los callbacks `builder` que pide Flutter. Si la clase necesita algo del contenedor, no llama a `getIt`: recibe una función desde el builder de ruta.
- **Constantes privadas:** se declaran fuera de la clase, como `const _name` de nivel superior, después de los imports y antes de la clase. No se usa `static const _name` dentro de la clase.
- **Tests:** usan fakes o mocks (`mocktail`) de las interfaces, nunca implementaciones con red o disco reales. Los tests unitarios pasan los fakes por constructor, sin `getIt`. Si un test necesita el contenedor, registra fakes y llama a `getIt.reset()` en `tearDown`.

## Decisiones de producto

- El listado muestra **todos los Pokémon** que devuelve `/pokemon`, incluidas las formas alternativas (ids desde 10001). No se corta en la Pokédex nacional (#1025).

## Convenciones

- Las specs están en `specs/`, en español. Solo se implementa una spec con estado **Aprobado**.
- Todo el código va en inglés: comentarios, tests (nombres y datos de prueba) y textos de la interfaz.
- Los commits siguen Conventional Commits, por ejemplo `feat(list): infinite scroll`. Los hace el usuario.
- Comandos: `flutter analyze`, `flutter test`, `flutter run -d chrome`.
