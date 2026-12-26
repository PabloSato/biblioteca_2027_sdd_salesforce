# Task 04 — Corregir la edición

Branch: feat/new-book-screen
Depends on: 03
Next: 05
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

Añadir el botón «Corregir la edición» al bloque «Edición y copia» de «Guardado a medias»
y el modo de la pantalla que crea la edición pendiente con
`NewBookController.saveEdition`, que llama a `BookService.createEdition`.

## Context (spec slice)

Copiado del spec (`021-spec.md`). El ejecutor no necesita abrir el spec.

- En «Guardado a medias», el bloque «Edición y copia» termina con el botón «Corregir la
  edición».
- «Corregir la edición» vuelve al formulario mostrando solo la tarjeta «Edición y copia»,
  con todos sus valores tal como estaban (nombre, URL de portada, ISBN, páginas, tipo,
  idiomas, colección, nº en la colección y ubicación).
  - Sin la casilla «Añadir una edición con su copia»: aquí siempre se crea la edición.
  - Sin las tarjetas de Google Books, Libro y Autores; en su lugar, arriba, la línea
    «Libro: {título} (ya guardado)».
  - Título de la pantalla: Edición de «{Título}» (título entre comillas angulares).
  - Los botones «Nueva» de colección y ubicación funcionan igual que en el alta (llegan en
    la tarea 05).
- «Guardar» aplica las comprobaciones de la edición (nombre de la edición, páginas, tipo
  de edición, nº en la colección, ubicación de la copia, con su «Falta: …», sus frases de
  formato y los campos en rojo, igual que en el alta) y después crea, todo o nada, la
  edición, su Libro-Edición con ese libro y la copia en la balda elegida.
  - Si sale bien, se abre la ficha del libro.
  - Si la org lo rechaza, no queda nada de la edición; sigue el formulario con los mensajes
    de la org en rojo en la barra, y se puede corregir y reintentar sin límite.
- Mientras guarda: «Guardar» deshabilitado y con «Guardando…»; «Cancelar» deshabilitado;
  un doble clic no crea la edición dos veces. Los campos no se bloquean.
- «Cancelar» abre la ficha del libro, sin crear la edición.
- {Título} es el título tal como lo guardó la org (el `bookName` de `saveBook`).
- Decisión de la fase 2: si `saveEdition` falla sin respuesta de la org, la barra dice en
  rojo «No se ha podido guardar. Inténtalo de nuevo.».
- Restricción: «Corregir la edición» crea la edición todo o nada (comportamiento actual de
  `BookService.createEdition`).

### Lo que ya existe (tareas 01–03)

- `NewBookController.saveBook` devuelve `bookId`, `bookName` y `editionErrors`.
- `newBook`: «Guardado a medias» con el bloque «Edición y copia» (sin botón); tarjeta
  «Edición y copia» con sus comprobaciones.

## Files to read

- `force-app/main/default/classes/BookService.cls` — lo llama `saveEdition` (`createEdition`, `EditionResult`).
- `force-app/main/default/classes/NewBookController.cls` — lo cambia.
- `force-app/main/default/classes/NewBookControllerTest.cls` — lo amplía `test-writer` (solo él la abre).
- `force-app/main/default/lwc/newBook/` (todo el bundle y `__tests__/newBook.test.js`) — lo cambia.
- `.claude/journal/021-feat-new-book-screen/example/Guardado a medias@2x.png` — botón «Corregir la edición».

## Work order

Orden: stub de `saveEdition` → tests de Apex (`test-writer`) → red → implementación → LWC
y Jest.

### Piezas

- **`NewBookController`**:
  - `public class EditionSaveResult` con `@AuraEnabled Id editionId` y
    `List<String> errors` (nunca null).
  - `@AuraEnabled public static EditionSaveResult saveEdition(Edition__c edition, Id bookId, Id shelfId)`:
    llama a `BookService.createEdition(edition, new List<Id>{ bookId }, shelfId)` y
    traduce su resultado.
- **`newBook`**: el modo «Corregir la edición». Envía el mismo `Edition__c` que el alta
  (mismas reglas de ISBN e idiomas de la tarea 03), el `bookId` guardado y la balda.

### Tests de Apex — `test-writer`

En **`NewBookControllerTest`**, un test nuevo por criterio C13–C14. Es cableado sobre
`BookService.createEdition`, que ya tiene sus tests: no se repiten sus reglas.

### Existing tests to adjust

Ninguno.

### Red esperado (`scripts/gates/run-red.sh`)

El stub devuelve un `EditionSaveResult` vacío sin llamar a `BookService`.

| Test (criterio)         | Esperado en red     | Por qué                                     |
| ----------------------- | ------------------- | ------------------------------------------- |
| C13 — edición creada    | Rojo en la aserción | El stub no crea nada.                       |
| C14 — edición rechazada | Rojo en la aserción | El stub no devuelve los mensajes de la org. |

### Jest — agente principal

Amplía `newBook.test.js` con J31–J36 y el mock de `saveEdition`. Lo esperado sale de este
documento. Comando, anunciado antes:
`npx sfdx-lwc-jest -- force-app/main/default/lwc/newBook`.

## Definition of done

**Automatic checks (agent verifies, in order):**

Controlador (`NewBookControllerTest`):

- [ ] C13 — `saveEdition` con un libro que ya existe, una edición válida y una balda:
      `editionId` con valor y `errors` vacío; existen la edición, su Libro-Edición con ese
      libro y la copia en la balda.
- [ ] C14 — `saveEdition` con un ISBN mal formado: `editionId` null; `errors` contiene el
      mensaje de `ISBN_Format`; no queda ninguna edición ni copia.

LWC (`newBook.test.js`, Jest):

- [ ] J31 — En «Guardado a medias» con edición fallida, el bloque «Edición y copia» tiene
      «Corregir la edición». Sin edición fallida (solo autores) no lo tiene.
- [ ] J32 — Al pulsarlo: título Edición de «La Isla»; línea «Libro: La Isla (ya
      guardado)»; solo la tarjeta «Edición y copia», sin casilla y sin tarjetas «Libro» ni
      «Autores»; todos los valores de edición, idiomas, colección y ubicación como
      estaban.
- [ ] J33 — Comprobaciones: con páginas vacías y sin balda, «Falta: páginas, ubicación de
      la copia.» y los campos en rojo; `saveEdition` no se llama.
- [ ] J34 — Envío y éxito: `saveEdition` recibe la edición (ISBN sin guiones), el
      `bookId` y la balda; con `editionId`, navega a la ficha del libro.
- [ ] J35 — Rechazo: con `errors`, la barra muestra los mensajes en rojo y el formulario
      sigue; un segundo «Guardar» corregido vuelve a llamar a `saveEdition`. Si la promesa
      se rechaza: «No se ha podido guardar. Inténtalo de nuevo.».
- [ ] J36 — Mientras guarda, «Guardar» («Guardando…») y «Cancelar» deshabilitados; un
      segundo clic no vuelve a llamar. «Cancelar» navega a la ficha del libro sin llamar
      a `saveEdition`.
- [ ] Los tests Jest de las tareas 01–03 siguen en verde.
- [ ] `npx sfdx-lwc-jest -- force-app/main/default/lwc/newBook` en verde, leída la salida
      entera.

Gates:

- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-deploy.sh` green: deployed to `biblioteca` with the task's Apex tests passing.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

## Out of scope for this task

- Botones «Nueva» (tarea 05); Google Books (tarea 06); `docs/behaviour/` (tarea 07).
- `BookService`: no se toca.
