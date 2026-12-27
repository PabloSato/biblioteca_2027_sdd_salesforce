# Journal 022 — feat/new-edition-screen — Decisions

Branch: feat/new-edition-screen

## Decisions log

<!-- Append-only. Add newest entries at the bottom. Never edit or delete past entries. -->

### 2026-12-27 — Nombres y reparto entre pantallas (fase 2)

Decision:

- LWC `newEdition` (etiqueta «Nueva edición»), con target `lightning__UrlAddressable`,
  como `newBook`. Controlador `NewEditionController`, con su test `NewEditionControllerTest`.
- Apex: `newEdition` llama sin cambios a `NewBookController.getFormData`, `createOption` y
  `searchIsbn`. `NewEditionController` solo tiene lo nuevo: `searchBooks` y `saveEdition`
  con varios libros.
- LWC: se sacan de `newBook` cinco componentes compartidos, cada uno en su tarea y sin
  cambiar lo que hace «Nuevo libro»: `dualList`, `createDialog`, `copyLocation`,
  `editionFields` e `isbnLookup`.
- Tests Jest: al sacar un componente, los tests de ese comportamiento pasan a su propio
  test con las mismas comprobaciones; `newBook.test.js` se queda con lo suyo y con tests de
  conexión. Lo compartido se prueba una vez.
  Why: decisiones del propietario en la fase 2.
  Alternatives rejected: controlador nuevo completo o ampliar `NewBookController`; LWC
  independiente que repitiera la lógica de `newBook`; dejar los tests en `newBook` (se
  probaría dos veces lo compartido).
  Files touched: ninguno (fase 2).

### 2026-12-27 — Lo que «Nueva edición» hereda de la rama 021

Decision: se aplican igual que en «Nuevo libro»: aviso «No se ha podido cargar la pantalla.
Inténtalo de nuevo.» si falla la carga; «No se ha podido guardar. Inténtalo de nuevo.» en la
barra si «Guardar» falla sin respuesta de la org; «No se ha podido crear. Inténtalo de
nuevo.» en Nombre si «Crear» falla sin respuesta; «Crear» y «Cancelar» del diálogo
deshabilitados y Escape sin efecto mientras crea; orden alfabético = `Normalized_Name__c`,
también para los autores de cada libro.
Why: la spec no lo decía; decisión del propietario en la fase 2.
Alternatives rejected: ninguna.
Files touched: ninguno (fase 2).

### 2026-12-27 — Tarea 01: `dualList` (estado de marcas y tests)

Decision:

- `dualList` guarda internamente lo marcado y recibe lo seleccionado por `value`. El setter
  de `value` borra las marcas: así la búsqueda por ISBN, que fija un idioma desde fuera,
  sigue dejando la lista sin marcas, como antes. `change` lleva `detail.value` en el orden
  de `options`.
- Consecuencia aceptada: las marcas de Idiomas ya no sobreviven a desmarcar y volver a
  marcar «Añadir una edición con su copia», porque el componente se destruye con el
  `lwc:if`. Los valores seleccionados sí se conservan. Las marcas son estado visual, no datos.
- Tests: el test J4 de `newBook.test.js` pasa a `dualList.test.js` repartido en D1, D2 y D3,
  con las mismas comprobaciones. Se añaden dos tests propios del componente (opciones y
  cabeceras; el `value` externo borra las marcas). En `newBook.test.js`, `groupButtons` y
  `buttonByAriaLabel` buscan dentro del `shadowRoot` de cada `c-dual-list`: los elementos
  del selector ya no están en el de `newBook`. Los mismos helpers servirán a `newEdition`.
- CSS: las reglas del selector se mueven a `dualList.css`; `.button`, `.field` y `.label`
  quedan duplicadas en los dos componentes por el shadow DOM. `.group-title` se queda en
  `newBook.css` porque lo usa la ubicación.
  Why: mantener el comportamiento y el aspecto de «Nuevo libro» sin cambios.
  Alternatives rejected: que `newBook` guardara también las marcas y se las pasara al
  componente (más estado compartido por un detalle visual).
  Files touched: `lwc/dualList/*` (nuevo), `lwc/newBook/newBook.{js,html,css}`,
  `lwc/newBook/__tests__/newBook.test.js`.

### 2026-12-27 — Tarea 02: `createDialog` (estado, eventos y tests)

Decision:

- `createDialog` guarda internamente el nombre escrito, el universo elegido, el error y
  «creando». `name` solo es el valor inicial (se copia al conectarse). El foco en Nombre se
  pone en su primer `renderedCallback`.
- «Universo» se muestra cuando `universeOptions` es un array, aunque esté vacío. `newBook` solo
  lo pasa en el diálogo de la saga, con un getter que devuelve `undefined` en los demás.
- `created` (con `{ id, name, options }`) y `close` no burbujean. Tras `created` el diálogo
  queda con «creando» activo hasta que quien lo usa lo desmonte: así un segundo «Crear» nunca
  crea dos veces. Quien lo use debe cerrarlo (`dialog = null`) al recibir `created`.
- `newBook` conserva en su estado `dialog` solo `kind`, `title`, `where`, `parentId`,
  `rowKey`, `isSaga`, `objectApiName`, `name` y `note`. `applyCreated` sigue siendo suyo.
- CSS: las reglas del diálogo salen de `newBook.css` a `createDialog.css`, con su propia copia
  de `card`, `field`, `control`, `button` y `field-error` por el shadow DOM.
- Tests: J41 y J43 pasan a `createDialog.test.js` (G3 y G4); G1 y G2 salen de J37, J38 y J39.
  J37, J38, J39 y J42 se quedan en `newBook.test.js` reducidos a la conexión (título, nota,
  ruta «En:», universo solo en saga, cierre sin elegir nada). En `newBook.test.js`, `dialogOf`
  y `dialogControl` buscan dentro del `shadowRoot` de `c-create-dialog`. Del final de J43
  (colección elegida tras crear) no queda versión reducida: lo cubre J40.
  Why: mantener el comportamiento y el aspecto de «Nuevo libro» sin cambios.
  Alternatives rejected: que `createDialog` se cerrase solo al crear (obliga a quien lo usa a
  adivinar cuándo desaparece).
  Files touched: `lwc/createDialog/*` (nuevo), `lwc/newBook/newBook.{js,html,css}`,
  `lwc/newBook/__tests__/newBook.test.js`.

### 2026-12-27 — Replanificación de las tareas 03–08: los datos los guarda la pantalla

Decision:

- `copyLocation` y `editionFields` no guardan los datos: los recibe la pantalla que los usa
  por `value` y vuelven por el evento `change` (como `dualList`). Lo creado con «Nueva»
  vuelve por `optionschange` (`{ name, options }`) y la pantalla guarda también las listas.
  `validate()` y `getEdition()` se mantienen; `fill()` y el getter `shelfId` desaparecen.
  Lo que trae Google Books lo escribe la pantalla en su propio `value`.
- Las marcas rojas de error son internas de cada componente y se pierden al desmontarse
  (desmarcar y volver a marcar la casilla); la barra conserva el «Falta: …». Aceptado por el
  propietario.
- Tests nuevos: L5 (`copyLocation` muestra el `value` recibido), B1 en `newBook.test.js`
  (habitación creada sigue tras desmarcar y marcar la casilla), E5 (un `value` de fuera
  quita solo las marcas de los campos que cambian) y E6 (`change` / `optionschange`).
  Why: en «Nuevo libro» el bloque de edición se desmonta con la casilla y al pasar a
  «Corregir la edición»; con los datos dentro del componente se perderían la ubicación, lo
  creado al vuelo y los campos (J21, J32–J34), y Google Books no podría rellenar con la
  casilla desmarcada. Detectado en el Gate A de la tarea 03.
  Alternatives rejected: ocultar el bloque en vez de desmontarlo (no cubre «Corregir la
  edición»); arreglar solo la tarea 03 (la 04 tenía el mismo fallo); guardar también las
  marcas en la pantalla (más estado compartido por un detalle visual).
  Files touched: `tasks/03-copy-location.md`, `tasks/04-edition-fields.md`,
  `tasks/05-isbn-lookup.md`, `tasks/07-edition-and-save.md`, `tasks/08-google-books.md`.

### 2026-12-27 — Tarea 03: `copyLocation` (estado, eventos y tests)

Decision:

- `copyLocation` no guarda copia del `value`: muestra el que recibe y fija cada `select`
  desde él en `renderedCallback`. Al elegir solo emite `change` (`detail.value` con los
  cuatro Ids y los niveles de abajo vacíos). La marca de error (`mark`) y el diálogo abierto
  son internos.
- Al crear con «Nueva» emite primero `optionschange` (`{ name, options }`, con `name` =
  `houses`, `rooms`, `bookcases` o `shelves`) y después `change`. En casa, `options` es la
  lista recibida entera; en los demás niveles, la lista que tenía con las hijas de ese
  padre sustituidas por las recibidas (las de otros padres van primero). Ninguno burbujea.
- `newBook` guarda los cuatro Ids y las cuatro listas, pasa su `DIALOG_NOTE` por un getter
  `dialogNote` y llama a `validate()` desde `checkEdition` cuando la edición está activa.
  El estado `dialog` de `newBook` ya no lleva `where` ni `parentId`; `createDialog` usa sus
  valores por defecto (`path` vacío y `parentId` `null`).
- CSS: las reglas de la ubicación salen de `newBook.css` (`.location`, `.field_location`,
  `.group-title`) a `copyLocation.css`, con su propia copia de `field`, `control`, `button`,
  `inline` y `field-error` por el shadow DOM. Esto sustituye lo dicho en la tarea 01: ya no
  queda `.group-title` en `newBook.css`.
- Tests: J23, J38 y las creaciones de casa y habitación pasan a `copyLocation.test.js`
  (L1, L3, L4); el borrado de la marca al crear pasa a L2, que añade L5. J25 y J37 de
  `newBook.test.js` se quedan reducidos a la conexión: J25 conserva la barra y la marca de
  «Casa *», J37 los ocho diálogos con su nota. B1 es nuevo. En `newBook.test.js`, los helpers
  `labelControl`, `newButtons`, `dialogOf`, `labelTexts`, `fullText` y `allNewButtons` buscan
  también dentro del `shadowRoot` de `c-copy-location` (`shadowRoots`). La tarea 04 tendrá
  que añadir ahí el `shadowRoot` de `c-edition-fields`.
  Why: mantener el comportamiento y el aspecto de «Nuevo libro» sin cambios, con los datos
  en la pantalla (replanificación de 03–08).
  Alternatives rejected: que `copyLocation` guardara una copia interna del `value` al elegir
  (dos fuentes de verdad); un solo `for:each` para los cuatro niveles (no se probó: se
  mantuvo el marcado de cuatro bloques de antes, con sus `id` estáticos, para no cambiar el
  enlace de cada `label` con su `select`).
  Files touched: `lwc/copyLocation/*` (nuevo), `lwc/newBook/newBook.{js,html,css}`,
  `lwc/newBook/__tests__/newBook.test.js`.

### 2026-12-27 — Tarea 04: `editionFields` (estado, marcas y tests)

Decision:

- `editionFields` no guarda datos de la pantalla: muestra el `value` y las listas que recibe
  y emite `change` (`detail.value` completo) tras cada cambio del usuario o creación, y
  `optionschange` (`{ name, options }`, `name` = `collections` o el de `copyLocation`, que
  deja pasar tal cual) antes del `change` de una creación. Ninguno burbujea. Internamente
  aplica el cambio del usuario a su `_value` al momento; el `value` que vuelve del padre es
  igual y no quita marcas.
- Las marcas de error (`nameInvalid`, `pagesError`, `typeInvalid`, `collectionNumberError`)
  y `coverFailed` son internas y se pierden al desmontarse. El setter de `value` compara
  campo a campo y quita solo la marca del campo que cambió, venga el cambio del usuario o de
  fuera. El nº en la colección pierde su marca también al cambiar de colección, y
  `coverFailed` se reinicia al cambiar `coverUrl` (igual que antes).
- Al crear una colección queda elegida pero **no** se vacía el nº en la colección (lo hace
  hoy `applyCollection`: solo lo vacía «Sin colección»). Esto corrige lo dicho en el Gate A.
- `validate()` devuelve `{ missing, formats }` y `getEdition()` devuelve `{ edition, shelfId }`
  (`shelfId` `null` sin balda) con las reglas de `editionToSend`. `renderedCallback` fija el
  `select` de tipo y el de colección desde el `value` (lección de `lwc-lessons`).
- `newBook` guarda `editionValue` (objeto con `name`, `coverUrl`, `isbn`, `pages`,
  `editionType`, `languages`, `collectionId`, `collectionNumber` y `location`) y las listas;
  Google Books escribe en `editionValue` (título → `name`, páginas, portada, ISBN y, si es
  una opción, `languages`). Un único `handleEditionOptions` atiende `collections`, `houses`,
  `rooms`, `bookcases` y `shelves`. Se quitan de `newBook` `checkEdition`, `editionToSend`,
  los getters de clase y marcas de la edición y la entrada `collection` de `CREATABLE`.
- CSS: las reglas de la tarjeta (`.cover*`, `.stack`, `.row_nowrap`, `.field_isbn`,
  `.field_pages`, `.field_collection`) salen de `newBook.css` a `editionFields.css`, con su
  propia copia de `field`, `control`, `button`, `inline` y `field-error` por el shadow DOM;
  `:host` es una columna con `gap: 18px` para que se vea igual.
- Tests: J22 y J24 pasan enteros a `editionFields.test.js` (E2); J20, J25 y J26 quedan en
  `newBook.test.js` reducidos a la conexión (valores iniciales propios, el «Falta: …» con
  título y saga delante, y el orden de los formatos en la barra). Se pierde en `newBook` el
  caso de páginas «2.5», que no tiene un test propio en `editionFields` (E3 cubre «0»).
  Los helpers `shadowRoots` y `dualListRoots` de `newBook.test.js` miran también dentro de
  `c-edition-fields` y de su `c-copy-location`. No se observó el rojo: los tests se
  escribieron antes que el componente pero no se ejecutaron sin él.
  Why: mantener el comportamiento y el aspecto de «Nuevo libro» sin cambios, con los datos
  en la pantalla (replanificación de 03–08).
  Alternatives rejected: que `editionFields` guardara una copia propia del `value` (dos
  fuentes de verdad); vaciar el nº al crear una colección (cambiaría el comportamiento de
  hoy).
  Files touched: `lwc/editionFields/*` (nuevo), `lwc/newBook/newBook.{js,html,css}`,
  `lwc/newBook/__tests__/newBook.test.js`.

### 2026-12-27 — Tarea 05: `isbnLookup` (tarjeta, mensajes y tests)

- `isbnLookup` lleva el campo, «Buscar», las cajas de mensaje y la llamada a
  `NewBookController.searchIsbn`. Guarda lo escrito, «buscando», el contador de búsquedas y
  el mensaje. `@api`: `disabled`, `foundMessage`, `notFoundMessage` y `errorMessage`. Evento
  `found` con el `IsbnResult` entero, solo con `FOUND`; se lanza antes de mostrar el mensaje
  azul. El mensaje de campo vacío es una constante del componente.
- `disabled` bloquea «Buscar» y también Intro. El contador de búsquedas sube al empezar una
  búsqueda y en `disconnectedCallback`, así que una respuesta tardía se descarta.
- `newBook` conserva `<section class="card">` con `<c-isbn-lookup>` dentro; el `:host` de
  `isbnLookup` es una columna con `gap: 18px` para que se vea igual. `newBook` pasa
  `disabled={saving}` y los tres textos de «Nuevo libro» (`ISBN_FILLED`, `ISBN_NOT_FOUND`,
  `ISBN_ERROR`) con getters. `applyIsbnResult` queda como `handleIsbnFound(event)` sin la
  parte de mensajes. Se quitan de `newBook` el estado y los handlers de la búsqueda, el
  import de `searchIsbn` y `ISBN_EMPTY`.
- CSS: `.field_google` y `.google-message*` salen de `newBook.css` a `isbnLookup.css`, que
  lleva su propia copia de `row`, `field`, `control` y `button` por el shadow DOM.
- Tests: J46 y J47 pasan a `isbnLookup.test.js` (I1, I2) y la parte de mensajes de J50 es I3.
  Se añaden dos tests no previstos en el reparto: `disabled` frente a «Buscar» e Intro, y
  borrado del mensaje al empezar otra búsqueda junto con el descarte tras desmontar. J50 se
  queda en `newBook.test.js` reducido a la conexión (título intacto y textos de «Nuevo
  libro»); se pierde en `newBook` la comprobación del color y la de «un solo mensaje».
  `shadowRoots` de `newBook.test.js` mira también dentro de `c-isbn-lookup`, y `searchButton`
  y `googleBox` miran en su shadow root. J54 comprobaba la ausencia de la tarjeta en
  `newBook.shadowRoot`, que ya pasaría siempre: ahora usa `labelTexts`. No se observó el
  rojo: los tests se escribieron junto al componente, sin ejecutarse sin él.
  Why: mantener el comportamiento y el aspecto de «Nuevo libro» sin cambios y poder reutilizar
  la tarjeta en «Nueva edición» con otros textos.
  Alternatives rejected: poner `<section class="card">` dentro de `isbnLookup` (la tarjeta
  es de la pantalla, como en `editionFields`); que `isbnLookup` rellenara nada por su cuenta.
  Files touched: `lwc/isbnLookup/*` (nuevo), `lwc/newBook/newBook.{js,html,css}`,
  `lwc/newBook/__tests__/newBook.test.js`.

### 2026-12-27 — Tarea 06: abrir «Nueva edición» y elegir los libros

Decision:

- C6 pierde el caso «el»: `TextNormalizer.normalizeSearch` solo quita el artículo inicial si
  hay más texto detrás (`space > 0`), así que un «el» suelto es una palabra válida de 2
  caracteres, igual que en el buscador de la home. C6 queda con «» y «a». Se corrigieron el
  criterio y la nota de «Red esperado» del task file.
  Alternatives rejected: regla propia de la pantalla («solo un artículo no es palabra»):
  divergiría de la home.
- `NewEditionController.searchBooks` copia de `BookSearchController` las palabras
  (`searchWords`, `likePattern`) y la consulta por palabra, pero solo mira el título del libro
  y el nombre o alias de sus autores (sin saga, universo ni colección). Pide `LIMIT 11`
  (`FETCH_LIMIT`) con `Id NOT IN :excluded` y devuelve 10; `hasMore` es que llegaron 11. Los
  autores van en una consulta aparte, por `Author__r.Normalized_Name__c`.
- `newEdition` guarda el texto, el último resultado, el error y los elegidos. Cada tecla y cada
  elección suben `requestId`, así una respuesta tardía se descarta (también la de una
  búsqueda en vuelo al elegir un libro). Con `searched` false no hay lista ni el mensaje de
  «Ningún libro coincide». Se reinicia todo en `connectedCallback`.
- La red de Apex se ejecutó tres veces: `test-writer` no pudo ejecutarla porque su directorio
  de trabajo heredó un `cd` mío, y los datos de C2 se corrigieron dos veces (primero
  `Saga_Number__c`, después el universo en la saga: un libro con saga no puede llevar
  `Universe__c`). Las aserciones no cambiaron. Lección para el planificador: al pedir datos
  con saga, el universo cuelga de la saga y el libro necesita `Saga_Number__c`.
- Comandos: no se usan `cd` ni `&&` en las lecturas; un `cd` deja el directorio cambiado para
  los subagentes y rompe `scripts/gates/*`.
  Why: la tarea lo fija; el resto es el «cómo» decidido en el Gate A.
  Files touched: `classes/NewEditionController.cls{,-meta.xml}`,
  `classes/NewEditionControllerTest.cls{,-meta.xml}`,
  `permissionsets/LibraryManager.permissionset-meta.xml`, `lwc/newEdition/*` (nuevo),
  `lwc/addRecords/{addRecords.js,addRecords.html,__tests__/addRecords.test.js}`,
  `tasks/06-open-and-books.md`.

### 2026-12-27 — Tarea 07: «Edición y copia» y «Guardar»

Decision:

- `NewEditionController.saveEdition` solo traduce `BookService.EditionResult` a
  `EditionSaveResult` (`editionId`, `errors`), sin lógica propia. `test-writer` escribió C7 y
  C8; el red falló en sus aserciones con el stub y el deploy dio 8 de 8.
- `newEdition` carga con `NewBookController.getFormData` al montar, como `newBook` (`loadId`,
  listas en propiedades). Hasta que cargan no pinta nada; si falla, solo el aviso y
  «Cancelar». Guarda `editionValue` (el mismo `initialEdition()` que `newBook`) y lo actualiza
  con `change` y `optionschange`.
- «Guardar» comprueba primero los libros y luego `validate()` de `editionFields`: «al menos un
  libro» va el primero en el «Falta: …». Los mensajes de la barra se quedan hasta el siguiente
  «Guardar»; elegir un libro solo quita la marca del buscador. La tarjeta «No se ha guardado
  nada» se oculta al pulsar «Guardar», antes de comprobar.
- Un resultado sin `editionId` ni `errors`, o una promesa rechazada, ponen N13 en la barra y no
  sacan la tarjeta. Con `editionId` la pantalla navega y se queda bloqueada.
- Jest: `mount()` espera a la carga, así que los tests de la tarea 06 solo cambian en el
  montaje (se añadieron `getFormData` y `saveEdition` como mocks); sus aserciones no cambian.
  En N8–N13 `validate()` y `getEdition()` del hijo se sustituyen por funciones simuladas, para
  que lo esperado salga de la tarea y no del componente; el comportamiento real de
  `editionFields` ya lo cubren sus tests.
  Why: la tarea fija el qué; el resto es el «cómo» aprobado en el Gate A.
  Files touched: `classes/NewEditionController.cls`, `classes/NewEditionControllerTest.cls`,
  `lwc/newEdition/{newEdition.js,newEdition.html,newEdition.css,__tests__/newEdition.test.js}`.

### 2026-12-27 — Tarea 08: Google Books en «Nueva edición»

- La tarjeta `c-isbn-lookup` va en un `<section class="card">` encima de las dos columnas,
  con `disabled={saving}` y los tres textos de esta pantalla como constantes de `newEdition.js`.
- `handleIsbnFound` escribe en `editionValue` solo `name`, `pages` (como texto, si no es
  null ni undefined), `coverUrl` e `isbn`. No toca `languages` aunque Google traiga idioma, ni
  tipo de edición, colección, número ni ubicación. No usa `subtitle` ni `description`: esta
  pantalla no tiene dónde ponerlos.
- La propuesta de libro: sin libros elegidos y con título, `searchText` pasa a ser el título y
  se llama a `runSearch()` de inmediato, sin debounce (se cancela el temporizador pendiente).
  Con libros elegidos, o sin título, el buscador no cambia y no se llama a `searchBooks`.
  Nunca elige un libro.
- Jest: N14–N16 en `newEdition.test.js`, con `found(element, data)` que dispara el evento
  `found` de `c-isbn-lookup` real; lo esperado sale de la tarea. Los de las tareas 06–07 no
  cambian.
  Why: la tarea fija el qué; el resto es el «cómo» aprobado en el Gate A.
  Files touched: `lwc/newEdition/{newEdition.js,newEdition.html,__tests__/newEdition.test.js}`.

### 2026-12-27 — Tarea 09: documentación

- En `docs/behaviour/Edition__c.md`, la entrada «Alta de ediciones (`BookService.createEdition`)»
  recoge «Guardar» en «Nueva edición» (vía `NewEditionController.saveEdition` →
  `BookService.createEdition`), añade `NewEditionController.cls` al «Código» y «cambia en
  022-feat-new-edition-screen» al «Desde». «Hace» y `Book__c.md` no cambian.
- Comprobado contra el código: `NewEditionController.saveEdition` llama a
  `BookService.createEdition`, y `handleSave` de `newEdition.js` llama a `saveEdition`.
- `run-lint.sh`: sin violaciones Critical ni High (136 Moderate, 790 Low, 35 Info en todo el
  proyecto). Sin deploy: no se toca `force-app/`.
  Why: la tarea fija el qué; no hubo decisiones de «cómo».
  Files touched: `docs/behaviour/Edition__c.md`.
