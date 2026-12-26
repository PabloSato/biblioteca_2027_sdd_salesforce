# Task 03 — Edición y copia

Branch: feat/new-book-screen
Depends on: 02
Next: 04
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

Añadir a `newBook` la tarjeta «Edición y copia»: casilla, campos de edición, idiomas,
colección, ubicación en cascada y sus comprobaciones. El libro se guarda con su edición y
su copia, y si la edición falla sale su bloque en «Guardado a medias». Las listas
necesarias se añaden a `getFormData`.

## Context (spec slice)

Copiado del spec (`021-spec.md`). El ejecutor no necesita abrir el spec.

### Listas de valores

- Tipo de edición (`Edition_Type__c`) e Idiomas (`Languages__c`) muestran siempre los
  valores activos de la org, con su etiqueta y en el orden de la metadata, sin reordenar.
- Valor inicial: Idiomas con «Español» (`Spanish`) en Seleccionados.

### Selector doble de Idiomas

- Mismo selector que Etiquetas (tarea 01), con las listas «Disponibles» y
  «Seleccionados».
- Sin límites: se puede seleccionar todo o nada. Una edición guardada sin idiomas queda
  con «Español», el valor por defecto de la org.

### Edición y copia

- La casilla «Añadir una edición con su copia» empieza marcada.
- Desmarcada: los campos de edición y de ubicación de la copia no se ven y se muestra «Se
  guardará solo el libro, sin ejemplar.». Al guardar solo se crean el libro y sus autores,
  y esos campos no se validan.
- Al volver a marcarla, los campos reaparecen con lo que tenían: ocultarlos no los vacía.
- «Nombre de la edición \*» empieza vacío y es obligatorio. No se copia del título del
  libro; solo lo rellena el usuario o la búsqueda en Google Books.
- «URL de portada» (`Cover_URL__c`) es opcional y se guarda tal cual; la pantalla no
  comprueba su formato (solo aplica lo que ya valide la org).
- La vista previa de portada, a la izquierda del nombre de la edición, muestra la imagen de
  la URL en cuanto se escribe o la rellena Google Books. Sin URL, o si la imagen no carga,
  es un recuadro gris con «Sin portada». Una URL que no carga no impide guardar.
- «ISBN» (`ISBN__c`) es opcional. Al guardar, la pantalla quita guiones y espacios de lo
  escrito («978-84-376-0494-7» → «9788437604947»). Formato (10 o 13) y unicidad los
  decide la org con sus mensajes actuales. Una «x» minúscula no se convierte.
- «Páginas \*» (`Pages__c`) es obligatorio: número entero mayor que 0, comprobado por la
  pantalla antes de guardar.
- «Tipo de edición \*» (`Edition_Type__c`) es obligatorio: desplegable con «Elige un
  tipo» (opción inicial) y los valores de la org.
- «Colección» (`Collection__c`): desplegable con «Sin colección» (opción inicial) y todas
  las colecciones de la org por orden alfabético (`Normalized_Name__c`). (El botón «Nueva»
  llega en la tarea 05.)
- «Nº en la colección» (`Collection_Number__c`): deshabilitado y vacío sin colección. Con
  colección se habilita y es opcional (sin asterisco); si tiene valor, debe ser un número
  entero mayor que 0. Al volver a «Sin colección» se vacía y se deshabilita.

### Ubicación de la copia

- Bloque «Ubicación de la copia», separado por una línea dentro de la tarjeta, con cuatro
  desplegables en cascada, todos obligatorios: «Casa \*» (`House__c`), «Habitación \*»
  (`Room__c`), «Estantería \*» (`Bookcase__c`) y «Balda \*» (`Shelf__c`). (Sus botones
  «Nueva» llegan en la tarea 05.) La copia se guarda en la balda elegida.
- Al abrir solo Casa está habilitada, con «Elige una casa». Habitación, Estantería y Balda
  están deshabilitados, con «Elige antes la casa», «Elige antes la habitación» y «Elige
  antes la estantería».
- Al elegir un nivel se habilita el siguiente, que muestra solo los hijos del elegido por
  orden alfabético (`Normalized_Name__c`), con opción inicial «Elige una habitación»,
  «Elige una estantería» o «Elige una balda». Nunca se elige nada automáticamente, aunque
  haya una sola opción.
- Cambiar un nivel vacía los inferiores; devolverlo a su opción «Elige…» los vuelve a
  deshabilitar.
- Para guardar basta con una balda elegida.

### Comprobaciones (las de esta tarea)

- Orden: 1. Título. 2. Con saga: Nº en la saga. 3. Solo con la casilla de edición
  marcada: Nombre de la edición (vacío o solo espacios = falta), Páginas (vacío = falta;
  no entero mayor que 0 = error de formato), Tipo de edición (sin elegir = falta), Nº en
  la colección (con valor y no entero mayor que 0 = error de formato), Ubicación de la
  copia (sin balda = falta). 4. Autores repetidos.
- «Falta: …» en este orden: título, nº en la saga, nombre de la edición, páginas, tipo de
  edición, ubicación de la copia (p. ej. «Falta: título, páginas.»). Detrás, una frase por
  cada error de formato o de autor repetido, en el orden de la lista de arriba.
- Mensajes de formato: Páginas: «Las páginas deben ser un número entero mayor que 0.»;
  Nº en la colección: «El nº en la colección debe ser un número entero mayor que 0.».
- Bajo el campo: «Falta el nombre de la edición.», «Faltan las páginas.», «Falta el tipo
  de edición.», «Falta la ubicación de la copia.», o el mensaje de formato de ese campo.
- Ubicación: se marca el primer nivel sin elegir (Casa, Habitación, Estantería o Balda).
- La marca desaparece en cuanto el usuario cambia el campo. El formato y la unicidad del
  ISBN no los comprueba la pantalla: los dice la org.
- Mientras guarda, el resto de la pantalla se comporta como en la tarea 01.

### Resultado (lo de esta tarea)

- Todo creado (libro, autores, edición y copia): se abre la ficha del libro.
- El libro se crea pero falla la edición con su copia: «Guardado a medias», como en la
  tarea 01. En la tarjeta «No se ha guardado», después de los bloques de autor, un bloque
  «Edición y copia» en negrita con el mensaje o mensajes de la org (uno por línea) y «No
  se ha creado ni la edición ni la copia. Lo que escribiste se conserva.». (El botón
  «Corregir la edición» llega en la tarea 04.) Los bloques se separan con una línea fina.

### Decisiones de la fase 2

- Colores nuevos de esta tarea en `libraryTheme`: `--library-color-placeholder-background`
  (#d5dbe6) y `--library-color-placeholder-text` (#3b475e), los del recuadro «Sin
  portada».
- «Páginas» y «Nº en la colección» son `input type="number"`. Lo que el navegador no puede
  leer como número cuenta como vacío. En Nº en la colección, vacío = sin valor (no es
  error).
- El árbol de ubicaciones llega entero en `getFormData` y la cascada se filtra en la
  pantalla, sin más llamadas.

### Lo que ya existe (tareas 01–02)

- `NewBookController`: `Option` (`label`, `value`, `parentId`, `universeName`),
  `FormData` (`readingStatuses`, `tags`, `roles`, `authors`, `sagas`, `universes`),
  `getFormData`, `saveBook` (ya acepta `edition` y `shelfId` y devuelve
  `editionErrors`; probado en C7–C8).
- `newBook` con «Libro» (con saga), «Autores», barra, comprobaciones y resultado.
- **Aviso de la tarea 01:** el selector doble está escrito solo para Etiquetas, dentro de
  `newBook` (`availableTags`, `chosenTags`, `handleTagToggle`, `handleTagsAdd`,
  `handleTagsRemove`, `tagItem`, `selectedTags`, `markedTags`). «Mismo selector» obliga a
  generalizarlo antes de usarlo para Idiomas: parametrizarlo por lista o extraerlo a un
  componente. Los tests de Etiquetas (J4) tienen que seguir en verde.

## Files to read

- `force-app/main/default/classes/NewBookController.cls` — lo cambia.
- `force-app/main/default/classes/NewBookControllerTest.cls` — lo amplía `test-writer` (solo él la abre).
- `force-app/main/default/lwc/newBook/` (todo el bundle y `__tests__/newBook.test.js`) — lo cambia.
- `force-app/main/default/lwc/libraryTheme/libraryTheme.css` — lo cambia.
- `force-app/main/default/objects/Edition__c/validationRules/Pages_Positive_Integer.validationRule-meta.xml` y `Collection_Number_Positive_Integer.validationRule-meta.xml` — los mensajes que la pantalla repite.
- `.claude/journal/021-feat-new-book-screen/example/Nuevo libro-html/Main.dc.html` — valores visuales (tarjeta «Edición y copia»).
- `.claude/journal/021-feat-new-book-screen/example/Guardado a medias@2x.png` — bloque «Edición y copia».

## Work order

Orden: stub (`FormData` gana las listas nuevas, vacías) → tests de Apex (`test-writer`) →
red → implementación → `libraryTheme`, LWC y Jest. Sin permisos nuevos: `LibraryManager`
ya lee todos estos objetos.

### Piezas

- **`getFormData`**: `FormData` gana `editionTypes` y `languages` (valores activos de
  `Edition__c.Edition_Type__c` y `Edition__c.Languages__c`, en el orden de la metadata),
  y `collections`, `houses`, `rooms`, `bookcases` y `shelves` (`label` = `Name`,
  `value` = Id, por `Normalized_Name__c`, `LIMIT 5000` cada una). En `rooms`, `bookcases`
  y `shelves`, `parentId` = Id de su casa, habitación o estantería.
- **`newBook`**: el bloque de Context. Con la casilla marcada, `saveBook` recibe un
  `Edition__c` con `Name` (tal cual), `Cover_URL__c`, `ISBN__c` (sin guiones ni espacios;
  null si queda vacío), `Pages__c`, `Edition_Type__c`, `Languages__c` (valores API unidos
  por `;` en el orden de la metadata; null si no hay ninguno), `Collection__c` y
  `Collection_Number__c`, y `shelfId` = la balda. Desmarcada: `edition` y `shelfId` null.
  Los mensajes de la edición en «Guardado a medias» salen de `editionErrors`.

### Tests de Apex — `test-writer`

En **`NewBookControllerTest`**, un test nuevo por criterio C11–C12.

### Existing tests to adjust

Ninguno en Apex. Jest: los de la tarea 01 que comprueban qué recibe `saveBook` (J8) se
ajustan a la casilla marcada por defecto. En los casos de solo libro, el test desmarca la
casilla. Lo que comprueban no cambia.

### Red esperado (`scripts/gates/run-red.sh`)

| Test (criterio)               | Esperado en red     | Por qué                         |
| ----------------------------- | ------------------- | ------------------------------- |
| C11 — tipos e idiomas         | Rojo en la aserción | El stub deja las listas vacías. |
| C12 — colecciones y ubicación | Rojo en la aserción | El stub deja las listas vacías. |

### Jest — agente principal

Amplía `newBook.test.js` con J20–J30. Lo esperado sale de este documento. Comando,
anunciado antes: `npx sfdx-lwc-jest -- force-app/main/default/lwc/newBook`.

## Definition of done

**Automatic checks (agent verifies, in order):**

Controlador (`NewBookControllerTest`):

- [ ] C11 — `getFormData()`: `editionTypes` y `languages` son exactamente los valores
      activos de sus campos, en el orden del describe.
- [ ] C12 — `getFormData()`: `collections` y `houses` salen por `Normalized_Name__c`.
      Con dos casas, cada una con habitaciones, estanterías y baldas, cada habitación,
      estantería y balda trae en `parentId` el Id de su padre, y dentro de cada lista el
      orden es por `Normalized_Name__c`.

LWC (`newBook.test.js`, Jest):

- [ ] J20 — Al abrir: casilla marcada; nombre, URL, ISBN y páginas vacíos; tipo en
      «Elige un tipo» con los tipos recibidos; Idiomas con «Español» en «Seleccionados» y
      el resto en «Disponibles», en su orden; «Sin colección» y nº deshabilitado; Casa
      habilitada con «Elige una casa»; Habitación, Estantería y Balda deshabilitadas con
      «Elige antes la casa», «Elige antes la habitación» y «Elige antes la estantería».
- [ ] J21 — Casilla: al desmarcarla no se ven los campos y sale «Se guardará solo el
      libro, sin ejemplar.». Al volver a marcarla, los campos conservan lo escrito.
- [ ] J22 — Vista previa: sin URL, recuadro «Sin portada»; con URL, una imagen con esa
      URL; si la imagen da error de carga, vuelve el recuadro «Sin portada».
- [ ] J23 — Cascada: al elegir una casa se habilita Habitación con «Elige una
      habitación» y solo las habitaciones de esa casa; no se elige nada solo, aunque haya
      una. Cambiar la casa vacía Habitación, Estantería y Balda. Devolver la casa a «Elige
      una casa» deshabilita los tres.
- [ ] J24 — Colección: al elegir una se habilita el nº (sin asterisco); al volver a «Sin
      colección» el nº se vacía y se deshabilita.
- [ ] J25 — Faltas, con la casilla marcada y todo vacío salvo el título: «Falta: nombre
      de la edición, páginas, tipo de edición, ubicación de la copia.»; cada campo con su
      mensaje; en ubicación, la marca está en Casa. Con casa y habitación elegidas, la
      marca está en Estantería. `saveBook` no se llama.
- [ ] J26 — Formato: páginas 0 o 2.5 → «Las páginas deben ser un número entero mayor
      que 0.»; nº en la colección 0 → «El nº en la colección debe ser un número entero
      mayor que 0.». Con nº en la saga negativo y un autor repetido a la vez, las frases
      van en orden: saga, páginas, colección, autor.
- [ ] J27 — Casilla desmarcada con campos de edición vacíos o erróneos: no se comprueban
      y `saveBook` se llama con `edition` y `shelfId` null.
- [ ] J28 — Envío: con todo relleno, ISBN «978-84-376-0494-7» y dos idiomas,
      `saveBook` recibe la edición con `ISBN__c` «9788437604947», `Languages__c` con los
      dos valores API unidos por `;` en el orden de la metadata y el resto de campos, y
      `shelfId` = Id de la balda. Con «Seleccionados» vacío, `Languages__c` null.
- [ ] J29 — Éxito con edición (`bookId`, `editionErrors` vacío): navega a la ficha del
      libro.
- [ ] J30 — Edición fallida (`bookId`, dos `editionErrors`): «Guardado a medias» con el
      bloque «Edición y copia», los dos mensajes en líneas separadas y «No se ha creado ni
      la edición ni la copia. Lo que escribiste se conserva.», después de los bloques de
      autor.
- [ ] Los tests Jest de las tareas 01–02 siguen en verde (J8 ajustado).
- [ ] `npx sfdx-lwc-jest -- force-app/main/default/lwc/newBook` en verde, leída la salida
      entera.

Metadata (revisión del diff):

- [ ] `libraryTheme` solo gana las dos variables de esta tarea.

Gates:

- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-deploy.sh` green: deployed to `biblioteca` with the task's Apex tests passing.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

## Out of scope for this task

- «Corregir la edición» (tarea 04).
- Botones «Nueva» de colección y ubicación (tarea 05).
- Google Books (tarea 06); `docs/behaviour/` (tarea 07).
- Validaciones de la org (`ISBN_Format`, `Pages_Positive_Integer`…) y `BookService`: no se
  tocan.
