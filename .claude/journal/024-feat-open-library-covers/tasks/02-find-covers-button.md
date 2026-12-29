# Task 02 — Botón «Buscar portadas»

Branch: feat/open-library-covers
Depends on: 01
Next: 03

## Objective

Un botón en la página del libro que busca y guarda las portadas que faltan en sus ediciones.

## Context

- Para cada edición se pregunta primero a Google Books, por si ha añadido la portada, y
  después a Open Library si Google no la trae. Aquí, al revés que en los formularios, también
  se pregunta a Open Library cuando Google no conoce el ISBN o no contesta.
- La portada de Google se lee con la misma regla que ya usa la búsqueda por ISBN (`thumbnail`
  o, si falta, `smallThumbnail`, siempre con https), sin duplicarla.
- «No contesta»: en Google, estado `KO` o un `FOUND` cuyo contenido no se puede leer; en Open
  Library, `answered` false.
- Solo se guarda la portada; el libro no se guarda.
- Decisiones del plan, no escritas en la spec:
  - Una portada encontrada que no se puede guardar no cuenta como encontrada y deja la
    búsqueda como incompleta. Las demás sí se guardan.
  - Antes de pasar los límites de Salesforce por operación (100 llamadas y 120 segundos de
    espera en total), se deja de buscar y se guarda lo encontrado. Las ediciones no
    preguntadas no cuentan en M y dejan la búsqueda como incompleta. Sin test: no se puede
    simular el tiempo; se revisa en el diff.
  - Si la llamada a Apex falla entera, sale el mensaje de búsqueda incompleta.
  - Un segundo clic con una búsqueda en curso no hace nada.
- El botón va el primero, para que se vea siempre (la página enseña 3 y el resto va al
  desplegable).
- El layout del libro no define acciones y muestra las que Salesforce pone por defecto. Al
  definir una hay que listarlas todas o desaparecen. Las de hoy, en su orden, leídas en la org
  el 2026-12-29:
  - Acciones globales: `NewEvent`, `NewTask`, `NewContact`, `LogACall`.
  - Estándar: `Edit`.
  - Acciones globales: `NewOpportunity`, `NewCase`, `NewLead`, `SendEmail`.
  - Estándar: `Delete`, `Clone`, `ChangeOwnerOne`, `PrintableView`, `Share`,
    `RecordShareHierarchy`, `Submit`, `AssignRecordLabel`.

## Files to read

- `force-app/main/default/classes/OpenLibraryService.cls` — la llama (creada en la tarea 01).
- `force-app/main/default/classes/GoogleBooksService.cls` — la llama.
- `force-app/main/default/classes/NewBookController.cls` — cómo se lee hoy la portada de Google; modelo de controlador.
- `force-app/main/default/classes/NewBookControllerTest.cls` — tests que deben seguir en verde.
- `force-app/main/default/classes/OpenLibraryServiceTest.cls` — modelo del mock (creada en la tarea 01).
- `force-app/main/default/classes/LatestAdditionsControllerTest.cls` — modelo para crear libros con ediciones en tests.
- `force-app/main/default/classes/TestDataFactory.cls` — autor por defecto de los tests.
- `force-app/main/default/objects/Edition__c/fields/Cover_URL__c.field-meta.xml` — campo que se guarda.
- `force-app/main/default/objects/Book_Edition__c/fields/Edition__c.field-meta.xml` — relación libro-edición.
- `force-app/main/default/layouts/Book__c-Book Layout.layout-meta.xml` — lo cambia.
- `force-app/main/default/permissionsets/LibraryManager.permissionset-meta.xml` — lo cambia.
- `force-app/main/default/lwc/isbnLookup/isbnLookup.js` y su `.js-meta.xml` — modelo de LWC que llama a Apex.
- `force-app/main/default/lwc/isbnLookup/__tests__/isbnLookup.test.js` — modelo de Jest.

## Work order

Orden: stub y permiso → tests (`test-writer`) → Apex → LWC con Jest → acción y layout.

- **`FindCoversController`** (clase nueva, `public with sharing`):
  - `public class Result`, con `@AuraEnabled public Integer searched`,
    `@AuraEnabled public Integer found` y `@AuraEnabled public Boolean incomplete`.
  - `@AuraEnabled public static Result findCovers(Id bookId)`: C1–C7.
  - Stub: devuelve un `Result` con los tres campos a `null`.
- **`LibraryManager`**: acceso a la clase `FindCoversController`.
- **LWC `findCovers`**: acción de registro sin ventana (C8–C10).
- **Acción `Book__c.Find_Covers`**, etiqueta «Buscar portadas», que lanza `findCovers`.
- **Layout del libro**: `Find_Covers` la primera y, detrás, las acciones de `Context` en su
  orden.
- Detalles técnicos que no se deducen de los archivos, porque no hay ninguna acción en el
  proyecto. `UNVERIFIED`, los verifica el deploy:
  - La acción es un `quickAction` de tipo `LightningWebComponent`; el LWC se expone en
    `lightning__RecordAction` con `actionType` `Action` y su lógica se lanza en `invoke()`.
  - Las acciones del layout van en `platformActionList`, contexto `Record`.
  - Si el deploy rechaza alguna acción por defecto, se quita solo esa y se avisa en el Gate B.
    «Buscar portadas», `Edit`, `Delete` y `Clone` no se pueden quitar: si falla una de esas,
    parar.

### Tests — `test-writer`

`FindCoversControllerTest` (nueva): C1–C7. El mock responde según el endpoint
(`callout:GoogleBooks` o `callout:OpenLibrary`) y el ISBN, y guarda las peticiones.

### Jest — agente principal

`findCovers.test.js` (nuevo): C8–C10. Comando:
`npx sfdx-lwc-jest -- force-app/main/default/lwc/findCovers`

### Expected red

Todos los tests, de Apex y de Jest, fallan en su aserción.

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] C1 — Google trae portada: se guarda en `Cover_URL__c` con https y Open Library no
      recibe peticiones. `searched` 1, `found` 1, `incomplete` false.
- [ ] C2 — Google conoce el ISBN sin portada y Open Library la tiene: se guarda la de Open
      Library. `searched` 1, `found` 1.
- [ ] C3 — Dos ediciones: Google no conoce el ISBN de una y responde HTTP 503 con la otra;
      Open Library tiene las dos portadas: se guardan las dos. `searched` 2, `found` 2.
- [ ] C4 — Un libro con una edición con portada y otra sin ISBN, y otro libro con una edición
      con ISBN y sin portada: al buscar en el primero no hay ninguna petición y las tres
      quedan igual. `searched` 0, `found` 0, `incomplete` false.
- [ ] C5 — Dos ediciones y solo una con portada en los servicios, que contestan siempre: esa
      se guarda y la otra sigue vacía. `searched` 2, `found` 1, `incomplete` false.
- [ ] C6 — Google responde HTTP 503 y Open Library `{}`: `searched` 1, `found` 0,
      `incomplete` true.
- [ ] C7 — Dos ediciones con portada en Open Library, una con una URL de 300 caracteres, que
      no cabe en el campo: la otra se guarda. `searched` 2, `found` 1, `incomplete` true.
- [ ] C8 — Al pulsar el botón se llama a `findCovers` con el Id del libro y, al terminar, sale
      un aviso que se cierra solo, con el texto como título. Los cuatro casos:
  - `found` 2 de `searched` 3, `incomplete` true: «Portadas encontradas: 2 de 3.», tipo
    `success`.
  - `found` 0 de `searched` 2, `incomplete` false: «No se ha encontrado portada para las
    ediciones de este libro.», tipo `info`.
  - `searched` 0, `incomplete` false: «Este libro no tiene ediciones con ISBN y sin
    portada.», tipo `info`.
  - `found` 0 de `searched` 2, `incomplete` true: «No se ha podido completar la búsqueda.
    Puedes intentarlo otra vez.», tipo `warning`.
- [ ] C9 — Si la llamada a Apex falla, sale el último aviso de C8.
- [ ] C10 — Un segundo clic con la búsqueda en curso no llama otra vez a Apex; terminada, un
      clic nuevo sí llama.
- [ ] Jest en verde con el comando de arriba, leída la salida entera.
- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-deploy.sh` green: deployed to `biblioteca` with the task's Apex tests passing.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

## Out of scope for this task

- Mostrar la portada en la página del libro.
- `Book_Record_Page` y el número de botones visibles.
- El comportamiento de la búsqueda en los formularios (tarea 01).
- Triggers.
