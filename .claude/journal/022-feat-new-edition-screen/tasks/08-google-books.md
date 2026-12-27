# Task 08 — Rellenar con el ISBN (Google Books) en «Nueva edición»

Branch: feat/new-edition-screen
Depends on: 07
Next: 09

## Objective

Añadir a `newEdition` la tarjeta de Google Books (`isbnLookup`), que rellena la edición y,
sin libros elegidos, propone el libro en el buscador.

## Context

- La tarjeta va arriba, encima de las dos columnas, como en la maqueta. Consulta con
  `NewBookController.searchIsbn` a través de `isbnLookup` (decisión del propietario: se
  reutiliza sin cambios; si Google devuelve varios resultados, ya usa el primero).
- Textos de esta pantalla para `isbnLookup`:
  - encontrado: «Datos rellenados. Revísalos y elige el libro: no se guarda nada hasta que
    pulses «Guardar».»
  - no encontrado: «Google Books no conoce este ISBN. Rellena la edición a mano.»
  - error: «Google Books no responde. Puedes intentarlo otra vez o rellenar la edición a
    mano.»
- El ISBN no se valida antes de buscar. En «no encontrado» y «error» no cambia nada.
- Nunca toca: los libros elegidos, Tipo de edición, Idiomas (aunque Google traiga idioma:
  se elige a mano), Colección, Nº en la colección ni la ubicación. Nunca elige un libro.

## Files to read

- `force-app/main/default/lwc/newEdition/` (bundle y `__tests__/newEdition.test.js`) — lo cambia (tareas 06–07).
- `force-app/main/default/lwc/isbnLookup/` — lo usa (tarea 05): API pública y su test.
- `force-app/main/default/lwc/editionFields/editionFields.js` — contrato de `value` (tarea 04).
- `force-app/main/default/classes/NewBookController.cls` — forma de `IsbnResult`; no se cambia.

## Work order

### Piezas

- **`newEdition`**: usa `c-isbn-lookup` con los textos de esta pantalla y, en su evento
  `found`, escribe en el `value` de `c-edition-fields` lo que Google trae y hace la
  propuesta de libro.

### Jest — agente principal

Amplía `newEdition.test.js` con N14–N16. Lo esperado sale de este documento. Comando,
anunciado antes: `npx sfdx-lwc-jest -- force-app/main/default/lwc/newEdition`.

### Existing tests to adjust

Ninguno.

## Definition of done

**Automatic checks (agent verifies, in order):**

Pantalla (`newEdition.test.js`, Jest):

- [ ] N14 — La tarjeta «Rellenar con el ISBN (Google Books)» está arriba y recibe los tres
      textos de esta pantalla; mientras se guarda, recibe `disabled`.
- [ ] N15 — Con `found` (título «La Isla del Tesoro», páginas 320, portada e ISBN
      «9788437604947», idioma `English`), el `value` de `c-edition-fields` pasa a tener
      `name` «La Isla del Tesoro», `pages` «320», la portada en `coverUrl` e `isbn`
      «9788437604947»; `languages` y el resto siguen como estaban. Sin páginas en la
      respuesta, `pages` sigue como estaba.
- [ ] N16 — Sin libros elegidos, el título de Google se escribe en «Buscar por título o
      autor» y se llama a `searchBooks` con él; no se elige ningún libro. Con algún libro
      elegido, el buscador no cambia y no se llama a `searchBooks`. Sin título, el buscador
      no cambia.
- [ ] Los tests Jest de las tareas 06–07 siguen en verde.
- [ ] `npx sfdx-lwc-jest -- force-app/main/default/lwc/newEdition` en verde, leída la
      salida entera.

Gates:

- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-deploy.sh` green: deployed to `biblioteca` with the task's Apex tests passing.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

## Out of scope for this task

- `docs/behaviour/` (tarea 09).
- `isbnLookup`, `editionFields` y `NewBookController`: no se tocan.
