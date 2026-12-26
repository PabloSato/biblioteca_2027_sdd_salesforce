# Task 06 — Rellenar con el ISBN (Google Books)

Branch: feat/new-book-screen
Depends on: 05
Next: 07
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

Añadir a `newBook` la tarjeta «Rellenar con el ISBN (Google Books)», que rellena la
pantalla con `NewBookController.searchIsbn`. `searchIsbn` consulta `GoogleBooksService`,
lee la respuesta y busca los autores en la org. Si un autor no está en la org, la
pantalla lo propone.

## Context (spec slice)

Copiado del spec (`021-spec.md`). El ejecutor no necesita abrir el spec.

### Tarjeta y búsqueda

- Tarjeta superior, entre el título de la pantalla y las tarjetas «Libro»/«Edición y
  copia»: campo «Rellenar con el ISBN (Google Books)», vacío al abrir, y botón «Buscar».
  La búsqueda usa la consulta de ISBN existente (`GoogleBooksService`).
- Si Google devuelve varios resultados se usa el primero.
- Pulsar «Buscar» o Intro en el campo lanza la búsqueda. Mientras busca, el botón está
  deshabilitado y dice «Buscando…». El ISBN no se valida antes de buscar.
- Mensajes, debajo del campo, en la tarjeta (cada uno sustituye al anterior y se queda
  hasta la siguiente búsqueda):
  - Campo vacío o solo espacios: no se llama a Google; caja naranja clara con «Escribe un
    ISBN para buscar.».
  - Encontrado: se rellena la pantalla; caja azul clara con «Datos rellenados. Revísalos:
    no se guarda nada hasta que pulses «Guardar».».
  - No encontrado: no cambia nada; caja naranja clara con «Google Books no conoce este
    ISBN. Rellena el libro a mano.».
  - Error (sin respuesta, error de Google o respuesta no válida): no cambia nada; caja
    naranja clara con «Google Books no responde. Puedes intentarlo otra vez o rellenar el
    libro a mano.». (Decisión de la fase 2: también si la llamada a la org falla.)
- La tarjeta no se ve en «Corregir la edición».
- Mientras guarda (alta), «Buscar» está deshabilitado.

### Qué rellena

Lo que Google trae sustituye lo que hubiera en ese campo; lo que no trae deja el campo como
estaba.

- Título de Google → «Título» y «Nombre de la edición».
- Subtítulo → «Subtítulo».
- Descripción → «Sinopsis», como texto plano (sin etiquetas HTML).
- Autores → filas de «Autores» (ver abajo).
- Número de páginas → «Páginas».
- Imagen de portada → «URL de portada», siempre con `https://`.
- El ISBN buscado, sin guiones ni espacios → «ISBN» de la edición.
- Idioma → «Idiomas», sustituyendo la selección, solo si es uno de la org: `es` →
  Español, `en` → Inglés, `fr` → Francés, `la` → Latín, `pt` → Portugués. Cualquier otro
  idioma, o ninguno, deja «Idiomas» como estaba.
- Las categorías de Google no se usan.
- Al rellenar se marca la casilla «Añadir una edición con su copia».
- Nunca toca: Estado de lectura, Es cómic, Etiquetas, Saga, Nº en la saga, Universo propio,
  Tipo de edición, Colección, Nº en la colección ni Ubicación de la copia.

### Autores de Google

- Si Google trae al menos uno, todas las filas de «Autores» se sustituyen por una fila por
  autor de Google, en su orden y con rol «Autor»; si no trae ninguno, las filas no cambian.
- Cada nombre se busca entre los autores de la org sin distinguir mayúsculas, tildes ni
  espacios de los extremos (como la regla de nombre único): primero por nombre; si no hay
  ninguno, por alias, solo si exactamente un autor tiene ese alias. Si se encuentra, queda
  elegido en su fila. El nombre de Google no se reordena.
- Si no se encuentra, la fila queda en «Elige un autor» y debajo, en naranja: «Google
  propone «{nombre}», que no está en la biblioteca. Pulsa «Nuevo» para crearlo o elige
  otro.». «Nuevo» en esa fila abre el diálogo con ese nombre escrito en «Nombre \*». El
  aviso desaparece al elegir o crear un autor en esa fila.
- Al guardar, una fila con aviso y sin autor elegido se ignora como cualquier fila vacía.

### Decisiones de la fase 2

- La lectura de la respuesta de Google y la búsqueda de autores se hacen en Apex
  (`searchIsbn`), con `TextNormalizer.normalize`: la misma regla que `Normalized_Name__c`
  y `Normalized_Alias__c`.
- Portada: `imageLinks.thumbnail`, o `imageLinks.smallThumbnail` si no hay. Un `http://`
  inicial pasa a `https://`.
- Colores nuevos de esta tarea en `libraryTheme`: `--library-color-info-background`
  (#e3eefa), `--library-color-warning-background` (#fdebd8) y
  `--library-color-warning-text` (#8a3b00), este último para el aviso del autor propuesto.

### Lo que ya existe

- `GoogleBooksService.searchByIsbn(String isbn)` devuelve `Result` con `status` (`FOUND`,
  `NOT_FOUND`, `KO`), `body` (el JSON de Google sin adaptar), `httpStatusCode` y
  `errorMessage`. Nunca lanza.
- `NewBookController` (tareas 01–05) y `newBook` con todos los campos, el diálogo de autor
  y «Corregir la edición».
- `Author__c.Normalized_Name__c` y `Author__c.Normalized_Alias__c`, calculados con
  `TextNormalizer.normalize` (`RecordNameUniqueness`, `AuthorHandler`).
- **Aviso de la tarea 01:** el `<textarea>` de «Sinopsis» no tiene enlace `value={synopsis}`,
  porque LWC lo avisa como atributo no válido (LWC1057). El campo `synopsis` de `newBook.js`
  se actualiza con lo que escribe el usuario, pero cambiarlo desde código no cambia lo que
  se ve. Para rellenar la Sinopsis con la descripción de Google hay que fijar el valor del
  `textarea` de otra forma (por ejemplo, asignar `value` por JS tras rellenar).

## Files to read

- `force-app/main/default/classes/GoogleBooksService.cls` — lo llama `searchIsbn`.
- `force-app/main/default/classes/TextNormalizer.cls` — `normalize`, para buscar autores.
- `force-app/main/default/classes/AuthorHandler.cls` — cómo se calcula `Normalized_Alias__c`.
- `force-app/main/default/classes/NewBookController.cls` — lo cambia.
- `force-app/main/default/classes/NewBookControllerTest.cls` — lo amplía `test-writer` (solo él la abre).
- `force-app/main/default/lwc/newBook/` (todo el bundle y `__tests__/newBook.test.js`) — lo cambia.
- `force-app/main/default/lwc/libraryTheme/libraryTheme.css` — lo cambia.
- `.claude/journal/021-feat-new-book-screen/example/Nuevo libro-html/Main.dc.html` — valores visuales (tarjeta superior y aviso del autor).

## Work order

Orden: stub de `searchIsbn` → tests de Apex (`test-writer`) → red → implementación →
`libraryTheme`, LWC y Jest. Sin permisos nuevos: `LibraryManager` ya tiene
`GoogleBooksService` y lee `Author__c`.

### Piezas

- **`NewBookController`**:
  - `public class AuthorProposal` con `@AuraEnabled String googleName` y `Id authorId`
    (null si no se encuentra).
  - `public class IsbnResult` con `@AuraEnabled` `String status`, `String title`,
    `String subtitle`, `String description`, `Integer pages`, `String coverUrl`,
    `String isbn`, `String language` y `List<AuthorProposal> authors` (nunca null).
  - `@AuraEnabled public static IsbnResult searchIsbn(String isbn)`:
    - `status`: `NOT_FOUND` y `KO` como `GoogleBooksService`. Con `FOUND` pero sin
      `items[0].volumeInfo` legible, `KO`. Si no, `FOUND`. Con `NOT_FOUND` o `KO` todos
      los datos van null y `authors` vacío.
    - Datos del primer elemento (`items[0].volumeInfo`): `title`, `subtitle`,
      `description` sin etiquetas HTML, `pages` = `pageCount`, `coverUrl` según la
      decisión de la fase 2, `language` = valor API de la org según la tabla del Context
      (null si no está), e `isbn` = el ISBN recibido sin guiones ni espacios. Lo que falta
      o está en blanco va null.
    - `authors`: uno por nombre de `volumeInfo.authors`, en su orden, con `googleName` tal
      cual y `authorId` según la regla del Context (nombre normalizado; si no, alias
      normalizado de exactamente un autor).
- **`newBook`**: la tarjeta y el relleno del Context. «Nuevo» en una fila con aviso abre
  el diálogo de autor de la tarea 05 con `googleName` en «Nombre \*».

### Tests de Apex — `test-writer`

En **`NewBookControllerTest`**, un test nuevo por criterio C20–C26, con `HttpCalloutMock`
(el patrón de `GoogleBooksServiceTest`). Los autores se insertan antes de
`Test.startTest()` y la llamada va dentro, para no mezclar DML y callout. Los estados de
`GoogleBooksService` ya están probados en su clase: aquí solo se prueba la lectura y la
búsqueda de autores.

### Existing tests to adjust

Ninguno.

### Red esperado (`scripts/gates/run-red.sh`)

El stub devuelve un `IsbnResult` con todo null y `authors` vacío, sin llamar a Google.

| Test (criterio)                       | Esperado en red     | Por qué                                |
| ------------------------------------- | ------------------- | -------------------------------------- |
| C20 — lectura del primer resultado    | Rojo en la aserción | El stub no lee nada.                   |
| C21 — campos ausentes y otro idioma   | Rojo en la aserción | `status` del stub es null, no `FOUND`. |
| C22 — `FOUND` sin `items`             | Rojo en la aserción | `status` del stub es null, no `KO`.    |
| C23 — `NOT_FOUND`                     | Rojo en la aserción | `status` del stub es null.             |
| C24 — autor por nombre                | Rojo en la aserción | El stub no trae autores.               |
| C25 — autor por alias único           | Rojo en la aserción | El stub no trae autores.               |
| C26 — alias repetido y nombre primero | Rojo en la aserción | El stub no trae autores.               |

### Jest — agente principal

Amplía `newBook.test.js` con J46–J54 y el mock de `searchIsbn`. Lo esperado sale de este
documento. Comando, anunciado antes:
`npx sfdx-lwc-jest -- force-app/main/default/lwc/newBook`.

## Definition of done

**Automatic checks (agent verifies, in order):**

Controlador (`NewBookControllerTest`):

- [ ] C20 — Respuesta con dos elementos; el primero con título, subtítulo, descripción con
      etiquetas HTML, `pageCount` 320, `imageLinks.thumbnail` con `http://` e idioma `es`.
      Búsqueda de «978-84 376»: `status` `FOUND`; todos los datos del primer elemento;
      `description` sin etiquetas; `coverUrl` con `https://`; `language` `Spanish`;
      `isbn` «97884376».
- [ ] C21 — Primer elemento solo con título, solo `smallThumbnail` e idioma `de`:
      `subtitle`, `description` y `pages` null; `coverUrl` del `smallThumbnail` con
      `https://`; `language` null; `authors` vacío.
- [ ] C22 — Respuesta 200 con `totalItems` 1 y sin `items`: `status` `KO`.
- [ ] C23 — Respuesta con `totalItems` 0: `status` `NOT_FOUND` y todos los datos null.
- [ ] C24 — Autor «Julio Verne» en la org; Google trae « JULIO verne », «Desconocido»:
      dos `authors` en ese orden; el primero con el Id de Julio Verne y el segundo con
      `authorId` null; `googleName` tal cual.
- [ ] C25 — Un solo autor con alias «Mark Twain»; Google trae «mark twain»: `authorId` de
      ese autor.
- [ ] C26 — Dos autores con el mismo alias «X»; Google trae «X» → `authorId` null. Un
      autor llamado «Y» y otro con alias «Y»; Google trae «Y» → el que se llama «Y».

LWC (`newBook.test.js`, Jest):

- [ ] J46 — Tarjeta: campo vacío y «Buscar». Vacío o solo espacios: no se llama a
      `searchIsbn` y sale la caja naranja con «Escribe un ISBN para buscar.».
- [ ] J47 — «Buscar» e Intro en el campo llaman a `searchIsbn` con lo escrito; mientras
      busca, el botón está deshabilitado y dice «Buscando…».
- [ ] J48 — `FOUND`: Título y Nombre de la edición = `title`; Subtítulo, Sinopsis,
      Páginas, URL de portada e ISBN rellenos; Idiomas = solo el `language` recibido en
      «Seleccionados»; casilla de edición marcada (si estaba desmarcada); caja azul con
      «Datos rellenados. Revísalos: no se guarda nada hasta que pulses «Guardar».».
- [ ] J49 — `FOUND` con campos null y `language` null: esos campos y los Idiomas no
      cambian. Estado de lectura, Es cómic, Etiquetas, Saga, Nº en la saga, Universo,
      Tipo, Colección, Nº en la colección y Ubicación nunca cambian.
- [ ] J50 — `NOT_FOUND`: nada cambia; caja naranja con «Google Books no conoce este ISBN.
      Rellena el libro a mano.». `KO` o promesa rechazada: nada cambia; caja naranja con
      «Google Books no responde. Puedes intentarlo otra vez o rellenar el libro a mano.».
      Cada búsqueda sustituye el mensaje anterior.
- [ ] J51 — Autores: con dos filas previas y `authors` [encontrado, no encontrado], las
      filas pasan a ser dos con rol Autor: la primera con el autor elegido y la segunda en
      «Elige un autor» con «Google propone «{googleName}», que no está en la biblioteca.
      Pulsa «Nuevo» para crearlo o elige otro.». Con `authors` vacío, las filas no
      cambian.
- [ ] J52 — Aviso: «Nuevo» en la fila con aviso abre el diálogo con `googleName` en
      «Nombre \*». Al crear, o al elegir un autor en esa fila, el aviso desaparece.
- [ ] J53 — Guardar con una fila con aviso y sin autor: la fila no se envía a `saveBook`.
- [ ] J54 — La tarjeta no se ve en «Corregir la edición». Mientras guarda el libro,
      «Buscar» está deshabilitado.
- [ ] Los tests Jest de las tareas 01–05 siguen en verde.
- [ ] `npx sfdx-lwc-jest -- force-app/main/default/lwc/newBook` en verde, leída la salida
      entera.

Metadata (revisión del diff):

- [ ] `libraryTheme` solo gana las tres variables de esta tarea.

Gates:

- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-deploy.sh` green: deployed to `biblioteca` with the task's Apex tests passing.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

## Out of scope for this task

- `GoogleBooksService`, su Named Credential y la clave: no se tocan.
- Categorías de Google para etiquetas (fuera de la spec).
- `docs/behaviour/` (tarea 07).
