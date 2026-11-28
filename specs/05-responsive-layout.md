# SPEC 05 — Responsive y orientación horizontal

> **Estado:** Implementado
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
- Desplazamiento vertical y safe areas en las dos orientaciones.
- En web: hover, cursor de mano, scrollbar y scroll conservado al volver del detalle.
- Tests unitarios del corte.

**Fuera de alcance (para specs futuras):**

- Soporte de teclado: Tab, Enter, Esc, flechas, AvPag y foco visible. No se desactiva lo que Flutter haga por defecto, pero no se exige ni se prueba.
- Widget tests.
- Master-detail y navegación entre detalles.
- Más cortes de ancho, o layouts distintos para tablet y escritorio.
- Cambiar el grid actual, o limitar su ancho en monitores grandes.
- Cambios de colores, tipografía o tema.
- Conservar el scroll después de cerrar la app o recargar la web.
- Conservar el Pokémon visible cuando cambia el ancho. Al cambiar de layout o de columnas, la lista puede mostrar otros Pokémon.
- README (SPEC 06).

No cambian `data/`, `domain/`, los Cubits, los estados ni las rutas.

## Modelo de datos

No hay datos nuevos ni nada que se guarde. Solo se agrega el corte.

```dart
// lib/core/layout/breakpoints.dart
const wideLayoutBreakpoint = 600.0;
bool isWideLayout(double width);          // width >= wideLayoutBreakpoint
```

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

### Posición del scroll

- Si el ancho no cambia, al volver del detalle se conserva la posición, como hoy.
- Si cambia el ancho, por ejemplo al girar el teléfono, redimensionar la ventana o cruzar los 600 px, la lista puede mostrar otros Pokémon. No se corrige.
- Un cambio de ancho no debe producir errores ni vaciar la lista, tampoco con un detalle abierto.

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

1. **Corte.** Crear `breakpoints.dart`, con sus tests unitarios en 599 y 600 px. La app todavía no lo usa.
2. **Detalle ancho.** `PokemonDetailView` elige una o dos columnas según el ancho. Prueba manual: en Chrome, cambiar el ancho alrededor de 600 px.
3. **Filas del listado.** Crear `PokemonRow` y el skeleton de filas. El listado y el skeleton eligen filas o grid según el ancho. `PokemonGrid` pasa a llamarse `PokemonCollection`, porque ya no es solo un grid. Prueba manual: la paginación funciona en los dos layouts.
4. **Horizontal y ratón.** Revisar safe areas, desplazamiento, hover, cursor y scrollbar, y corregir solo lo que falle.
5. **Verificación.** Recorrer los criterios en Chrome con los anchos indicados y en un teléfono en las dos orientaciones.

## Criterios de aceptación

- [ ] `flutter analyze` termina sin problemas y `flutter test` pasa.
- [ ] Los tests unitarios cubren el corte en 599 y 600 px.

**En Chrome**, con ventanas de 360, 599, 600, 960 y 1440 px de ancho:

- [ ] A 360 y 599 px, el listado muestra filas y el detalle, una columna.
- [ ] A 600, 960 y 1440 px, el listado muestra el grid y el detalle, dos columnas con la ficha a la izquierda.
- [ ] En ningún ancho hay desbordes, errores en consola ni desplazamiento horizontal.
- [ ] A 1440 px, el contenido del detalle mide como máximo 960 px y está centrado.
- [ ] La paginación llega a la página siguiente en filas y en grid.
- [ ] En una ventana alta, si la primera página no llena la pantalla, se carga la siguiente sin hacer scroll.
- [ ] Al abrir un detalle y volver sin cambiar el ancho, la lista está en la misma posición.
- [ ] Al cruzar los 600 px a mitad de la lista, también con un detalle abierto, no hay errores y la lista se sigue pudiendo recorrer.
- [ ] Las filas y las tarjetas muestran el efecto de hover y el cursor de mano.
- [ ] El listado y el detalle muestran scrollbar y responden a la rueda también en los márgenes.

**En un teléfono**, en vertical y en horizontal:

- [ ] El listado y el detalle se pueden recorrer hasta el final.
- [ ] Nada queda bajo el notch ni bajo los gestos del sistema, en las dos orientaciones horizontales.
- [ ] Al girar a mitad de la lista o en el detalle, no hay errores y la lista se sigue pudiendo recorrer.
- [ ] El layout corresponde al ancho disponible en cada orientación.
- [ ] Con el tamaño de texto del sistema al máximo, las filas y el detalle no se desbordan.
- [ ] El skeleton y los mensajes de error con **Retry** se ven completos en horizontal.

**Código:**

- [ ] El número 600 del corte solo aparece en `breakpoints.dart`.
- [ ] No cambia ningún archivo de `data/`, `domain/`, `presentation/cubits/` ni `lib/core/router/`.
- [ ] No hay funciones ni métodos que devuelvan widgets, como pide `CLAUDE.md`.

## Decisiones

- **Sí:** filas en angosto y grid en ancho. Lo eligió el usuario, porque son dos layouts claramente distintos. El costo es un widget de fila y otro skeleton. **No:** dejar solo columnas automáticas ni cambiar únicamente tamaños y espacios.
- **Sí:** el grid sigue como hoy, sin ancho máximo. Más ancho significa más columnas.
- **Sí:** un solo corte en 600 px. **No:** layouts distintos para tablet y escritorio.
- **Sí:** el ancho manda, así que muchos teléfonos en horizontal usan el layout ancho. **No:** decidir por el lado más corto del dispositivo.
- **Sí:** ficha a la izquierda y datos a la derecha, con 960 px como máximo. **No:** dejar solo la imagen a la izquierda ni fijar la columna izquierda.
- **No:** conservar el Pokémon visible al cambiar el ancho. Lo decidió el usuario durante la implementación, después de ver el cálculo que requería, y reemplaza su decisión anterior. El enunciado no lo pide.
- **Sí:** la fila muestra imagen, nombre y número. **No:** una flecha.
- **No:** soporte de teclado por ahora. Lo decidió el usuario. En el README se anota como pendiente.
- **No:** widget tests. Lo decidió el usuario; el enunciado no los pide. En el README se explica qué se probó y qué se probaría después.
- **Sí:** hover, cursor y scrollbar se verifican antes de escribir código para ellos.

## Riesgos

| Riesgo | Mitigación |
|---|---|
| Cambiar de filas a grid mientras la lista está tapada por el detalle podría producir un error, como el de la SPEC 03 | Hay un criterio que prueba el cambio de ancho con el detalle abierto. |
| Al cambiar de layout la lista salta a otros Pokémon, y puede cargar otra página si queda cerca del final | Se acepta. |
| Sin widget tests, un cambio futuro puede romper un layout sin que falle ningún test | Se acepta. Se verifica a mano y se explica en el README. |
| El texto ampliado no cabe en una fila de altura fija | La altura de la fila crece con el tamaño del texto, y hay un criterio que lo prueba. |

## Lo que **no** incluye esta spec

- Teclado ni foco visible.
- Widget tests.
- Master-detail, más cortes de ancho ni cambios de tema.
- README.

Cada uno que llegue a hacerse va en su propia spec.
