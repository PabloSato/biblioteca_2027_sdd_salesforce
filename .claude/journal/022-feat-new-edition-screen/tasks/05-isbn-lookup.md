# Task 05 — Tarjeta de Google Books compartida (`isbnLookup`)

Branch: feat/new-edition-screen
Depends on: 04
Next: 06

## Objective

Sacar de `newBook` la tarjeta «Rellenar con el ISBN (Google Books)» (campo, «Buscar» y
mensajes) a un componente propio, `isbnLookup`, que consulta con
`NewBookController.searchIsbn`, y usarlo en `newBook`, sin cambiar lo que «Nuevo libro»
hace ni cómo se ve.

## Context

- Es una extracción: campo vacío al abrir, «Buscar» e Intro, «Buscando…» con el botón
  deshabilitado, cajas de mensaje (azul claro para el encontrado, naranja claro para el
  resto), y aspecto quedan exactamente como hoy.
- El mensaje de campo vacío («Escribe un ISBN para buscar.») es igual en las dos pantallas.
  Los otros tres cambian según la pantalla, por eso son propiedades. En «Nuevo libro»:
  - encontrado: «Datos rellenados. Revísalos: no se guarda nada hasta que pulses
    «Guardar».»
  - no encontrado: «Google Books no conoce este ISBN. Rellena el libro a mano.»
  - error: «Google Books no responde. Puedes intentarlo otra vez o rellenar el libro a
    mano.»
- Qué se rellena con lo encontrado es de quien usa el componente (en `newBook`: título,
  subtítulo, sinopsis, autores, la casilla y el `value` de `editionFields`, con las reglas
  de la tarea 04).
- `searchIsbn` devuelve `status` `FOUND`, `NOT_FOUND` o cualquier otro (error). Cada
  mensaje sustituye al anterior y se queda hasta la siguiente búsqueda; al empezar una
  búsqueda se borra. Una respuesta que llega después de desmontar el componente o de otra
  búsqueda se descarta.
- La caja de mensajes conserva `aria-live="polite"` y `data-id="google-message"`, no
  `role="status"` (lo usa la barra inferior; decisión de la rama 021).
- Tests Jest (decisión del propietario): pasan a `isbnLookup.test.js` «shows the card with
  an empty field and «Buscar», and does not search an empty field», «searches with what was
  typed from «Buscar» and from Intro, and waits with «Buscando…»» y la parte de mensajes de
  «changes nothing and says why when Google does not know the ISBN or does not answer». En
  `newBook.test.js` se quedan los de lo que se rellena y los de conexión (textos de «Nuevo
  libro», tarjeta oculta al corregir, «Buscar» deshabilitado mientras guarda). El
  ejecutor propone el reparto exacto en el Gate A.

## Files to read

- `force-app/main/default/lwc/newBook/` (bundle entero y `__tests__/newBook.test.js`) — lo cambia; de aquí sale la tarjeta y sus tests.
- `force-app/main/default/lwc/editionFields/` — modelo de componente extraído y de su test (tarea 04).
- `force-app/main/default/classes/NewBookController.cls` — lo llama (`searchIsbn`, `IsbnResult`); no se cambia.

## Work order

### Piezas

- **LWC `isbnLookup`** (nuevo, `isExposed` false). API pública:
  - `@api disabled` — deshabilita «Buscar» (mientras se guarda).
  - `@api foundMessage`, `@api notFoundMessage`, `@api errorMessage` — textos de cada caso.
  - Evento `found` con `detail` = el `IsbnResult` de `searchIsbn`, solo con `FOUND`.
- **`newBook`**: usa `c-isbn-lookup` con los textos de «Nuevo libro»; su propia búsqueda se
  quita.

### Jest — agente principal

`isbnLookup.test.js` nuevo con los tests movidos (I1–I3) y `newBook.test.js` sin ellos.
Comando, anunciado antes:
`npx sfdx-lwc-jest -- force-app/main/default/lwc/isbnLookup force-app/main/default/lwc/newBook`.

### Existing tests to adjust

`newBook.test.js`: los tests movidos salen; los que se quedan solo cambian cómo encuentran
los elementos dentro de `c-isbn-lookup`, nunca lo que comprueban.

## Definition of done

**Automatic checks (agent verifies, in order):**

`isbnLookup.test.js` (Jest):

- [ ] I1 — Al montar, campo «Rellenar con el ISBN (Google Books)» vacío y «Buscar»
      habilitado, sin mensaje. Con el campo vacío o solo espacios, «Buscar» no llama a
      `searchIsbn` y muestra en naranja «Escribe un ISBN para buscar.».
- [ ] I2 — «Buscar» o Intro llaman a `searchIsbn` con lo escrito, tal cual; mientras
      busca, el botón está deshabilitado y dice «Buscando…»; al terminar vuelve a
      «Buscar». Con `disabled`, «Buscar» está deshabilitado.
- [ ] I3 — Con `FOUND` lanza `found` con el resultado y muestra `foundMessage` en azul;
      con `NOT_FOUND`, `notFoundMessage` en naranja; con otro estado o promesa rechazada,
      `errorMessage` en naranja. En estos dos casos no lanza `found`.

`newBook.test.js` (Jest):

- [ ] Los tests que se quedan siguen en verde sin cambiar sus comprobaciones.
- [ ] `npx sfdx-lwc-jest -- force-app/main/default/lwc/isbnLookup force-app/main/default/lwc/newBook`
      en verde, leída la salida entera.

Gates:

- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-deploy.sh` green: deployed to `biblioteca` with the task's Apex tests passing.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

## Out of scope for this task

- `newEdition` (tareas 06–08).
- `NewBookController`: no se toca.
