# SPEC 03 — Detalle de Pokémon

> **Estado:** Implementado
> **Depende de:** SPEC 01, SPEC 02
> **Fecha:** 2026-11-27
> **Objetivo:** Mostrar el detalle de un Pokémon, obtenido del endpoint de detalle, en una pantalla accesible desde la lista y por URL.

## Por qué existe esta spec

El enunciado pide el detalle obtenido de `GET /pokemon/{id}/`. Es la segunda pantalla de la app: agrega la navegación desde el listado y los enlaces directos en web.

## Alcance

**Incluye:**

- Datasource y repositorio propios del detalle, separados de los del listado, y use case `GetPokemonDetail` para `GET /pokemon/{id}/`.
- `PokemonDetailCubit` con estados loading, loaded y error, y reintento.
- Ruta `/pokemon/:id`, como subruta de `/`.
- Navegación al tocar una tarjeta del listado y regreso a la lista.
- Enlace directo: la URL abre el detalle y permite volver a la lista.
- Sprite grande con `FilterQuality.none`, tomado de `sprites.front_default`, con placeholder.
- Nombre, número, tipos con color, altura en m, peso en kg, habilidades (con las ocultas marcadas) y stats base con barras.
- Spinner mientras carga, con el número en la barra superior.
- Error según el tipo de `Failure`, y error propio para un id inválido o inexistente.
- Tests del Cubit, del modelo, del datasource, del repositorio, del use case y de las funciones nuevas.

**Fuera de alcance (para specs futuras):**

- Caché del detalle, Hive, TTL, `isFromStaleCache` y modo offline (SPEC 04).
- Breakpoints, imagen junto a los datos en pantallas anchas, hover, scrollbar y teclado (SPEC 05).
- Widget tests y README (SPEC 06).
- `official-artwork`, otros sprites (shiny, espalda) y animaciones.
- Datos de otros endpoints: especie, descripción, evoluciones y descripción de habilidades.
- Pasar datos de la lista al detalle, y navegar al Pokémon anterior o siguiente.
- Abrir el detalle por nombre, por ejemplo `/pokemon/pikachu`.

## Modelo de datos

Las rutas son relativas a `lib/features/pokemon/`.

```dart
// domain/entities/pokemon_detail.dart
final class PokemonDetail extends Equatable {
  final int id;
  final String name;                    // tal como llega de la API
  final String? spriteUrl;              // sprites.front_default
  final int heightInDecimeters;         // height
  final int weightInHectograms;         // weight
  final List<String> types;             // ordenados por slot
  final List<PokemonAbility> abilities; // ordenadas por slot
  final List<PokemonStat> stats;        // en el orden de la API
}

// domain/entities/pokemon_ability.dart
final class PokemonAbility extends Equatable {
  final String name;
  final bool isHidden;
}

// domain/entities/pokemon_stat.dart
final class PokemonStat extends Equatable {
  final String name;      // "special-attack"
  final int baseValue;    // base_stat
}

// domain/repositories/pokemon_detail_repository.dart
abstract interface class PokemonDetailRepository {
  Future<PokemonDetail> getPokemonDetail(int id);
}

// domain/usecases/get_pokemon_detail.dart
class GetPokemonDetail {
  Future<PokemonDetail> call(int id);
}

// data/datasources/pokemon_detail_remote_data_source.dart
abstract interface class PokemonDetailRemoteDataSource {
  Future<PokemonDetailModel> getPokemonDetail(int id);
}

// data/datasources/pokemon_detail_remote_data_source_impl.dart
final class PokemonDetailRemoteDataSourceImpl
    implements PokemonDetailRemoteDataSource {} // usa ApiClient

// data/repositories/pokemon_detail_repository_impl.dart
final class PokemonDetailRepositoryImpl implements PokemonDetailRepository {}

// data/models/pokemon_detail_model.dart
final class PokemonDetailModel {
  factory PokemonDetailModel.fromJson(Map<String, dynamic> json);
  PokemonDetail toEntity();
}

// presentation/cubits/pokemon_detail_state.dart
sealed class PokemonDetailState extends Equatable {}
final class PokemonDetailLoading extends PokemonDetailState {}
final class PokemonDetailLoaded extends PokemonDetailState {
  final PokemonDetail pokemon;
}
final class PokemonDetailError extends PokemonDetailState {
  final Failure failure;
}

// presentation/cubits/pokemon_detail_cubit.dart
class PokemonDetailCubit extends Cubit<PokemonDetailState> {
  Future<void> loadDetail(int id);
}
```

### Datos

- El datasource pide `pokemon/{id}/` con `ApiClient`.
- El modelo lee `id`, `name`, `height`, `weight`, `sprites.front_default`, `types[].slot`, `types[].type.name`, `abilities[].slot`, `abilities[].is_hidden`, `abilities[].ability.name`, `stats[].base_stat` y `stats[].stat.name`.
- `front_default` puede ser `null` y `abilities` puede estar vacía. Cualquier otro campo ausente o de otro tipo produce `TypeError`, que se convierte en `DataFailure`.
- `PokemonDetailRepositoryImpl` convierte los errores igual que en la SPEC 02: `catch (e, s) { Error.throwWithStackTrace(toFailure(e, s), s); }`.

Respuestas comprobadas el 2026-11-27:

| Petición | Respuesta |
|---|---|
| `/pokemon/25/` | `height: 4`, `weight: 60`, con una habilidad oculta. Pesa unos 350 KB |
| `/pokemon/10301/` | `front_default: null` y `abilities: []` |
| `/pokemon/99999/` | 404 |

### Comportamiento del Cubit

| Acción | Resultado |
|---|---|
| Estado inicial | `Loading` |
| `loadDetail(id)` correcto | `Loading` → `Loaded` |
| `loadDetail(id)` con `Failure` | `Loading` → `Error` |
| `loadDetail(id)` con una carga en curso | Se ignora |
| **Retry** | Vuelve a llamar a `loadDetail(id)` |
| El Cubit se cerró mientras esperaba | No emite |

### Rutas y navegación

- `pokemon/:id` es una subruta de `/`. La URL en web es `/#/pokemon/25`.
- Al tocar una tarjeta se navega con `context.go('/pokemon/25')`. La lista queda debajo, con sus páginas y su scroll.
- El regreso usa el botón de la barra superior, el gesto o botón del sistema, o el botón atrás del navegador.
- Con un enlace directo, go_router también construye la lista debajo. Por eso se hacen además las peticiones del listado. Es un costo aceptado.
- Un id válido está formado solo por dígitos y es mayor que 0. `007` es el id 7. `abc`, `0`, `-1`, `+5`, `0x1A`, `2.5` y un número que no cabe en un `int` son inválidos. `int.tryParse` solo no basta, porque acepta signos, espacios y hexadecimales.
- Un id inválido muestra el error sin crear el Cubit ni pedir el detalle.
- go_router usa la misma `pageKey` para todos los ids de `pokemon/:id`. El `BlocProvider` lleva `key: ValueKey(id)` para que al cambiar el id en la URL se cree otro Cubit.
- Una ruta como `/pokemon` o `/pokemon/25/extra` sigue mostrando `NotFoundPage`.

### Pantalla

- Barra superior: el número (`#0025`) en todos los estados con id válido, y "Pokédex" con un id inválido.
- Una sola columna con scroll vertical, dentro de las safe areas: sprite, nombre, tipos, altura y peso, habilidades y stats.
- El contenido mide como máximo 600 px de ancho y se centra. El área de scroll ocupa todo el ancho.
- El sprite es grande y cuadrado, de hasta 240 px de lado. Si `front_default` es `null`, se muestra el placeholder sin intentar descargar.
- **Tipos:** un chip por tipo, con un color para cada uno de los 18 tipos y un color neutro para los desconocidos. El texto es claro u oscuro según el fondo.
- **Altura y peso:** se divide entre 10 y se muestra un decimal con punto: `4` → `0.4 m`, `60` → `6.0 kg`.
- **Habilidades:** el nombre con el formato de la SPEC 02. Las ocultas agregan ` (Hidden)`.
- **Stats:** nombre, valor y barra con escala fija de 0 a 255. El avance se limita entre 0 y 1.

| `stat.name` | Etiqueta |
|---|---|
| `hp` | HP |
| `attack` | Attack |
| `defense` | Defense |
| `special-attack` | Sp. Attack |
| `special-defense` | Sp. Defense |
| `speed` | Speed |
| Otro | El nombre con el formato de la SPEC 02 |

### Textos y errores

| Caso | Texto | Botones |
|---|---|---|
| Id inválido | This Pokémon doesn’t exist. | Back to Pokédex |
| `NotFoundFailure` | This Pokémon doesn’t exist. | Back to Pokédex |
| `NetworkFailure` | Check your connection and try again. | Retry, Back to Pokédex |
| `ServerFailure` | The server is having problems. Try again later. | Retry, Back to Pokédex |
| `DataFailure` | We couldn’t read the data. | Retry, Back to Pokédex |

- Los títulos de sección son **Abilities** y **Base stats**. Las medidas se llaman **Height** y **Weight**.
- Sin habilidades, la sección dice "No abilities listed."
- El mensaje del detalle se elige con un `switch` sobre `Failure` **sin `_`**. Solo cambia el de `NotFoundFailure`; los demás reutilizan `failureMessage`.
- **Back to Pokédex** navega con `context.go('/')`.

## Plan de implementación

1. **Entidades y modelo.** Crear `PokemonDetail`, `PokemonAbility`, `PokemonStat` y `PokemonDetailModel`. Tests: lectura de todos los campos, orden por slot, `front_default` nulo, habilidades vacías y JSON incompleto.
2. **Datasource y repositorio.** Crear `PokemonDetailRemoteDataSource`, `PokemonDetailRemoteDataSourceImpl`, `PokemonDetailRepository` y `PokemonDetailRepositoryImpl`. Los del listado no cambian. Tests: ruta pedida, conversión a entidad, conversión a `Failure` (incluido el 404 a `NotFoundFailure`) y traza original.
3. **Use case.** Crear `GetPokemonDetail`. Tests: pasa el id, devuelve el detalle y deja salir el `Failure`.
4. **Cubit.** Crear `PokemonDetailState` y `PokemonDetailCubit`. Tests con `bloc_test` y `mocktail`: un caso por fila de la tabla de comportamiento.
5. **Funciones de formato.** Crear en `presentation/formatters/` la altura, el peso, la etiqueta de stat, el mensaje de error del detalle y la lectura del id de la URL, con sus tests.
6. **Widgets.** Crear el chip de tipo con su mapa de colores, la fila de stat y la vista del contenido del detalle. `PokemonSprite` pasa a aceptar `String?`. `MessageView` pasa a tener opcionales **Retry** y **Back to Pokédex**; el listado sigue igual. La app todavía no usa los widgets nuevos.
7. **Pantalla, ruta y conexión.** Crear `presentation/pages/pokemon_detail_page.dart`, con los tres estados y la vista de id inválido. Registrar en `lib/injection.dart` el datasource, el repositorio y el use case como lazy singletons, bajo su interfaz los dos primeros, y el Cubit con `registerFactory`. Agregar la subruta en `app_router.dart`. Actualizar `test/injection_test.dart`. Prueba manual: `/#/pokemon/25` abre el detalle.
8. **Navegación desde la lista.** `PokemonCard` pasa a ser tocable, con `InkWell`, y `PokedexPage` navega al detalle. Comprobar que, al abrir un enlace directo, la lista que queda debajo carga sin excepciones. Si `PokemonGrid` consulta el scroll antes de que tenga medidas, comprobar también `hasContentDimensions`. Prueba manual: abrir un detalle y volver conserva la posición de la lista.

## Criterios de aceptación

- [ ] `flutter analyze` termina sin problemas y `flutter test` pasa.
- [ ] Al tocar una tarjeta se abre su detalle y la URL en Chrome es `/#/pokemon/{id}`.
- [ ] Pikachu muestra `#0025`, el nombre, el chip Electric, `0.4 m`, `6.0 kg`, `Static`, `Lightning Rod (Hidden)` y 6 stats con valor y barra.
- [ ] La barra de un stat con valor 90 se llena al 90/255.
- [ ] El sprite grande se ve nítido, sin suavizado.
- [ ] `/#/pokemon/10301` muestra el placeholder y "No abilities listed."
- [ ] Abrir `/#/pokemon/25` en una pestaña nueva muestra el detalle, sin errores en consola, y permite volver a la lista.
- [ ] Recargar la página en el detalle vuelve a mostrar el mismo Pokémon.
- [ ] Al volver desde un detalle abierto desde la lista, se conservan las páginas cargadas y la posición del scroll, sin peticiones nuevas al listado.
- [ ] El botón de la barra superior, el atrás del navegador y el atrás de Android vuelven a la lista.
- [ ] Cambiar en la URL `/#/pokemon/25` por `/#/pokemon/26` muestra Raichu.
- [ ] `/#/pokemon/abc` y `/#/pokemon/0` muestran "This Pokémon doesn’t exist." sin ninguna petición de detalle, y **Back to Pokédex** lleva a la lista.
- [ ] `/#/pokemon/99999` muestra "This Pokémon doesn’t exist." sin **Retry**.
- [ ] Sin red, el detalle muestra "Check your connection and try again." con **Retry** y **Back to Pokédex**; con red otra vez, **Retry** carga el detalle.
- [ ] Mientras carga se ven el número en la barra superior y un spinner.
- [ ] En un teléfono horizontal se puede llegar a todo el contenido con scroll.
- [ ] El detalle funciona en Chrome, iOS y un teléfono Android.
- [ ] Cada fila de la tabla de comportamiento del Cubit está cubierta por tests.
- [ ] La lectura del id, las conversiones a m y kg y los mensajes de error están cubiertos por tests.
- [ ] Ningún archivo de `domain/` importa `flutter`, `http`, `data/` ni `presentation/`.
- [ ] `grep -rlE "getIt|GetIt" lib/` solo devuelve `lib/injection.dart` y `lib/core/router/app_router.dart`.

## Decisiones

- **Sí:** `pokemon/:id` como subruta de `/`, abierta con `context.go`. La URL se actualiza, el regreso funciona solo y la lista conserva su estado. El costo es que un enlace directo también carga el listado, aunque el diseño original decía que no pasaría por la lista. **No:** una ruta hermana con `push`, porque en web la URL no cambia salvo que se active una opción global de go_router que su documentación no recomienda.
- **Sí:** solo ids numéricos. **No:** aceptar nombres, aunque la API los admita.
- **Sí:** un id inválido y un 404 muestran el mismo mensaje, sin **Retry**, porque reintentar no cambia el resultado.
- **Sí:** `front_default` de la respuesta del detalle. Es el dato del endpoint pedido y permite saber que no hay imagen sin intentar descargarla. **No:** armar la URL con el id. **No:** `official-artwork`, como proponía el diseño original, porque se pide pixel art con `FilterQuality.none`.
- **Sí:** barras con escala fija de 0 a 255, el máximo de un stat base en los juegos, para poder comparar Pokémon. **No:** una escala de 200 ni una relativa a cada Pokémon.
- **Sí:** chips con el color de cada tipo. **No:** chips con el estilo del tema.
- **Sí:** mostrar las habilidades ocultas marcadas.
- **Sí:** spinner con el número en la barra superior, igual desde la lista y desde un enlace directo. **No:** adelantar el nombre y el sprite de la lista, porque obliga a mantener dos caminos.
- **Sí:** el detalle tiene su propio repositorio y datasource, dentro de la feature `pokemon`. Lo decidió el usuario. Cada interfaz queda con un método y el código del listado no cambia, a costa de más archivos y registros. **No:** agregar `getPokemonDetail` a `PokemonRepository` y `PokemonRemoteDataSource`.
- **Sí:** el id se pasa a `loadDetail(id)`. Así el Cubit se registra con `registerFactory` sin parámetros, como el del listado.
- **Sí:** las entidades guardan las unidades de la API, y la conversión a m y kg se hace al mostrar.
- **Sí:** tests de todas las capas, como en la SPEC 02. Lo eligió el usuario.

## Riesgos

| Riesgo | Mitigación |
|---|---|
| Con un enlace directo, la lista queda debajo del detalle y `PokemonGrid` podría consultar el scroll antes de que tenga medidas. No se ha comprobado | Verificarlo en el paso 8 y comprobar `hasContentDimensions` si hace falta. |
| Un enlace directo hace peticiones del listado que el usuario quizá no use | Se acepta y se explica en el README. |
| La respuesta del detalle pesa cientos de KB y solo se usan unos pocos campos | Se pide solo al abrir un detalle. La SPEC 04 guarda los detalles visitados. |
| Algunas formas no tienen sprite, habilidades u otros datos | `front_default` nulo y habilidades vacías tienen su propia vista y tests. |
| Algunos colores de tipo dan poco contraste con el texto | El color del texto se elige según el brillo del fondo. |
| `cached_network_image` usa plugins que no funcionan en tests | Los tests de esta spec no cargan imágenes. |

## Lo que **no** incluye esta spec

- Caché de datos, Hive ni modo offline.
- Layout de dos columnas, breakpoints ni interacción de escritorio.
- Widget tests ni README.
- `official-artwork`, especie, evoluciones ni navegación entre detalles.

Cada uno que llegue a hacerse va en su propia spec.
