# Task 06 — Abrir «Nueva edición» y elegir los libros

Branch: feat/new-edition-screen
Depends on: 05
Next: 07

## Objective

Habilitar «Nueva edición» en la tarjeta «Añadir» de la home y crear la pantalla
`newEdition` con su título, la tarjeta «Libros que contiene \*» (buscar, elegir, quitar) y
la barra inferior con «Cancelar»; la búsqueda la hace `NewEditionController.searchBooks`.

## Context

- La pantalla se abre en la misma pestaña, dentro de la app Biblioteca, y no sale en la
  barra de navegación: LWC con target `lightning__UrlAddressable` al que la home navega con
  `standard__component` (decisión de la rama 021, igual que `newBook`). Queda `UNVERIFIED`
  en la org, como en la 021: se revisa en la revisión final del propietario.
- Solo `LibraryManager` tiene acceso a la clase `NewEditionController`; `LibraryReader` no.
- Cada vez que se monta, la pantalla empieza vacía: nada se recuerda de una visita
  anterior.
- Disposición (de `example/Nueva edición@2x.png` y `Main.dc.html`): título «Nueva
  edición»; «Libros que contiene \*» a la izquierda (la columna de la derecha, «Edición y
  copia», llega en la tarea 07; la tarjeta de Google Books, arriba, en la 08); abajo, la
  barra con el mensaje de estado y «Cancelar» («Guardar» llega en la 07). Los valores
  visuales salen de la maqueta; los colores, solo de `libraryTheme`.
- Búsqueda:
  - Se lanza 300 ms después de la última tecla, sin botón. Con el campo vacío o solo
    espacios no se llama a la org y no hay lista.
  - Palabras como en el buscador de la home (`BookSearchController.searchWords`):
    `TextNormalizer.normalizeSearch` (sin mayúsculas, tildes ni diéresis, `ñ` conservada,
    sin artículo inicial), sin signos en los bordes, de al menos 2 caracteres, las 10
    primeras. Esa regla vive en Apex; por eso `searchBooks` dice con `searched` si había
    alguna palabra válida, y sin ninguna la pantalla no muestra lista (motivo: no repetir la
    normalización en JS).
  - Un libro coincide si cada palabra está (como «contiene») en su `Normalized_Name__c` o
    en el `Normalized_Name__c` o `Normalized_Alias__c` de alguno de sus autores. No busca
    por saga, universo ni colección.
  - Hasta 10 libros, por `Normalized_Name__c`, luego `Name`, luego `CreatedDate`. Los Ids
    de `excludedIds` (los ya elegidos) no salen ni cuentan para los 10 ni para `hasMore`.
  - Autores de cada libro: sus `Name`, por `Normalized_Name__c` del autor, unidos por
    «, » (VV.AA. como un autor más, con su nombre).
  - Una respuesta que llega después de otra búsqueda más reciente se descarta.
- Elegidos: sin límite; en el orden en que se eligieron.
- Consultas con `WITH USER_MODE` y con `WHERE` o `LIMIT`.

## Files to read

- `force-app/main/default/lwc/addRecords/` (bundle y `__tests__/addRecords.test.js`) — lo cambia.
- `force-app/main/default/lwc/newBook/` (`newBook.js`, `newBook.html`, `newBook.css`, `newBook.js-meta.xml`, `__tests__/newBook.test.js`) — modelo de pantalla, barra, «Cancelar» y test.
- `force-app/main/default/lwc/bookSearch/bookSearch.js` — modelo de espera de 300 ms.
- `force-app/main/default/classes/BookSearchController.cls` — modelo de palabras y de consulta por título y autor.
- `force-app/main/default/classes/TextNormalizer.cls` — lo llama (`normalizeSearch`, `stripSigns`).
- `force-app/main/default/classes/NewBookController.cls` — modelo de controlador de pantalla.
- `force-app/main/default/classes/NewBookControllerTest.cls` — modelo para `test-writer` (solo él la abre).
- `force-app/main/default/classes/TestDataFactory.cls` — lo usa `test-writer`.
- `force-app/main/default/permissionsets/LibraryManager.permissionset-meta.xml` — lo cambia (`classAccesses`).
- `.claude/journal/022-feat-new-edition-screen/example/Nueva edición@2x.png` y `example/Nueva edición-html/Main.dc.html` — diseño.

## Work order

Orden: clase con stubs y acceso en `LibraryManager` → tests de Apex (`test-writer`) → red →
implementación → LWC y Jest.

### Piezas

- **`NewEditionController`** (nuevo, `with sharing`):
  - `public class BookOption` con `@AuraEnabled Id id`, `String title`, `String authors`.
  - `public class BookSearchResult` con `@AuraEnabled Boolean searched` (por defecto
    `false`), `List<BookOption> books` (nunca null) y `Boolean hasMore` (por defecto
    `false`).
  - `@AuraEnabled public static BookSearchResult searchBooks(String text, List<Id> excludedIds)`
    — `excludedIds` puede ser null o vacío.
  - Stub: devuelve un `BookSearchResult` vacío.
- **`LibraryManager`**: `classAccesses` de `NewEditionController`.
- **LWC `newEdition`** (nuevo, `isExposed` true, `masterLabel` «Nueva edición», target
  `lightning__UrlAddressable`).
- **`addRecords`**: «Nueva edición» habilitado, navega a `standard__component` con
  `componentName` `c__newEdition`.

### Tests de Apex — `test-writer`

`NewEditionControllerTest` nuevo, un test por criterio C1–C6. La normalización es de
`TextNormalizer` y ya tiene sus tests: aquí solo un caso de conexión (C1).

### Existing tests to adjust

`addRecords.test.js`: el test «enables «Nuevo libro» and keeps «Nueva edición» disabled
without navigating» pasa a comprobar A2 de esta tarea (la spec cambia ese comportamiento).

### Red esperado (`scripts/gates/run-red.sh`)

Todos fallan en su aserción salvo C6, que pasa en red: el stub ya devuelve `searched`
false y sin libros. Se acepta como guarda negativa: detecta una implementación que buscara
con palabras de menos de 2 caracteres.

### Jest — agente principal

`newEdition.test.js` nuevo con N1–N6; `addRecords.test.js` con A2. Lo esperado sale de este
documento. Comando, anunciado antes:
`npx sfdx-lwc-jest -- force-app/main/default/lwc/newEdition force-app/main/default/lwc/addRecords`.

## Definition of done

**Automatic checks (agent verifies, in order):**

Controlador (`NewEditionControllerTest`):

- [ ] C1 — «ISLA tesóro» encuentra «La Isla del Tesoro»: `searched` true, el libro con su
      `id` y `title`.
- [ ] C2 — Cada palabra puede casar con el título o con el nombre o alias de un autor:
      «isla stevenson» y «isla rls» (alias de Robert Louis Stevenson) lo encuentran; «isla
      tolkien» no. Un libro cuya saga, universo o colección casa con la palabra, pero no
      su título ni sus autores, no sale.
- [ ] C3 — Con 11 libros que casan: devuelve 10, ordenados por `Normalized_Name__c` (p. ej.
      «El Alfa» antes que «Beta»), y `hasMore` true. Con 10: los 10 y `hasMore` false.
- [ ] C4 — Con 11 libros que casan y uno de ellos en `excludedIds`: devuelve los otros 10,
      sin el excluido, y `hasMore` false.
- [ ] C5 — Un libro con los autores «Zoe Pérez» y «Ana Ruiz» devuelve `authors` «Ana
      Ruiz, Zoe Pérez».
- [ ] C6 — Con «» o «a» devuelve `searched` false y `books` vacío. (Un «el» suelto sí es
      palabra, como en la home: `normalizeSearch` solo quita el artículo si hay más texto.)

Home (`addRecords.test.js`, Jest):

- [ ] A2 — «Nueva edición» está habilitado y al pulsarlo navega a `standard__component`
      `c__newEdition`. «Nuevo libro» y «Nueva copia» no cambian.

Pantalla (`newEdition.test.js`, Jest):

- [ ] N1 — Al montar: título «Nueva edición»; tarjeta «Libros que contiene \*» con
      «Buscar por título o autor» vacío, sin lista y con «Busca y elige al menos un libro.
      Una antología puede llevar varios.»; barra con «Cancelar».
- [ ] N2 — Escribir lanza `searchBooks` una sola vez, 300 ms después de la última tecla,
      con el texto y `excludedIds` = los elegidos; con el campo vacío o solo espacios no
      llama y no hay lista. Con `searched` false no hay lista.
- [ ] N3 — Resultados: cada fila con el título en negrita y los autores debajo; con
      `hasMore`, debajo y en gris «Hay más libros: escribe más para afinar.»; sin libros,
      «Ningún libro coincide. Si no lo tienes dado de alta, créalo desde «Nuevo libro».»
      (texto, no enlace); si la promesa se rechaza, «No se ha podido buscar. Inténtalo
      otra vez.».
- [ ] N4 — Pulsar un resultado lo añade al final de los elegidos (título en negrita,
      autores debajo y «Quitar»), vacía el campo y quita la lista; el mensaje de «Busca y
      elige…» desaparece. «Quitar» lo saca; sin ninguno vuelve el mensaje.
- [ ] N5 — Al volver a montar la pantalla, empieza vacía: sin elegidos y con el campo
      vacío.
- [ ] N6 — «Cancelar» navega a `standard__navItemPage` `Library_Home` sin pedir
      confirmación, aunque haya libros elegidos.
- [ ] `npx sfdx-lwc-jest -- force-app/main/default/lwc/newEdition force-app/main/default/lwc/addRecords`
      en verde, leída la salida entera.

Gates:

- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-deploy.sh` green: deployed to `biblioteca` with the task's Apex tests passing.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

## Out of scope for this task

- Tarjeta «Edición y copia», «Guardar» y sus comprobaciones (tarea 07); Google Books
  (tarea 08); `docs/behaviour/` (tarea 09).
- `BookSearchController` y el buscador de la home: no cambian.
