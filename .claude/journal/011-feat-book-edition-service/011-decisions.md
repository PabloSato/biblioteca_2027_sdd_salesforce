# Journal 011 — feat/book-edition-service — Decisions

Branch: feat/book-edition-service

## Decisions log

<!-- Append-only. Add newest entries at the bottom. Never edit or delete past entries. -->

### 2026-12-18 — Tarea 01: `Author__c.Code__c` y datos de ejemplo limpiados

Decision: Se limpiaron los datos de ejemplo con `node scripts/sample-data.js clean` (41 registros borrados) antes de cualquier deploy de la rama. Se creó `Author__c.Code__c` («Código», texto de 20, External ID, único sin distinguir mayúsculas, opcional) con su permiso en `LibraryManager`, y no está en el layout. VV.AA. (`a07fj00001SqnN4AAJ`) tiene `Code__c` = `VVAA` en el seed y en la org (`sf data update record`, con aprobación del owner). Deploy a `biblioteca` correcto; gates en verde (393/393 tests, lint sin Critical ni High).
Why: Que `BookService` y los handlers encuentren VV.AA. por `Code__c` = `VVAA` y nunca por un Id escrito en el código.
Alternatives rejected: Ninguna.
Files touched: `force-app/main/default/objects/Author__c/fields/Code__c.field-meta.xml`, `force-app/main/default/permissionsets/LibraryManager.permissionset-meta.xml`, `data/seed/Author__c.json`

### 2026-12-18 — Tarea 01: Prettier reformatea la etiqueta `description` larga

Decision: `prettier --write` partió `<description>` de `Code__c.field-meta.xml` en dos líneas (`<description` / `>Código…</description>`). Es XML válido y el texto no cambia; se dejó así para que el pre-commit pase.
Why: La línea larga hacía que Prettier marcara el archivo, y el pre-commit ejecuta Prettier sobre los archivos en staging.
Alternatives rejected: Acortar la descripción (no se cambia un texto que la tarea fija literalmente).
Files touched: `force-app/main/default/objects/Author__c/fields/Code__c.field-meta.xml`

### 2026-12-18 — Tarea 02: guard de alta directa, marca `Skip_Author_Guard__c` y VV.AA. automático

Decision: `Book__c` rechaza el insert sin `Skip_Author_Guard__c` = `true` (error de registro, mensaje del spec). La marca se pone a `false` en before insert y before update. Tras el insert, los libros con marca reciben VV.AA. (`Role__c` = `Author`) en `after insert`; si falta VV.AA. o el enlace no se guarda, el libro no se crea con el mensaje del spec. Se añadieron `BookHandler.applySkipGuard`, `BookAuthorHandler.findDefaultAuthorId`, `rememberFlaggedBooks` y `linkDefaultAuthor`, y `after insert` en `BookTrigger`. Para saber qué libros traían la marca en el `after insert`, `rememberFlaggedBooks` guarda una lista paralela que solo cuenta los registros sin errores al final del before insert (se recalcula en cada ejecución). Rojo: exactamente los 7 tests nuevos fallaron por aserción (393/400). Verde: 400/400, lint sin Critical ni High (nuevas Moderate: complejidad ciclomática de `linkDefaultAuthor` y parámetro Boolean de `applySkipGuard`), cobertura ≥ 90 % por clase, deploy a `biblioteca` correcto (`0Affj00000eUEuXCAW`).
Why: Que un libro siempre tenga al menos un autor y que solo el alta de libros (tarea 07) o las cargas con la marca puedan crearlo.
Alternatives rejected: Enlazar VV.AA. a todos los libros del `after insert` sin lista paralela (se rompería en la tarea 07, cuando el servicio cree libros sin la marca).
Files touched: `force-app/main/default/objects/Book__c/fields/Skip_Author_Guard__c.field-meta.xml`, `force-app/main/default/permissionsets/LibraryManager.permissionset-meta.xml`, `force-app/main/default/classes/BookHandler.cls`, `force-app/main/default/classes/BookAuthorHandler.cls`, `force-app/main/default/triggers/BookTrigger.trigger`, `force-app/main/default/classes/TestDataFactory.cls`, `force-app/main/default/classes/BookTriggerTest.cls` y los tests existentes ajustados.

### 2026-12-18 — Tarea 02: Regla B ampliada y diffs de tests no revisados

Decision: El owner amplió la Regla B con `BookTriggerTest.deleteBookWithEditionKeepsItsAuthors` y `deletingBookInListIsBlocked` (el recuento de `Book_Author__c` excluye a VV.AA.), porque el enlace automático los habría roto. `TestDataFactory.insertDefaultAuthor()` se llama en cada método y no en los helpers, porque `Code__c` es único. El owner aceptó cerrar la tarea sin leer el diff de las otras 12 clases de test existentes ajustadas (`git diff` está bloqueado por `guard-bash.py` para tests): solo se revisó `BookTriggerTest` entera. La garantía es que los 393 tests existentes pasaban en rojo y siguen pasando.
Why: Cada método que inserta un libro necesita VV.AA. antes (Regla A) y los recuentos de enlaces por libro deben ignorarla (Regla B).
Alternatives rejected: Leer entero cada archivo con Read para revisar las Reglas A y B (mucho contexto y no da el diff).
Files touched: `.claude/journal/011-feat-book-edition-service/tasks/02-book-insert-guard.md`, clases de test ajustadas por `test-writer`.

### 2026-12-19 — Tarea 03: guard de alta directa de `Edition__c` y marca `Skip_Copy_Guard__c`

Decision: `Edition__c` rechaza el insert sin `Skip_Copy_Guard__c` = `true` (error de registro, mensaje del spec). La marca se pone a `false` en before insert y before update. Se añadieron `EditionHandler.requireSkipFlagOnInsert` (solo se llama en insert, `Trigger.isInsert`) y `EditionHandler.clearSkipFlag`, ambos antes de las dos llamadas existentes del trigger, que no cambian. Campo y permiso escritos por `sf-admin`, sin diferencias con la asignación; el campo no está en ningún layout. `test-writer` añadió 4 tests a `EditionTriggerTest` y aplicó la Regla A (`Skip_Copy_Guard__c = true` en los builders de `Edition__c`) en `EditionTriggerTest`, `BookEditionTriggerTest`, `BookTriggerTest`, `ShelfTriggerTest` y `CollectionTriggerTest`, sin tocar aserciones. Rojo: exactamente los 4 tests nuevos fallaron por aserción (400/404 pasaban). Verde: 404/404, lint sin Critical ni High, cobertura ≥ 90 % por clase, deploy a `biblioteca` correcto (`0Affj00000eUMYjCAO`).
Why: Que una edición solo se cree con el alta de ediciones (tarea 07), junto con su primera copia, o con la marca en cargas de datos y tests.
Alternatives rejected: Ninguna.
Files touched: `force-app/main/default/objects/Edition__c/fields/Skip_Copy_Guard__c.field-meta.xml`, `force-app/main/default/permissionsets/LibraryManager.permissionset-meta.xml`, `force-app/main/default/classes/EditionHandler.cls`, `force-app/main/default/triggers/EditionTrigger.trigger`, `EditionTriggerTest.cls` y las clases de test ajustadas por Regla A.

### 2026-12-19 — Tarea 03: cobertura de la Regla A sin poder buscar en los tests

Decision: `test-writer` no pudo listar la carpeta `classes/` ni hacer `grep` (el shell solo le deja ejecutar el gate; `guard-bash.py` también me bloqueó el `grep` a mí), así que la Regla A se aplicó sobre las clases que localizó por nombre. La comprobación real fue el gate completo con la implementación aplicada: 404/404, sin ningún fallo con el mensaje del guard.
Why: Una clase de test que inserte `Edition__c` sin la marca fallaría con el mensaje del guard; no falló ninguna.
Alternatives rejected: Buscar `Edition__c` en los tests con `grep` por el shell (bloqueado por el hook; no se rodea).
Files touched: ninguno.

### 2026-12-19 — Replanificación: tarea nueva 04 de recorte de tests y tareas pendientes rehechas

Decision: El owner pidió recortar la suite de Apex (404 métodos, más de 7 minutos) aplicando las reglas actualizadas de `.claude/rules/testing.md` y `.claude/agents/test-writer.md`. Se añadió la tarea 04 `trim-existing-tests`, que va justo después de las tareas hechas, y las pendientes se renumeraron de 05 a 10. Con ella la suite pasa de 404 a 200 métodos: se borran 221, se añaden 7 a `RecordNameUniquenessTest` y `LocationHandlerTest`, y la clase nueva `BookListNumberingTest` tiene 10. La ejecuta `test-writer` con `Existing tests to adjust`, que lista cada método: si se borra o, si cambia, cómo exactamente. El owner fijó además:

- Lo que el mecanismo no cubría (espacios interiores, metacaracteres LIKE, renombrarse a sí mismo, intercambio de nombres, «el primero gana», bloqueo de borrado y un error por registro con varios hijos, numeración de las listas) va a la clase del mecanismo y se quita de cada objeto.
- Los «borrar sin hijos funciona» de los objetos que usan `LocationHandler.blockDeleteWithChildren` se quitan. Universo conserva el suyo porque su bloqueo es código propio.
- El borrado en cascada de una lista lo hace la plataforma, según la decisión del 2026-12-13 de la rama 007. Se queda un solo test que lo protege, `BookListTriggerTest.deletingListDeletesEverythingInside`, porque depende de que fase y carril sean SetNull.
- `bulkSkipFlagInsertLinksOneDefaultAuthorEach` y `bulkInsertWithoutSkipFlagIsRejected` de Libro pasan a 3 registros, porque prueban la alineación por libro en el after insert. El de Edición y `changingOnlyRoleDoesNotRecheck` se borran, porque los cubren tests de un solo registro o no prueban nada.
- En la 07, `changingOnlyShelfKeepsEdition` se queda como guarda negativa.
- Las tareas pendientes se reescribieron con las reglas nuevas:
  - 05: `bulkRejectsLaterDuplicateOnly` de Libro-Autor pasa a 3 registros.
  - 06: de 9 a 7 tests, y se borra `bulkReplaceFlag`.
  - 07: de 7 a 6 tests, sin ajustes de tests existentes.
  - 08: de 23 a 19 tests, sin la aserción del valor por defecto de `Languages__c`.
  - Todas cambian en la Definition of done `run-tests.sh` por `run-red.sh`.
    Why: Cada caso de un mecanismo compartido se prueba una vez, en su clase. Cada objeto solo prueba su cableado, y cada trigger tiene un único test de 200 registros. Con la tarea de recorte en primer lugar, los commits de las tareas siguientes ya ejecutan la suite corta.
    Alternatives rejected:
- Poner la tarea justo antes de la documentación: los 5 commits siguientes seguirían ejecutando la suite larga.
- Dejar copias del mismo caso en seis objetos porque el mecanismo no lo cubría.
- Mantener las tareas pendientes tal como estaban: volverían a meter tests de más.
  Files touched: `.claude/journal/011-feat-book-edition-service/011-plan.md`, `tasks/04-trim-existing-tests.md` (nueva), `tasks/05`–`10` (renombradas desde `04`–`09` y ajustadas), `.claude/status.md`, `docs/quality-gates.md`.

### 2026-12-19 — Tarea 04: suite recortada de 404 a 200 métodos

Decision: `test-writer` aplicó § 1a, § 1b y § 1c sin tocar código de producción. Creó `BookListNumberingTest` (10 métodos), añadió 4 métodos a `RecordNameUniquenessTest` y 3 a `LocationHandlerTest` (más el helper `assertDeleteBlocked`), borró 221 métodos en 19 clases de trigger y bajó 4 tests de 200 a 3 registros (`BookTriggerTest` ×3, `BookListItemTriggerTest` ×1, `EditionTriggerTest` ×1, con los cambios exactos de la tarea). Quitó los helpers que quedaron sin uso, cada uno dentro de su clase. En § 1b se interpretó la clave de las filas partidas por el `|` de la tabla como `<Id de la lista>|<entero>`. El recuento por clase lo verificó el owner con `grep -ci '@istest' … | awk` (22 clases, total 200, cada una con la cifra de § 1c; `grep` sobre tests está bloqueado para mí por `guard-bash.py`). Cada clase de trigger tiene un solo test de 200 registros; `BookAuthorTriggerTest` lo mantiene a 200 hasta la tarea 05. Los 17 métodos «cobertura movida» pasan, aunque solo se ve el total (200/200). Lint: 325 violaciones sin Critical ni High (93 Moderate, 209 Low, 23 Info; los 10 nuevos de `BookListNumberingTest` son Low). Red: dry-run correcto, 200/200 (`0Affj00000eXUptCAG`). Deploy a `biblioteca` correcto, 212/212 componentes sin tests (`0Affj00000eXYYXCA4`).
Why: Cada caso de un mecanismo compartido se prueba una vez, en su clase; cada objeto solo prueba su cableado y cada trigger tiene un único test de 200 registros.
Alternatives rejected: Ninguna.
Files touched: `force-app/main/default/classes/BookListNumberingTest.cls` y `.cls-meta.xml` (nuevos) y las 21 clases de test modificadas: `RecordNameUniquenessTest`, `LocationHandlerTest` y 19 `*TriggerTest`.

### 2026-12-19 — Tarea 04: primer deploy atascado en `Pending` y cancelado

Decision: El primer `sf project deploy start` (`0Affj00000eXVh7CAG`) se quedó 11 minutos en «Waiting for the org to respond», en estado `Pending` con 0 componentes, y el owner no lo veía en Deployment Status. Se paró el CLI con `kill`, lo que no cancela el despliegue en el org (confirmado con `sf project deploy report`: seguía `Pending`). Se canceló con `sf project deploy cancel --job-id 0Affj00000eXVh7CAG --target-org biblioteca` (con aprobación del owner) y el deploy relanzado fue bien (1 min 14 s). Un deploy real no ejecuta tests (`runTestsEnabled` = `false`), a diferencia del dry-run de `run-red.sh`. Se añadió una lección a `.claude/instructions/sf-cli.md`.
Why: Matar el CLI no cancela el despliegue en el org y un `Pending` que no se ve en Deployment Status bloquea la cola de despliegues siguientes.
Alternatives rejected: Relanzar el deploy sin cancelar el pendiente (se habría puesto en cola detrás de él).
Files touched: `.claude/instructions/sf-cli.md`.
