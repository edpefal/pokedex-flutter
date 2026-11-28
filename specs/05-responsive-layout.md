# SPEC 05 — Responsive y orientación horizontal

> **Estado:** Borrador
> **Depende de:** SPEC 01, SPEC 02, SPEC 03
> **Fecha:** 2026-11-27
> **Objetivo:** Adaptar el listado y el detalle a pantallas angostas y anchas, también en horizontal, con la interacción de ratón propia del escritorio en web.

## Por qué existe esta spec

El enunciado pide al menos 2 layouts por ancho, móvil y escritorio o tablet, y soporte para orientación horizontal. Una de sus preguntas del README trata sobre la experiencia en web: responsive, navegación, rendimiento e interacción de escritorio.

## Alcance

**Incluye:**

- Un corte en 600 px de ancho disponible, el mismo para web y móvil.
- Listado de menos de 600 px: filas con la imagen a la izquierda.
- Listado desde 600 px: el grid actual.
- Skeleton de filas o de tarjetas, según el ancho.
- Detalle de menos de 600 px: una columna, como hoy.
- Detalle desde 600 px: la ficha a la izquierda y los datos a la derecha, con un ancho máximo de 960 px.
- Conservar el primer Pokémon visible cuando cambia el ancho del listado.
- Desplazamiento vertical y safe areas en las dos orientaciones.
- En web: hover, cursor de mano, scrollbar y scroll conservado al volver del detalle.
- Tests unitarios del cálculo del layout y de la posición del scroll.

**Fuera de alcance (para specs futuras):**

- Soporte de teclado: Tab, Enter, Esc, flechas, AvPag y foco visible. No se desactiva lo que Flutter haga por defecto, pero no se exige ni se prueba.
- Widget tests.
- Master-detail y navegación entre detalles.
- Más cortes de ancho, o layouts distintos para tablet y escritorio.
- Cambiar el grid actual, o limitar su ancho en monitores grandes.
- Cambios de colores, tipografía o tema.
- Conservar el scroll después de cerrar la app o recargar la web.
- README (SPEC 06).

No cambian `data/`, `domain/`, los Cubits, los estados ni las rutas.

## Modelo de datos

No hay datos nuevos ni nada que se guarde. Solo se agrega el cálculo del layout.

```dart
// lib/core/layout/breakpoints.dart
const wideLayoutBreakpoint = 600.0;
bool isWideLayout(double width);          // width >= wideLayoutBreakpoint

// lib/features/pokemon/presentation/layout/pokemon_list_metrics.dart
final class PokemonListMetrics {
  PokemonListMetrics({required double width, required double rowExtent});

  int get columns;                        // 1 con filas
  int firstVisibleIndex(double scrollOffset);
  double scrollOffsetOf(int index);       // el inicio de la fila que lo contiene
}
```

- `width` es el ancho disponible del listado, ya sin las safe areas laterales.
- Con filas, cada fila tiene la misma altura, `rowExtent`.
- Con grid, las columnas y la altura de cada fila se calculan igual que en `SliverGridDelegateWithMaxCrossAxisExtent` con la configuración actual: tarjetas de hasta 180 px, separación de 12 px, margen de 12 px y proporción 0.85.
- Un `scrollOffset` negativo, como en el rebote de iOS, da el índice 0.

## Reglas del layout

### El corte

- Se mide el ancho disponible de la pantalla, no el tipo de dispositivo ni su orientación.
- Menos de 600 px es angosto. 600 px o más es ancho.
- Un teléfono en horizontal usa el layout ancho si le quedan al menos 600 px.

### Listado

| | Angosto | Ancho |
|---|---|---|
| Elementos | Filas, una por línea | Grid actual |
| Contenido | Imagen de 72 px a la izquierda; nombre y, debajo, número | La tarjeta actual |
| Skeleton | Filas | Tarjetas |

- La fila usa el mismo sprite, los mismos formatos y el mismo toque que la tarjeta.
- La fila mide 88 px. Con el texto ampliado crece para que quepan el nombre y el número. Todas las filas miden lo mismo.
- El nombre ocupa una línea en la fila y se corta con puntos suspensivos.
- El pie con spinner o error, la carga a menos de 400 px del final y la carga cuando el contenido no llena la pantalla funcionan igual en los dos layouts.
- Las vistas de error y de lista vacía no cambian.

### Conservar el Pokémon visible

- El **ancla** es el índice del primer Pokémon cuya fila se ve al menos en parte, arriba del listado.
- El ancla solo cambia cuando el usuario se desplaza.
- Cuando cambia el ancho y con él las filas o columnas, el listado se mueve a la fila que contiene el ancla. Esto incluye girar el teléfono, redimensionar la ventana y cruzar los 600 px.
- Como el ancla no cambia al recolocar, girar dos veces vuelve a mostrar la misma posición y no la va desplazando.
- Si el ancho cambia mientras se ve un detalle, la posición se ajusta al volver.
- Si el ancho no cambia, al volver del detalle se conserva la posición exacta en píxeles, como hoy.
- Al principio de la lista, el ancla es 0 y el listado sigue arriba.
- Si la nueva posición supera el final, se usa el final.

### Detalle

| | Angosto | Ancho |
|---|---|---|
| Columnas | Una, en el orden actual | Dos del mismo ancho, separadas y alineadas arriba |
| Izquierda | | Imagen, nombre, tipos, altura y peso |
| Derecha | | Habilidades y stats |
| Ancho máximo | El de la pantalla | 960 px, centrado |

- La imagen mide como máximo 240 px de lado, como hoy.
- Toda la página se desplaza junta. No hay columnas con scroll propio.
- El área de scroll ocupa todo el ancho, para que la rueda funcione también en los márgenes.
- Este ancho máximo reemplaza el de 600 px de la SPEC 03.
- El spinner y los errores no cambian.

### Horizontal, safe areas y ratón

- Todo el contenido se puede alcanzar con desplazamiento vertical, también con poca altura.
- Ningún contenido ni control queda bajo el notch, la isla dinámica o los gestos del sistema. El fondo del área de scroll puede llegar a los bordes.
- La orientación horizontal sigue habilitada en iOS y Android. No se llama a `setPreferredOrientations`.
- **En web de escritorio:** las filas y las tarjetas muestran un efecto al pasar el ratón y el cursor de mano, y el listado y el detalle muestran scrollbar cuando hay más contenido que pantalla.
- Se espera que Flutter ya haga gran parte de esto. Primero se verifica y solo se cambia lo que falle.

## Plan de implementación

1. **Corte y cálculo.** Crear `breakpoints.dart` y `PokemonListMetrics`. Tests unitarios: 599 y 600 px; columnas en varios anchos; índice visible y posición en filas y en grid; scroll negativo; e ida y vuelta entre dos anchos sin desplazar el ancla. La app todavía no los usa.
2. **Detalle ancho.** `PokemonDetailView` elige una o dos columnas según el ancho. Prueba manual: en Chrome, cambiar el ancho alrededor de 600 px.
3. **Filas del listado.** Crear `PokemonRow` y el skeleton de filas. El listado y el skeleton eligen filas o grid según el ancho. `PokemonGrid` pasa a llamarse `PokemonCollection`, porque ya no es solo un grid. Prueba manual: la paginación funciona en los dos layouts.
4. **Conservar el Pokémon visible.** `PokemonCollection` guarda el ancla y ajusta la posición cuando cambian las filas o columnas, usando `PokemonListMetrics`. Prueba manual: redimensionar la ventana, también con un detalle abierto.
5. **Horizontal y ratón.** Revisar safe areas, desplazamiento, hover, cursor y scrollbar, y corregir solo lo que falle.
6. **Verificación.** Recorrer los criterios en Chrome con los anchos indicados y en un teléfono en las dos orientaciones.

## Criterios de aceptación

- [ ] `flutter analyze` termina sin problemas y `flutter test` pasa.
- [ ] Los tests unitarios cubren el corte en 599 y 600 px, las columnas, el índice visible y la posición del scroll.

**En Chrome**, con ventanas de 360, 599, 600, 960 y 1440 px de ancho:

- [ ] A 360 y 599 px, el listado muestra filas y el detalle, una columna.
- [ ] A 600, 960 y 1440 px, el listado muestra el grid y el detalle, dos columnas con la ficha a la izquierda.
- [ ] En ningún ancho hay desbordes, errores en consola ni desplazamiento horizontal.
- [ ] A 1440 px, el contenido del detalle mide como máximo 960 px y está centrado.
- [ ] La paginación llega a la página siguiente en filas y en grid.
- [ ] En una ventana alta, si la primera página no llena la pantalla, se carga la siguiente sin hacer scroll.
- [ ] Al cruzar los 600 px a mitad de la lista, el primer Pokémon visible antes del cambio sigue visible.
- [ ] Al cruzar de ida y vuelta sin hacer scroll, se muestra la misma posición que al principio.
- [ ] Al abrir un detalle y volver sin cambiar el ancho, la lista está en la misma posición.
- [ ] Al cambiar el ancho en el detalle y volver, el Pokémon del ancla sigue visible.
- [ ] Las filas y las tarjetas muestran el efecto de hover y el cursor de mano.
- [ ] El listado y el detalle muestran scrollbar y responden a la rueda también en los márgenes.

**En un teléfono**, en vertical y en horizontal:

- [ ] El listado y el detalle se pueden recorrer hasta el final.
- [ ] Nada queda bajo el notch ni bajo los gestos del sistema, en las dos orientaciones horizontales.
- [ ] Al girar a mitad de la lista, el primer Pokémon visible sigue visible.
- [ ] Al girar en el detalle y volver, el Pokémon del ancla sigue visible.
- [ ] El layout corresponde al ancho disponible en cada orientación.
- [ ] Con el tamaño de texto del sistema al máximo, las filas y el detalle no se desbordan.
- [ ] El skeleton y los mensajes de error con **Retry** se ven completos en horizontal.

**Código:**

- [ ] El número 600 del corte solo aparece en `breakpoints.dart`.
- [ ] No cambia ningún archivo de `data/`, `domain/`, `presentation/cubits/` ni `lib/core/router/`.
- [ ] No hay funciones ni métodos que devuelvan widgets, como pide `CLAUDE.md`.

## Decisiones

- **Sí:** filas en angosto y grid en ancho. Lo eligió el usuario, porque son dos layouts claramente distintos. El costo es un widget de fila, otro skeleton y conservar la posición entre layouts. **No:** dejar solo columnas automáticas ni cambiar únicamente tamaños y espacios.
- **Sí:** el grid sigue como hoy, sin ancho máximo. Más ancho significa más columnas.
- **Sí:** un solo corte en 600 px. **No:** layouts distintos para tablet y escritorio.
- **Sí:** el ancho manda, así que muchos teléfonos en horizontal usan el layout ancho. **No:** decidir por el lado más corto del dispositivo.
- **Sí:** ficha a la izquierda y datos a la derecha, con 960 px como máximo. **No:** dejar solo la imagen a la izquierda ni fijar la columna izquierda.
- **Sí:** conservar el primer Pokémon visible al cambiar el ancho. Lo eligió el usuario. **No:** aceptar que la lista salte al girar o al redimensionar.
- **Sí:** la fila muestra imagen, nombre y número. **No:** una flecha.
- **Sí:** el cálculo de la posición está en una clase de Dart sin widgets, para poder probarlo con tests unitarios.
- **Sí:** filas de altura fija, porque permite calcular la posición de cualquier fila sin haberla dibujado.
- **No:** soporte de teclado por ahora. Lo decidió el usuario. En el README se anota como pendiente.
- **No:** widget tests. Lo decidió el usuario; el enunciado no los pide. En el README se explica qué se probó y qué se probaría después.
- **Sí:** hover, cursor y scrollbar se verifican antes de escribir código para ellos.

## Riesgos

| Riesgo | Mitigación |
|---|---|
| El cálculo del grid no coincide con el de Flutter y la posición restaurada queda corrida, también si una versión futura cambia el delegate | Usar los mismos valores en el cálculo y en el delegate, y comprobar la posición en varios anchos. |
| Una lista tapada por el detalle no se dibuja, así que el ajuste podría hacerse sin medidas, como el error de la SPEC 03 | Ajustar la posición solo cuando el listado tenga medidas, y probar el cambio de ancho con el detalle abierto. |
| Ajustar la posición cambia el ancla o dispara una carga de más | El ancla solo cambia cuando el usuario se desplaza. La carga adicional ya ignora llamadas repetidas. |
| Redimensionar la ventana produce muchos cambios de ancho seguidos | El cálculo es simple y siempre parte de la misma ancla. Probarlo arrastrando el borde de la ventana. |
| Sin widget tests, un cambio futuro puede romper un layout sin que falle ningún test | Se acepta. Se verifica a mano y se explica en el README. |
| El texto ampliado no cabe en una fila de altura fija | La altura de la fila crece con el tamaño del texto, y hay un criterio que lo prueba. |

## Lo que **no** incluye esta spec

- Teclado ni foco visible.
- Widget tests.
- Master-detail, más cortes de ancho ni cambios de tema.
- README.

Cada uno que llegue a hacerse va en su propia spec.
