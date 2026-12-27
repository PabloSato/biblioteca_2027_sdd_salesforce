# Task 04 — Campos de edición y copia compartidos (`editionFields`)

Branch: feat/new-edition-screen
Depends on: 03
Next: 05

## Objective

Sacar de `newBook` los campos de «Edición y copia» (portada, nombre, URL, ISBN, páginas,
tipo, Idiomas, colección y nº, y la ubicación) con sus comprobaciones a un componente
propio, `editionFields`, y usarlo en `newBook`, sin cambiar lo que «Nuevo libro» hace ni
cómo se ve.

## Context

- Es una extracción: campos, opciones iniciales («Elige un tipo», «Sin colección»), valor
  inicial de Idiomas («Español», `Spanish`, en Seleccionados), vista previa de portada
  («Sin portada» sin URL o si la imagen no carga), nº en la colección deshabilitado y
  vacío sin colección, marcas y mensajes de error y aspecto quedan exactamente como hoy.
- Se queda en `newBook`, fuera del componente: la tarjeta y su título, la casilla «Añadir
  una edición con su copia», la nota «Se guardará solo el libro, sin ejemplar.», la línea
  «Libro: … (ya guardado)» de «Corregir la edición», la barra y el envío a la org.
- Dentro, Idiomas es `c-dual-list` (tarea 01), la ubicación es `c-copy-location` (tarea 03)
  y «Nueva colección» abre `c-create-dialog` (tarea 02). La colección creada entra en la
  lista en el orden recibido y queda elegida.
- En «Nuevo libro» los valores no se pueden perder en dos casos que ya tienen test: al
  desmarcar y volver a marcar la casilla, y al pasar de «Guardado a medias» a «Corregir la
  edición». Cómo se consigue lo decide el ejecutor.
- Textos de `validate()`, en este orden:
  - `missing`: «nombre de la edición» (vacío o solo espacios), «páginas» (vacío),
    «tipo de edición» (sin elegir), «ubicación de la copia» (sin balda).
  - `formats`: «Las páginas deben ser un número entero mayor que 0.» (con valor y no
    entero mayor que 0), «El nº en la colección debe ser un número entero mayor que 0.»
    (con colección, con valor y no entero mayor que 0).
  - Mensajes bajo cada campo: «Falta el nombre de la edición.», «Faltan las páginas.» o el
    de formato de páginas, «Falta el tipo de edición.», el de formato del nº en la
    colección, y el de ubicación (tarea 03). La marca de un campo desaparece al cambiarlo.
  - Lo que el navegador no puede leer como número en Páginas o Nº cuenta como vacío.
- `getEdition()` devuelve lo mismo que `newBook` envía hoy: `Name`, `Cover_URL__c` (tal
  cual, `null` si vacía), `ISBN__c` (sin guiones ni espacios, `null` si queda vacío; una
  «x» minúscula no se convierte),
  `Pages__c` (número), `Edition_Type__c`, `Languages__c` (en el orden de la metadata,
  unidos por `;`, `null` si no hay), `Collection__c` (`null` sin colección) y
  `Collection_Number__c` (número, `null` sin colección o sin valor).
- `fill()` lo usa Google Books: cada valor presente sustituye el del campo y quita su
  marca; los que faltan dejan el campo como estaba. `language` solo se aplica si es una de
  las opciones de Idiomas, y entonces Seleccionados queda solo con él.
- Tests Jest (decisión del propietario): pasan a `editionFields.test.js` los de los campos
  y sus comprobaciones. Candidatos: la parte de campos de «shows the edition card with its
  initial values», «previews the cover and falls back to «Sin portada»…», «enables the
  collection number with a collection and empties it without one», la parte de edición de
  «lists what is missing from the edition…» y «rejects pages and collection number that
  are not a whole number above 0…», y la de colección de «clears the error mark of the field
  when the new value is chosen». En `newBook.test.js` se quedan los de conexión: casilla,
  «Corregir la edición», lo enviado a `saveBook` / `saveEdition` (ISBN limpio, idiomas en
  orden, `null`), el orden del «Falta: …» con título y saga delante, y lo que rellena
  Google. El ejecutor propone el reparto exacto en el Gate A.

## Files to read

- `force-app/main/default/lwc/newBook/` (bundle entero y `__tests__/newBook.test.js`) — lo cambia; de aquí salen los campos y sus tests.
- `force-app/main/default/lwc/dualList/` — lo usa para Idiomas (tarea 01).
- `force-app/main/default/lwc/createDialog/` — lo usa para «Nueva colección» (tarea 02).
- `force-app/main/default/lwc/copyLocation/` — lo usa para la ubicación (tarea 03); modelo de componente extraído y de su test.
- `force-app/main/default/classes/NewBookController.cls` — forma de `FormData` y `Option`; no se cambia.

## Work order

### Piezas

- **LWC `editionFields`** (nuevo, `isExposed` false). API pública:
  - `@api editionTypes`, `@api languages`, `@api collections`, `@api houses`,
    `@api rooms`, `@api bookcases`, `@api shelves` — listas tal como las da `getFormData`.
  - `@api disabled` — deshabilita todos los «Nueva» (mientras se guarda).
  - `@api dialogNote` — nota de todos sus diálogos.
  - `@api validate()` — marca los campos y devuelve `{ missing: String[], formats: String[] }`
    (ver Context).
  - `@api getEdition()` — devuelve `{ edition, shelfId }` (ver Context; `shelfId` `null`
    sin balda).
  - `@api fill(values)` — `values` = `{ name, pages, coverUrl, isbn, language }`, todos
    opcionales (ver Context).
- **`newBook`**: usa `c-edition-fields`; sus propios campos y comprobaciones de edición se
  quitan.

### Jest — agente principal

`editionFields.test.js` nuevo con los tests movidos (E1–E5) y `newBook.test.js` sin ellos.
Comando, anunciado antes:
`npx sfdx-lwc-jest -- force-app/main/default/lwc/editionFields force-app/main/default/lwc/newBook`.

### Existing tests to adjust

`newBook.test.js`: los tests movidos salen; los que se quedan solo cambian cómo encuentran
los elementos dentro de `c-edition-fields`, nunca lo que comprueban.

## Definition of done

**Automatic checks (agent verifies, in order):**

`editionFields.test.js` (Jest):

- [ ] E1 — Al montar: Nombre, URL, ISBN y Páginas vacíos; «Elige un tipo» y los tipos
      recibidos en su orden; Idiomas con «Español» en Seleccionados y el resto en
      Disponibles en su orden; «Sin colección» y las colecciones recibidas; Nº en la
      colección deshabilitado y vacío; «Sin portada».
- [ ] E2 — Con URL se ve la imagen; si la imagen falla, «Sin portada». Elegir colección
      habilita el Nº; volver a «Sin colección» lo vacía y lo deshabilita.
- [ ] E3 — `validate()` con todo vacío devuelve `missing` = `["nombre de la edición",
    "páginas", "tipo de edición", "ubicación de la copia"]` y `formats` vacío, con cada
      campo en rojo y su mensaje. Con páginas «0» y nº en la colección «2.5» devuelve los
      dos mensajes de formato en ese orden. Cambiar un campo quita su marca.
- [ ] E4 — `getEdition()` con ISBN «978-84-376 0494-7», Idiomas «Inglés» y «Español»
      elegidos en ese orden y sin colección devuelve `ISBN__c` «9788437604947»,
      `Languages__c` en el orden de la metadata, `Collection__c` y `Collection_Number__c`
      `null`, y la balda elegida; sin idiomas, `Languages__c` `null`.
- [ ] E5 — `fill()` con `name`, `pages` y `coverUrl` los sustituye y quita sus marcas; deja
      ISBN, tipo, colección e Idiomas como estaban. Con un `language` que está entre las
      opciones, Seleccionados queda solo con él; con uno que no está, no cambia.

`newBook.test.js` (Jest):

- [ ] Los tests que se quedan siguen en verde sin cambiar sus comprobaciones.
- [ ] `npx sfdx-lwc-jest -- force-app/main/default/lwc/editionFields force-app/main/default/lwc/newBook`
      en verde, leída la salida entera.

Gates:

- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-deploy.sh` green: deployed to `biblioteca` with the task's Apex tests passing.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

## Out of scope for this task

- La tarjeta de Google Books (tarea 05).
- `NewBookController` y `BookService`: no se tocan.
