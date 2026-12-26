# Task 01 — Pantalla «Nuevo libro»: libro y autores

Branch: feat/new-book-screen
Depends on: none
Next: 02
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

Habilitar «Nuevo libro» en la home y entregar la pantalla `newBook`, que crea un libro con
sus autores mediante `BookService.createBook`, con comprobaciones, «Guardado a medias»
(fallo de autores) y salida. Todavía sin saga, sin edición, sin «Nuevo»/«Nueva» y sin
Google Books.

## Context (spec slice)

Copiado del spec (`021-spec.md`). El ejecutor no necesita abrir el spec.

### Apertura

- Al pulsar «Nuevo libro» en la home se abre la pantalla «Nuevo libro» (pantalla nueva,
  no un modal), en la misma pestaña del navegador y dentro de la app Biblioteca.
- La pantalla no aparece como pestaña en la barra de navegación de la app: solo se llega
  desde el botón de la home.
- La pantalla siempre se abre vacía (con los valores iniciales que fija esta spec); no
  recuerda lo que se dejó a medias en una visita anterior.
- Home (tarjeta «Añadir»): el botón «Nuevo libro» pasa de deshabilitado a abrir la
  pantalla; «Nueva edición» sigue deshabilitado y «Nueva copia» no cambia.
- Solo para usuarios con el permission set `LibraryManager`.

### Disposición (diseño de referencia)

- `example/Nuevo libro@2x.png` y `example/Nuevo libro-html/Main.dc.html`, en la carpeta
  del journal. Los valores visuales (colores, tamaños, espaciados, radios, disposición) se
  replican de la maqueta. Los valores de ejemplo de la maqueta (opciones, autores) son
  ilustrativos: los reales salen de la org.
- Título «Nuevo libro». A la izquierda, tarjetas «Libro» y «Autores». A la derecha va la
  tarjeta «Edición y copia», que llega en la tarea 03. Abajo, barra con mensaje de estado y
  botones «Cancelar» y «Guardar». La tarjeta de Google Books llega en la tarea 06.

### Libro

- «Título \*» (`Name`), «Subtítulo» (`Subtitle__c`) y «Sinopsis» (`Synopsis__c`, área de
  texto) empiezan vacíos. El título es obligatorio (ver comprobaciones); el formato título
  lo aplica la org al guardar.
- Estado de lectura (`Reading_Status__c`) y Etiquetas (`Tags__c`) muestran siempre los
  valores activos de la org, con su etiqueta y en el orden de la metadata, sin reordenar.
  Un valor añadido a la metadata aparece en la pantalla sin cambiarla.
- Valores iniciales: Estado de lectura «Pendiente» (`Pending`); Etiquetas sin ninguna
  seleccionada.
- La casilla de `Is_Comic__c` se rotula «Es cómic» y empieza desmarcada.

### Selector doble (Etiquetas)

- Dos listas, «Disponibles» y «Seleccionadas», y entre ellas los botones ▶ y ◀.
- Pulsar un valor lo marca (fondo azul claro); pulsarlo otra vez lo desmarca. Se pueden
  marcar varios a la vez, en una lista o en las dos.
- ▶ pasa a «Seleccionadas» todos los marcados de «Disponibles»; ◀ devuelve a
  «Disponibles» todos los marcados de «Seleccionadas». Tras mover no queda nada marcado.
  Sin nada marcado en la lista de origen, el botón no hace nada.
- Las dos listas siguen siempre el orden de la metadata: un valor que vuelve a una lista
  recupera su posición.
- Sin límites: se puede seleccionar todo o nada.
- (Idiomas usa el mismo selector en la tarea 03, con «Seleccionados».)

### Autores

- Al abrir hay una fila vacía: autor en «Elige un autor» y rol «Autor» (`Author`).
- Cada fila tiene: desplegable de autor; desplegable de rol; botón «Quitar». (El botón
  «Nuevo» de cada fila llega en la tarea 05.)
  - Autor: «Elige un autor» (opción inicial); después VV.AA. (el autor con `Code__c` =
    `VVAA`) en primer lugar; después el resto de autores de la org por orden alfabético
    de nombre normalizado.
  - Rol (`Book_Author__c.Role__c`): los valores de la org en el orden de la metadata
    (Autor, Ilustrador, Autor e Ilustrador).
  - «Quitar» elimina la fila.
- «Añadir autor» añade una fila vacía al final, sin límite de filas.
- Sin ninguna fila se muestra «Sin autores, el libro se guarda con VV.AA.».
- Al guardar:
  - Las filas en «Elige un autor» se ignoran. Si no queda ninguna fila con autor, el libro
    se guarda con VV.AA. (rol «Autor»), como ya hace el alta.
  - Si el mismo autor está en dos o más filas, no se guarda nada y se avisa en pantalla.
  - VV.AA. elegido junto a autores reales se guarda tal cual: el libro queda con todos
    ellos (caso antología).
  - Los autores se vinculan en el orden de las filas.

### Guardar: comprobaciones de la pantalla (las de esta tarea)

- Al pulsar «Guardar», antes de enviar nada a la org, la pantalla comprueba, en este
  orden: 1. Título (vacío o solo espacios = falta). … 4. Autores: cada autor elegido en más
  de una fila = error. (Los puntos 2 y 3, saga y edición, llegan en las tareas 02 y 03.)
- Si algo falla no se envía nada. La barra inferior muestra en rojo (`#a3211b`): primero
  «Falta: » con los que falten, en minúsculas, separados por «, », terminado en punto
  (aquí solo puede faltar «título»: «Falta: título.»); detrás, una frase por cada error de
  autor repetido.
- Autor repetido: «{Autor} está en más de una fila de Autores.», una vez por autor.
- Además, cada campo con error tiene borde rojo (`#a3211b`) y debajo su mensaje en rojo:
  «Falta el título.», o el mensaje de autor repetido. En autor repetido se marca el
  desplegable de autor de todas las filas con ese autor.
- La marca de un campo desaparece en cuanto el usuario lo cambia (en autor repetido, la
  de todas sus filas cuando cambia cualquiera de ellas). El mensaje de la barra se queda
  hasta el siguiente «Guardar».
- La pantalla no comprueba título repetido para el mismo autor: lo dice la org al guardar.

### Guardar: mientras guarda

- Mientras guarda, «Guardar» está deshabilitado y dice «Guardando…»; «Cancelar» también
  está deshabilitado. Los campos no se bloquean.
- Un segundo «Guardar» no es posible mientras dura: un doble clic no crea el libro dos
  veces.
- Al terminar, según el resultado, los botones vuelven a su estado.

### Guardar: resultado

- Todo creado (libro y todos los autores elegidos): se abre la ficha del libro.
- El libro no se crea (falla el propio libro, o algún autor choca por «ya tiene otro libro
  con este título», que deshace el alta entera): la pantalla sigue con todo lo escrito y la
  barra inferior muestra en rojo los mensajes de la org, una frase por mensaje.
- El libro se crea pero falla algún autor: el formulario se sustituye, en la misma
  pantalla, por el resultado «Guardado a medias» (diseño `example/Guardado a medias@2x.png`):
  - Título: «{Título}» se ha guardado, pero no entero (con el título entre comillas
    angulares) y el título tal como lo guardó la org.
  - Tarjeta «Guardado»: «Libro: {título}»; una línea «Autor: {nombre}» por cada autor
    vinculado, en el orden de las filas; si no se vinculó ninguno y el sistema puso VV.AA.,
    «Autor: VV.AA.».
  - Tarjeta con borde y título rojos «No se ha guardado»: un bloque por cada autor que
    falló, en el orden de las filas, con «Autor: {nombre}» en negrita, el mensaje de la org
    y «Puedes añadirlo desde la ficha del libro.». Los bloques se separan con una línea
    fina. (El bloque «Edición y copia» llega en la tarea 03.)
  - Botón principal «Ir al libro», abajo a la derecha: abre la ficha del libro.
  - No hay «Cancelar». Salir por la barra de navegación deja el libro creado y pierde lo no
    guardado.

### Salida

- «Cancelar» vuelve a la home sin pedir confirmación, aunque haya datos escritos, y no
  guarda nada del libro.
- Tras guardar con éxito se abre la ficha del libro recién creado.

### Decisiones de la fase 2 (en `021-decisions.md`)

- Nombres: LWC `newBook`, etiqueta «Nuevo libro»; controlador `NewBookController`; test
  `NewBookControllerTest`.
- Orden alfabético = `Normalized_Name__c`.
- Carga inicial fallida: en vez del formulario, aviso rojo «No se ha podido cargar la
  pantalla. Inténtalo de nuevo.» con el botón «Cancelar», que lleva a la home. «Guardar»
  sin respuesta de la org: en la barra, en rojo, «No se ha podido guardar. Inténtalo de
  nuevo.», sin perder lo escrito. El detalle del error no se enseña ni se registra.
- Colores nuevos en `libraryTheme`. Los de esta tarea: `--library-color-error` (#a3211b)
  y `--library-color-selected-background` (#cfe2f6). Los deshabilitados usan las
  variables `disabled` que ya existen.

### Restricciones

- Los libros solo se pueden crear con el alta (`BookService`); la pantalla crea a través de
  `BookService.createBook`, nunca directamente. Si el libro se crea, se conserva aunque
  fallen autores (comportamiento actual).
- Mensajes al usuario en castellano, no técnicos.

## Files to read

- `force-app/main/default/classes/BookService.cls` — lo llama `saveBook` (contrato de `createBook` y `BookResult`).
- `force-app/main/default/classes/BookSearchController.cls` — modelo de controlador (`Option`, valores activos de una lista).
- `force-app/main/default/lwc/addRecords/addRecords.js`, `.html` — lo cambia (botón «Nuevo libro»).
- `force-app/main/default/lwc/addRecords/__tests__/addRecords.test.js` — lo cambia (A2) y es el modelo del mock de `lightning/navigation`.
- `force-app/main/default/lwc/addRecords/addRecords.css` — modelo de botones con `libraryTheme`.
- `force-app/main/default/lwc/bookSearch/bookSearch.js` — modelo de llamadas imperativas a Apex, estado limpio en `connectedCallback` y navegación.
- `force-app/main/default/lwc/bookSearch/__tests__/bookSearch.test.js` — modelo de mocks de Apex y `flushPromises`.
- `force-app/main/default/lwc/libraryTheme/libraryTheme.css` — lo cambia (colores nuevos).
- `force-app/main/default/permissionsets/LibraryManager.permissionset-meta.xml` — lo cambia (`classAccesses`).
- `.claude/journal/021-feat-new-book-screen/example/Nuevo libro-html/Main.dc.html` — valores visuales.
- `.claude/journal/021-feat-new-book-screen/example/Guardado a medias@2x.png` — diseño del resultado.

## Work order

Orden: stub de `NewBookController` → permiso, `libraryTheme`, LWC y home → tests de Apex
(`test-writer`) → red → implementación del controlador → Jest.

### Piezas

- **`NewBookController`** (`with sharing`, consultas `WITH USER_MODE`). Firmas públicas,
  que usan los tests y las tareas siguientes:
  - `public class Option` con `@AuraEnabled` `String label`, `String value`, `Id parentId`
    y `String universeName`. En esta tarea solo se rellenan `label` y `value`; los otros
    dos quedan null (los usan las tareas 02 y 03).
  - `public class FormData` con `@AuraEnabled List<Option>` `readingStatuses`, `tags`,
    `roles` y `authors`. Las tareas 02 y 03 le añaden más listas.
  - `@AuraEnabled public static FormData getFormData()`:
    - `readingStatuses`, `tags`, `roles`: valores activos de `Book__c.Reading_Status__c`,
      `Book__c.Tags__c` y `Book_Author__c.Role__c`, en el orden de la metadata
      (`label` = etiqueta, `value` = API).
    - `authors`: `label` = `Name`, `value` = Id. Primero VV.AA. (`Code__c` = `VVAA`) si
      existe; después el resto, por `Normalized_Name__c`. `LIMIT 5000`.
  - `public class AuthorFailure` con `@AuraEnabled Id authorId` y `String message`.
  - `public class SaveResult` con `@AuraEnabled` `Id bookId`, `String bookName`,
    `List<String> errors`, `List<AuthorFailure> authorFailures`,
    `Boolean defaultAuthorLinked` y `List<String> editionErrors` (listas nunca null).
  - `@AuraEnabled public static SaveResult saveBook(Book__c book, List<Book_Author__c> authors, Edition__c edition, Id shelfId)`:
    llama a `BookService.createBook` con esos cuatro valores y traduce su `BookResult`.
    `bookName` = `Name` del libro tal como quedó guardado (null si no hay `bookId`).
    `editionErrors` = los errores de la edición, si se pidió edición y falló; vacío si no
    se pidió o se creó. Esta tarea solo envía `edition` null desde la pantalla, pero el
    contrato entero se entrega y se prueba aquí.
- **`LibraryManager`**: `classAccesses` `NewBookController` / `enabled` `true`, en orden
  alfabético. `LibraryReader` no cambia (lección de la rama 016).
- **`libraryTheme`**: las dos variables de esta tarea (ver Context).
- **LWC `newBook`**: target `lightning__UrlAddressable`, `isExposed` true, `masterLabel`
  «Nuevo libro». Sin FlexiPage ni pestaña. Detalle técnico: que un LWC con ese target se
  abre con `standard__component` y `componentName` `c__newBook` dentro de la app actual,
  sin pestaña en la barra, está documentado por Salesforce, pero no se ha comprobado en
  esta org: `UNVERIFIED`. Se comprueba en el deploy y en la revisión final del
  propietario.
  - Al conectarse, deja todo en sus valores iniciales y hace una sola llamada a
    `getFormData`. Hasta que responde, solo se ve el título. Detalle técnico: que Lightning
    vuelva a conectar el componente en cada visita es `UNVERIFIED`; con reiniciar en
    `connectedCallback` se cumple «siempre se abre vacía» mientras el componente se
    vuelva a conectar.
  - Envía a `saveBook` un `Book__c` con `Name` (tal cual, sin recortar), `Subtitle__c`,
    `Synopsis__c`, `Reading_Status__c`, `Is_Comic__c` y `Tags__c` (valores API unidos con
    `;`, en el orden de la metadata; null si no hay ninguno). También envía la lista de
    `Book_Author__c` (`Author__c`, `Role__c`) de las filas con autor, en el orden de las
    filas, y `edition` y `shelfId` null.
  - Nombres de autor en «Guardado a medias» y en el mensaje de repetido: la etiqueta de la
    opción del desplegable. Autores vinculados = las filas enviadas menos las que vuelven
    en `authorFailures`.
  - Mensajes de la org en la barra: los de `errors`, en su orden, separados por un
    espacio.
  - Navegación: ficha del libro → `standard__recordPage` (`Book__c`, `view`); home →
    `standard__navItemPage` con `apiName` `Library_Home`.
- **`addRecords`**: «Nuevo libro» habilitado, navega a
  `{ type: "standard__component", attributes: { componentName: "c__newBook" } }`.

### Tests de Apex — `test-writer`

Delegar en `test-writer`: clase nueva **`NewBookControllerTest`**, un test por criterio
C1–C8 de la «Definition of done», con llamadas directas a los métodos estáticos. Es la
capa de traducción sobre `BookService`, que ya tiene sus tests (`BookServiceTest`): aquí
solo se prueba el cableado, no las reglas del alta otra vez. Indicaciones:

- Datos: `TestDataFactory.insertDefaultAuthor()` para VV.AA. Las baldas para la edición
  se crean con su casa, habitación y estantería, como en `CopyTriggerTest`. Las ediciones
  van con `Pages__c` y `Edition_Type__c`, como el resto de tests.
- Picklists: lo esperado es la lista de valores activos del describe del campo, en su
  orden.

### Existing tests to adjust

- Apex: ninguno.
- Jest (agente principal): `addRecords.test.js` A2. «Nuevo libro» ya no está
  deshabilitado; «Nueva edición» sigue deshabilitado y no navega. Se añade un test: «Nuevo
  libro» navega a `c__newBook`.

### Red esperado (`scripts/gates/run-red.sh`)

El stub devuelve un `FormData` con listas vacías y un `SaveResult` con listas vacías,
`bookId` null y sin llamar a `BookService`.

| Test (criterio)              | Esperado en red     | Por qué                                           |
| ---------------------------- | ------------------- | ------------------------------------------------- |
| C1 — listas de valores       | Rojo en la aserción | El stub devuelve listas vacías.                   |
| C2 — autores, VV.AA. primero | Rojo en la aserción | El stub devuelve listas vacías.                   |
| C3 — libro con autores       | Rojo en la aserción | El stub no crea nada.                             |
| C4 — sin autores, VV.AA.     | Rojo en la aserción | El stub no crea nada.                             |
| C5 — libro rechazado         | Rojo en la aserción | El stub no devuelve los mensajes de la org.       |
| C6 — autor que falla         | Rojo en la aserción | El stub no crea nada.                             |
| C7 — con edición creada      | Rojo en la aserción | El stub no crea nada.                             |
| C8 — edición rechazada       | Rojo en la aserción | El stub no crea nada ni devuelve `editionErrors`. |

No probado (Apex):

- El autor que choca por título repetido deshace el alta: es lógica de `BookService`, ya
  probada en `BookServiceTest`. La traducción es la misma que en C5.
- `with sharing` y modo usuario: revisión del código.

### Jest — agente principal

`newBook/__tests__/newBook.test.js`, con mocks de `getFormData` y `saveBook` y el mock de
`lightning/navigation` de `addRecords.test.js`. Lo esperado sale de este documento, no del
código. Un test por criterio J1–J14. Antes de ejecutarlo se anuncia el comando y se espera
la aprobación: `npx sfdx-lwc-jest -- force-app/main/default/lwc/newBook force-app/main/default/lwc/addRecords`.

## Definition of done

**Automatic checks (agent verifies, in order):**

Controlador (`NewBookControllerTest`):

- [ ] C1 — `getFormData()`: `readingStatuses`, `tags` y `roles` son exactamente los
      valores activos de sus campos, en el orden del describe, con `label` y `value`.
- [ ] C2 — `getFormData().authors`: con VV.AA. y tres autores cuyo orden por `Name` y por
      `Normalized_Name__c` difiere (por ejemplo, uno que empieza por «El »), VV.AA. sale
      primero y los demás por `Normalized_Name__c`. Cada opción lleva `label` = `Name` y
      `value` = Id.
- [ ] C3 — `saveBook` con un título en minúsculas y dos autores con roles distintos, sin
      edición: `bookId` del libro creado; `bookName` en formato título, tal como lo
      guardó la org; `errors`, `authorFailures` y `editionErrors` vacíos;
      `defaultAuthorLinked` false. Los dos Libro-Autor existen con su rol.
- [ ] C4 — `saveBook` sin autores (lista vacía): libro creado, `defaultAuthorLinked` true.
- [ ] C5 — `saveBook` con título en blanco: `bookId` y `bookName` null; `errors` contiene
      «El título es obligatorio.»; no se crea ningún libro.
- [ ] C6 — `saveBook` con el mismo autor dos veces: libro creado (`bookId` con valor) y
      un `authorFailures` con ese `authorId` y un mensaje no vacío.
- [ ] C7 — `saveBook` con edición válida y balda: `editionErrors` vacío; la edición, su
      Libro-Edición con el libro y la copia en la balda existen.
- [ ] C8 — `saveBook` con edición de ISBN mal formado: libro creado; `editionErrors`
      contiene el mensaje de la regla `ISBN_Format`; no queda ninguna edición.

LWC (`newBook.test.js`, Jest):

- [ ] J1 — Al montarlo: una llamada a `getFormData`. Con datos: título «Nuevo libro»;
      Título, Subtítulo y Sinopsis vacíos; Estado de lectura con las opciones recibidas en
      su orden y «Pendiente» (`Pending`) elegido; «Es cómic» desmarcado; Etiquetas: todas
      en «Disponibles», en su orden, y «Seleccionadas» vacía; una fila de autor con
      «Elige un autor» y rol `Author`.
- [ ] J2 — Desplegable de autor: «Elige un autor» y después las opciones recibidas, en el
      orden recibido. Rol: las opciones recibidas en su orden.
- [ ] J3 — Carga fallida: solo el aviso con `role="alert"` y el texto exacto y
      «Cancelar». «Cancelar» navega a la home. No se ve el formulario.
- [ ] J4 — Selector doble: marcar dos valores de «Disponibles» y pulsar ▶ los pasa a
      «Seleccionadas», en el orden de la metadata, y no queda nada marcado. Pulsar dos
      veces un valor lo desmarca. ◀ con un valor marcado lo devuelve a su posición
      original en «Disponibles». ▶ sin nada marcado en «Disponibles» no cambia nada,
      aunque haya marcados en «Seleccionadas».
- [ ] J5 — Filas: «Añadir autor» añade una fila vacía al final; «Quitar» quita esa fila;
      sin filas se ve «Sin autores, el libro se guarda con VV.AA.».
- [ ] J6 — Falta el título (vacío o solo espacios): «Guardar» no llama a `saveBook`; la
      barra dice «Falta: título.»; el campo Título tiene la marca de error y debajo «Falta
      el título.». Al escribir en Título la marca desaparece y el mensaje de la barra se
      queda.
- [ ] J7 — Autor repetido: dos filas con el mismo autor y una tercera con otro →
      `saveBook` no se llama; la barra dice «{Autor} está en más de una fila de
      Autores.»; las dos filas repetidas tienen la marca y la tercera no. Al cambiar una
      de ellas desaparecen las dos marcas. Con título vacío a la vez, la barra dice
      «Falta: título. {Autor} está en más de una fila de Autores.».
- [ ] J8 — Envío: con título, dos etiquetas seleccionadas, «Es cómic» marcado, filas
      [autor A / Ilustrador, «Elige un autor», autor B / Autor], `saveBook` recibe el
      libro con esos campos, `Tags__c` con los dos valores API unidos por `;` en el orden
      de la metadata, autores [A/Illustrator, B/Author] en ese orden, y `edition` y
      `shelfId` null.
- [ ] J9 — Mientras guarda: «Guardar» deshabilitado y con «Guardando…», «Cancelar»
      deshabilitado; un segundo clic en «Guardar» no llama otra vez a `saveBook`. Si el
      resultado es el de J11, los dos botones vuelven a su estado.
- [ ] J10 — Éxito (`bookId` sin fallos): navega a la ficha del libro.
- [ ] J11 — Libro no creado (`bookId` null, dos `errors`): no navega; la barra muestra
      los dos mensajes en rojo, en su orden; los campos conservan lo escrito. Si
      `saveBook` falla (promesa rechazada): la barra dice «No se ha podido guardar.
      Inténtalo de nuevo.».
- [ ] J12 — Guardado a medias (`bookId`, `bookName` «La Isla», un `authorFailures` del
      autor B, con filas A y B): sin formulario; título «La Isla» se ha guardado, pero no
      entero (con comillas angulares); «Guardado» con «Libro: La Isla» y «Autor: {A}»;
      «No se ha guardado» con «Autor: {B}», el mensaje y «Puedes añadirlo desde la ficha
      del libro.»; sin «Cancelar»; «Ir al libro» navega a la ficha. Con
      `defaultAuthorLinked` true y todos los autores fallidos, «Guardado» muestra «Autor:
      VV.AA.».
- [ ] J13 — «Cancelar» navega a la home sin llamar a `saveBook`.
- [ ] J14 — Volver a montar el componente tras escribir datos lo muestra con los valores
      iniciales.
- [ ] `addRecords.test.js`: A2 ajustado y test nuevo de navegación a `c__newBook`.
- [ ] `npx sfdx-lwc-jest -- force-app/main/default/lwc/newBook force-app/main/default/lwc/addRecords`
      en verde, leída la salida entera.

Metadata (revisión del diff):

- [ ] `LibraryManager` solo gana `classAccesses` de `NewBookController`; `LibraryReader`
      sin cambios.
- [ ] `libraryTheme` solo gana las dos variables de esta tarea.

Gates:

- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-deploy.sh` green: deployed to `biblioteca` with the task's Apex tests passing.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

## Out of scope for this task

- Saga, nº en la saga y universo (tarea 02).
- Tarjeta «Edición y copia», Idiomas y bloque «Edición y copia» del resultado (tarea 03).
- «Corregir la edición» (tarea 04).
- Botones «Nuevo»/«Nueva» y diálogos (tarea 05).
- Google Books (tarea 06); `docs/behaviour/` (tarea 07).
- `BookService`, objetos, campos, triggers, FlexiPages y pestañas.
