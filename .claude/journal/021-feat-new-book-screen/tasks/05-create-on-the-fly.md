# Task 05 — Crear al vuelo («Nuevo» / «Nueva»)

Branch: feat/new-book-screen
Depends on: 04
Next: 06
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

Añadir a `newBook` los botones «Nuevo»/«Nueva» de autor, saga, universo, colección, casa,
habitación, estantería y balda. Cada uno abre un diálogo que crea el registro en la org con
`NewBookController.createOption` y lo deja elegido.

## Context (spec slice)

Copiado del spec (`021-spec.md`). El ejecutor no necesita abrir el spec.

### Dónde están los botones

- «Nuevo» en cada fila de autor (entre el rol y «Quitar»); «Nueva» al lado de «Saga»;
  «Nuevo» al lado de «Universo propio»; «Nueva» al lado de «Colección»; «Nueva» al lado de
  cada nivel de ubicación. Los de Habitación, Estantería y Balda están deshabilitados
  mientras su nivel lo está.
- En «Corregir la edición», los de colección y ubicación funcionan igual que en el alta.

### Diálogo

- Abre un diálogo modal sobre la pantalla con:
  - Título: «Nuevo autor», «Nueva saga», «Nuevo universo», «Nueva colección», «Nueva
    casa», «Nueva habitación», «Nueva estantería» o «Nueva balda».
  - Solo en habitación, estantería y balda: la línea «En: » con la ruta de lo ya elegido,
    separada por « › » (p. ej. «En: Casa › Salón › Estantería 1»). El registro se crea
    dentro del nivel elegido encima.
  - Campo «Nombre \*», vacío. (En el autor, el nombre que propone Google Books llega en la
    tarea 06.)
  - Solo en la saga: desplegable opcional «Universo», con «Sin universo» (opción inicial)
    y los universos de la org por orden alfabético; no permite crear universos.
  - El texto «Se crea ahora y se queda aunque canceles el libro.».
  - Botones «Cancelar» y «Crear».
- «Crear» guarda el registro en la org en ese momento. Si sale bien, el diálogo se cierra,
  el nuevo valor aparece en su desplegable en su posición alfabética y queda elegido (en el
  autor, en la fila desde la que se abrió). En ubicación, los niveles inferiores se vacían
  y se habilita el siguiente. Al crear una saga, el universo propio se vacía como al
  elegir cualquier saga.
- Si falla, el diálogo sigue abierto y muestra el mensaje de la org en el campo «Nombre»
  (p. ej. «Ya existe una saga con ese nombre.», «El nombre es obligatorio.»).
- «Cancelar» o la tecla Escape cierran el diálogo sin crear nada.
- El nombre se muestra como lo guarda la org (formato título).
- Al autor solo se le pide el nombre.
- Elegir el valor creado cuenta como un cambio del campo: quita su marca de error (en
  autor repetido, la de todas sus filas).
- Limitación conocida (aceptada): lo creado al vuelo y no usado se queda en la org.

### Mientras guarda el libro o la edición

- Todos los «Nuevo»/«Nueva» están deshabilitados mientras dura «Guardar» (alta y
  «Corregir la edición»).

### Decisiones de la fase 2

- Mientras el diálogo crea, sus botones «Crear» y «Cancelar» están deshabilitados y
  Escape no lo cierra.
- Si `createOption` falla sin respuesta de la org: en el campo Nombre, «No se ha podido
  crear. Inténtalo de nuevo.»; el diálogo sigue abierto.
- `createOption` devuelve la lista entera de ese nivel ya ordenada por la org; la pantalla
  la usa tal cual. Así el orden alfabético (`Normalized_Name__c`, VV.AA. primero en
  autores) no se repite en JS.
- Color nuevo en `libraryTheme`: `--library-color-overlay` (rgba(22, 35, 58, 0.55)), el
  fondo del diálogo.

### Lo que ya existe (tareas 01–04)

- `NewBookController.getFormData` con `authors` (VV.AA. primero), `sagas` (con
  `universeName`), `universes`, `collections`, `houses`, `rooms`, `bookcases`, `shelves`
  (con `parentId`).
- `newBook` con todos los desplegables, la cascada de ubicación y «Corregir la edición».
- Unicidad de nombre de esos objetos: `RecordNameUniqueness` y los triggers de cada objeto
  (habitación, estantería y balda, dentro de su padre). Mensajes, por ejemplo: «Ya existe
  una colección con ese nombre.» (`CollectionTrigger`), «Ya existe una habitación con ese
  nombre en esta casa.» (`RoomTrigger`).

## Files to read

- `force-app/main/default/classes/NewBookController.cls` — lo cambia.
- `force-app/main/default/classes/NewBookControllerTest.cls` — lo amplía `test-writer` (solo él la abre).
- `force-app/main/default/lwc/newBook/` (todo el bundle y `__tests__/newBook.test.js`) — lo cambia.
- `force-app/main/default/lwc/libraryTheme/libraryTheme.css` — lo cambia.
- `force-app/main/default/triggers/CollectionTrigger.trigger`, `RoomTrigger.trigger` — mensajes de nombre repetido (para los tests).
- `.claude/journal/021-feat-new-book-screen/example/Nuevo libro-html/Main.dc.html` — valores visuales del diálogo.

## Work order

Orden: stub de `createOption` → tests de Apex (`test-writer`) → red → implementación →
`libraryTheme`, LWC y Jest. Sin permisos nuevos: `LibraryManager` ya crea en los ocho
objetos.

### Piezas

- **`NewBookController`**:
  - `public class CreateResult` con `@AuraEnabled Id id`, `String name`, `String error` y
    `List<Option> options`.
  - `@AuraEnabled public static CreateResult createOption(String objectApiName, String name, Id parentId)`:
    - `objectApiName` solo admite `Author__c`, `Saga__c`, `Universe__c`,
      `Collection__c`, `House__c`, `Room__c`, `Bookcase__c` y `Shelf__c`. Cualquier otro
      lanza una excepción y no crea nada.
    - `parentId` va a `Room__c.House__c`, `Bookcase__c.Room__c`, `Shelf__c.Bookcase__c` o
      `Saga__c.Universe__c` (opcional en la saga); en los demás se ignora.
    - Inserta en modo usuario sin lanzar excepción. Si sale bien: `id`, `name` = `Name`
      tal como quedó guardado y `options` = la lista de ese nivel, igual que en
      `getFormData` (autores con VV.AA. primero; sagas con `universeName`; habitaciones,
      estanterías y baldas solo las hijas de `parentId`, con `parentId`). Si falla: `id`,
      `name` y `options` null, y `error` = los mensajes de la org unidos por un espacio.
- **`newBook`**: el diálogo y los botones del Context. Tras crear, el desplegable de ese
  nivel pasa a ser `options`. En habitación, estantería y balda solo se sustituyen las
  hijas de ese padre. Después se elige `id`.

### Tests de Apex — `test-writer`

En **`NewBookControllerTest`**, un test nuevo por criterio C15–C19. La unicidad y el
formato título son de `RecordNameUniqueness` / `TextNormalizer` y de los triggers, ya
probados: aquí solo se prueba que `createOption` crea, devuelve y traduce.

### Existing tests to adjust

Ninguno.

### Red esperado (`scripts/gates/run-red.sh`)

El stub devuelve un `CreateResult` vacío sin crear nada.

| Test (criterio)             | Esperado en red     | Por qué                                   |
| --------------------------- | ------------------- | ----------------------------------------- |
| C15 — autor creado          | Rojo en la aserción | El stub no crea nada.                     |
| C16 — saga con universo     | Rojo en la aserción | El stub no crea nada.                     |
| C17 — habitación en su casa | Rojo en la aserción | El stub no crea nada.                     |
| C18 — nombre repetido       | Rojo en la aserción | El stub no devuelve el mensaje de la org. |
| C19 — objeto no admitido    | Rojo en la aserción | El stub no lanza ninguna excepción.       |

No probado: «El nombre es obligatorio.» con nombre vacío (mecanismo de
`RecordNameUniqueness`, mismo camino de traducción que C18).

### Jest — agente principal

Amplía `newBook.test.js` con J37–J45 y el mock de `createOption`. Lo esperado sale de este
documento. Comando, anunciado antes:
`npx sfdx-lwc-jest -- force-app/main/default/lwc/newBook`.

## Definition of done

**Automatic checks (agent verifies, in order):**

Controlador (`NewBookControllerTest`):

- [ ] C15 — `createOption('Author__c', 'julio verne', null)`: el autor existe; `name`
      «Julio Verne»; `error` null; `options` empieza por VV.AA. y contiene el nuevo autor
      en su posición por `Normalized_Name__c`.
- [ ] C16 — `createOption('Saga__c', …, universeId)`: la saga queda con ese universo; su
      opción en `options` lleva el nombre del universo en `universeName`.
- [ ] C17 — `createOption('Room__c', …, houseA)` con otra casa B que tiene habitaciones:
      la habitación queda en la casa A; `options` solo trae habitaciones de A, ordenadas,
      con `parentId` = A.
- [ ] C18 — `createOption('Collection__c', <nombre ya usado>, null)`: `id` null;
      `error` = «Ya existe una colección con ese nombre.»; solo existe la colección de
      antes.
- [ ] C19 — `createOption('Book__c', 'X', null)`: lanza una excepción y no se crea nada.

LWC (`newBook.test.js`, Jest):

- [ ] J37 — Botones: cada uno de los ocho abre su diálogo con su título, «Nombre \*»
      vacío, el texto «Se crea ahora y se queda aunque canceles el libro.», «Cancelar» y
      «Crear». Habitación, Estantería y Balda: su «Nueva» está deshabilitada hasta elegir
      el nivel de encima.
- [ ] J38 — Ruta: con casa «Casa», habitación «Salón» y estantería «Estantería 1»
      elegidas, «Nueva balda» muestra «En: Casa › Salón › Estantería 1» y `createOption`
      recibe `Shelf__c` con el Id de la estantería. Autor, saga, universo, colección y
      casa no muestran «En: ».
- [ ] J39 — Saga: el diálogo tiene «Universo» con «Sin universo» y los universos;
      `createOption` recibe el universo elegido como `parentId` (null con «Sin universo»).
      Los demás diálogos no tienen ese desplegable.
- [ ] J40 — Éxito: el diálogo se cierra, el desplegable pasa a `options` y queda elegido
      `id`. En el autor, en la fila desde la que se abrió y no en otras. En la saga, el
      universo propio queda vacío. En la casa, Habitación queda habilitada en «Elige una
      habitación» y Estantería y Balda vacías y deshabilitadas.
- [ ] J41 — Fallo: con `error`, el diálogo sigue abierto y muestra el mensaje en el campo
      Nombre; si la promesa se rechaza, muestra «No se ha podido crear. Inténtalo de
      nuevo.».
- [ ] J42 — «Cancelar» y Escape cierran sin llamar a `createOption`.
- [ ] J43 — Mientras crea: «Crear» y «Cancelar» deshabilitados; un segundo clic en «Crear»
      no vuelve a llamar; Escape no cierra.
- [ ] J44 — Mientras guarda el libro (y en «Corregir la edición» mientras guarda la
      edición), todos los «Nuevo»/«Nueva» visibles están deshabilitados.
- [ ] J45 — En «Corregir la edición», «Nueva colección» y «Nueva casa» abren su diálogo y
      lo creado queda elegido.
- [ ] Los tests Jest de las tareas 01–04 siguen en verde.
- [ ] `npx sfdx-lwc-jest -- force-app/main/default/lwc/newBook` en verde, leída la salida
      entera.

Metadata (revisión del diff):

- [ ] `libraryTheme` solo gana `--library-color-overlay`.

Gates:

- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-deploy.sh` green: deployed to `biblioteca` with the task's Apex tests passing.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

## Out of scope for this task

- Nombre propuesto por Google en el diálogo de autor (tarea 06).
- Borrar lo creado y no usado (fuera de la spec: limitación aceptada).
- Triggers, `RecordNameUniqueness`, `TextNormalizer`: no se tocan.
