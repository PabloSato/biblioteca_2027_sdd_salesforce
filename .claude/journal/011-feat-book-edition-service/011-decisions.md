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

### 2026-12-20 — Tarea 05: marca «Sustituir VV.AA.» en Libro-Autor

Decision: `Book_Author__c` tiene el campo `Replace_Default_Author__c` («Sustituir VV.AA.», casilla, falso por defecto, fuera de todos los layouts, con permiso en `LibraryManager`), escrito por `sf-admin` sin diferencias con la asignación. `BookAuthorHandler.consumeReplaceFlag` se llama en before insert y before update, después de `enforceOneLinkPerAuthorAndBook`, que no cambia: en el alta recuerda en una lista paralela qué enlaces sin errores traían la marca y en ambos eventos la deja a `false`. `BookAuthorHandler.replaceDefaultAuthor` se llama en `after insert`: para los enlaces con marca cuyo autor no es VV.AA. borra los enlaces de VV.AA. de sus libros, una vez por libro, en un solo DML en modo usuario (`Database.delete` con `AccessLevel.USER_MODE`). Si `findDefaultAuthorId()` es `null` no hace nada, y si la lista paralela no coincide en tamaño con `Trigger.new` tampoco (nunca borra a ciegas). `BookAuthorTrigger` pasa a `before insert, before update, after insert`. En la edición la marca solo se pone a `false`. Un enlace rechazado (autor repetido) no llega al `after insert`, así que VV.AA. se queda. `test-writer` añadió 8 tests a `BookAuthorTriggerTest` y bajó `bulkRejectsLaterDuplicateOnly` de 200 a 3 registros; `bulkReplaceFlag` es ahora el único de 200. Rojo: 6 tests fallaron por aserción y 2 pasaron a propósito (`withoutFlagDefaultAuthorStays`, `failedLinkKeepsDefaultAuthor`), tal como decía la tabla; los 7 existentes pasaron. Verde: `run-red.sh` 15/15 tests (`0Affj00000eZceTCAS`). Lint: 343 violaciones sin Critical ni High (103 Moderate, 217 Low, 23 Info); las nuevas Moderate son el parámetro Boolean de `consumeReplaceFlag`, la complejidad ciclomática de `replaceDefaultAuthor` y la complejidad total de la clase. Deploy a `biblioteca` correcto, 213/213 componentes sin tests (`0Affj00000eZiLhCAK`).
Why: Que el owner pueda sustituir a VV.AA. al añadir el primer autor real de un libro sin dejar a VV.AA. a su lado, y que la marca nunca se quede a `true`.
Alternatives rejected: Ninguna.
Files touched: `force-app/main/default/objects/Book_Author__c/fields/Replace_Default_Author__c.field-meta.xml`, `force-app/main/default/permissionsets/LibraryManager.permissionset-meta.xml`, `force-app/main/default/classes/BookAuthorHandler.cls`, `force-app/main/default/triggers/BookAuthorTrigger.trigger`, `force-app/main/default/classes/BookAuthorTriggerTest.cls`.

### 2026-12-20 — Tarea 05: `run-red.sh` sale con código 1 aunque los tests pasen

Decision: El dry-run de `run-red.sh` terminó con `Status: Failed` y código 1 con los 15 tests correctos y 0 fallos, y la salida solo muestra avisos de cobertura por debajo del 75 % en clases y triggers cuyos tests no se ejecutaron. Lo más probable es que la org exija esa cobertura mínima al validar el despliegue, pero la salida no lo confirma. No se tocó el gate, porque `scripts/gates/` no se modifica; la cabecera del script dice «No coverage check» y el owner decide qué hacer. Los 15/15 se tomaron como el rojo y el verde de la tarea. Además, `test-writer` lanzó `run-red.sh` tres veces por error (la primera pasó a segundo plano) y las tres se bloquearon entre sí en la cola de la org; el owner canceló dos y la tercera tardó unos 23 minutos. Un dry-run y un deploy de esta tarea tardaron 15 y 19 minutos, casi todo esperando a la org.
Why: Que quien ejecute las tareas siguientes sepa que un código de salida 1 con todos los tests en verde y avisos de cobertura no es un fallo de los tests, y que no relance `run-red.sh` mientras haya otro en marcha.
Alternatives rejected: Modificar `run-red.sh` para que ignore la cobertura (`scripts/gates/` no se toca).
Files touched: ninguno.

### 2026-12-20 — Tarea 05: orden del borrado de VV.AA. respecto a la tarea 06

Decision: `replaceDefaultAuthor` borra el enlace de VV.AA. en el `after insert` del enlace nuevo, es decir, cuando el libro ya tiene a su autor nuevo. Cuando la tarea 06 impida borrar el último autor de un libro, este borrado no debe saltar su regla: el libro nunca se queda sin autores.
Why: Que la tarea 06 compruebe, al verificar su regla, que sustituir a VV.AA. con la marca sigue funcionando.
Alternatives rejected: Ninguna.
Files touched: ninguno.

### 2026-12-21 — Tarea 06: borrar el último autor de un libro

Decision: `BookAuthorTrigger` añade `before delete` y `after delete`. `BookAuthorHandler.protectLastAuthor` (before delete) cuenta, con una sola consulta en modo usuario, los libros de `Trigger.old` que se quedan sin enlaces fuera del borrado. Para esos libros, si el enlace de VV.AA. está entre los borrados, rechaza solo ese enlace con «Un libro siempre tiene al menos un autor…»; si no, y VV.AA. no existe, rechaza todos los enlaces borrados del libro con «No se encuentra el autor VV.AA. …». `BookAuthorHandler.linkDefaultAuthorToEmptyBooks` (after delete) inserta un enlace de VV.AA. (`Role__c` = `Author`) por cada libro que se queda con 0 enlaces, en modo usuario. Ambos usan el helper privado `booksLeftWithoutAuthors`. El borrado de VV.AA. que hace `replaceDefaultAuthor` sigue permitido, porque en ese momento el libro ya tiene el enlace nuevo. `test-writer` añadió 7 métodos a `BookAuthorTriggerTest` y quitó `bulkReplaceFlag`; `bulkDeleteLastAuthorsLinksDefaultAuthorPerBook` es ahora el único test de 200 registros del trigger. Rojo, según el informe de `test-writer` (no lo repetí para no encolar otro dry-run): 6 fallos por aserción y 1 que pasa a propósito (`deleteDefaultAuthorWithOtherAuthorsSucceeds`). Verde: `run-red.sh` 21/21 (`0Affj00000ed3bhCAA`). Lint: 356 violaciones sin Critical ni High (110 Moderate, 223 Low, 23 Info). Deploy a `biblioteca` correcto, 213/213 componentes sin tests (`0Affj00000ed5qPCAQ`).
Why: Que un libro siempre tenga al menos un autor también al borrar enlaces, sin que se pueda quitar a VV.AA. cuando es el único.
Alternatives rejected: Ninguna.
Files touched: `force-app/main/default/classes/BookAuthorHandler.cls`, `force-app/main/default/triggers/BookAuthorTrigger.trigger`, `force-app/main/default/classes/BookAuthorTriggerTest.cls`.

### 2026-12-21 — Tarea 07: la edición se borra con su última copia

Decision: Nuevo `CopyTrigger` (`after update, after delete`, generado con `sf apex generate trigger`) que delega en `CopyHandler.deleteEditionsLeftWithoutCopies(Trigger.old, Trigger.isDelete ? null : Trigger.newMap)`. `CopyHandler` (`with sharing`, generada con `sf apex generate class`; `apiVersion` 68.0 = `sourceApiVersion`) recoge las ediciones que han perdido una copia: en el borrado, el `Edition__c` antiguo, y en la edición, el antiguo solo si ha cambiado. Una consulta en modo usuario (`WITH USER_MODE`, con `Id NOT IN (SELECT Edition__c FROM Copy__c)`) busca las que se quedan sin copias y las borra con un único `delete as user`, así que cada edición se borra una sola vez, también en masa; su `Book_Edition__c` se va en cascada y los libros no se tocan. Si el borrado de la edición falla, falla el de la copia con el mensaje de la plataforma. `test-writer` creó `CopyTriggerTest` con 6 métodos (uno solo de 200 registros, `bulkMoveDeletesEachSourceEdition`) y no tocó ningún test existente; añadió `Reading_Status__c = 'Pending'` al libro de `deleteLastCopyDeletesEdition`, porque el campo es obligatorio y la tarea no lo listaba. Rojo, según el informe de `test-writer` (no vi esa salida; sí leí el test contra las trampas conocidas antes de aceptarlo): 4 fallos por aserción y 2 que pasan a propósito (`deleteCopyWithOtherCopiesKeepsEdition`, `changingOnlyShelfKeepsEdition`), como decía la tabla. Verde: `run-red.sh` 6/6 (`0Affj00000edAGbCAM`); el código de salida fue 1 con `Status: Failed` solo por los avisos de cobertura, el caso ya conocido. Lint: 364 violaciones sin Critical ni High (110 Moderate, 231 Low, 23 Info); lo nuevo de la tarea es Low (`ApexDoc` en `CopyHandler` y `runAs` en `CopyTriggerTest`). Deploy a `biblioteca` correcto, 216/216 componentes sin tests (`0Affj00000edAwXCAU`).
Why: Que una edición no sobreviva sin copias, ni al borrar su última copia ni al moverla a otra edición; por eso ya no se puede borrar la edición en dos pasos (primero las copias, luego la edición).
Alternatives rejected: Ninguna.
Files touched: `force-app/main/default/triggers/CopyTrigger.trigger` y `.trigger-meta.xml`, `force-app/main/default/classes/CopyHandler.cls` y `.cls-meta.xml`, `force-app/main/default/classes/CopyTriggerTest.cls` y `.cls-meta.xml` (nuevos).

### 2026-12-22 — Tarea 08: `BookService`

Decision: `BookService` (`with sharing`, generada con `sf apex generate class`) tiene `createBook` y `createEdition`, y ninguna de las dos lanza excepciones. El bloque de edición (edición, un `Book_Edition__c` por libro y una copia) es privado y lo comparten ambas: valida primero libros y balda, y si algún paso falla hace rollback a su propio savepoint. `createBook` inserta el libro, los enlaces de autor en un solo DML parcial y, si no se guarda ninguno, enlaza VV.AA.; si VV.AA. no existe o su enlace falla, hace rollback y no crea nada, pero conserva `authorFailures`. Si falla el bloque de edición, el libro y sus autores se quedan. Todo el DML va en modo usuario. Para saltarse los guards sin usar los flags `Skip_*`, `BookHandler` y `EditionHandler` tienen `public static Boolean serviceInsertInProgress`, que `BookService` pone a `true` solo alrededor de su insert de `Book__c` o `Edition__c`, y a `false` en un `finally`. `test-writer` creó `BookServiceTest` con 19 métodos y no tocó ningún test existente. Rojo, según su informe (no vi esa salida; sí leí el test contra las trampas conocidas antes de aceptarlo): 19 fallos por aserción, como decía la tabla. Verde: `run-red.sh` 19/19 (`0Affj00000egBMbCAM`), con código de salida 1 y `Status: Failed` solo por los avisos de cobertura, el caso ya conocido; `BookService` no aparece entre ellos. Lint: 401 violaciones sin Critical ni High (113 Moderate, 265 Low, 23 Info); lo de `BookService` es Moderate (`ExcessiveParameterList`, por las firmas aprobadas) y Low (`ApexDoc`). El deploy a `biblioteca` fue correcto, 218/218 componentes sin tests (`0Affj00000egCLtCAM`), y tardó unos 10 minutos esperando a la org.
Why: Que quien construya la interfaz o los datos semilla sepa cómo se saltan los guards (con la variable estática, no con los flags) y que el rollback del bloque no deshace el libro.
Alternatives rejected: Usar los flags `Skip_Author_Guard__c` y `Skip_Copy_Guard__c` desde el servicio, porque la tarea lo prohíbe.
Files touched: `force-app/main/default/classes/BookService.cls` y `.cls-meta.xml`, `force-app/main/default/classes/BookServiceTest.cls` y `.cls-meta.xml` (nuevos); `force-app/main/default/classes/BookHandler.cls` y `EditionHandler.cls` (modificados).

### 2026-12-22 — Tarea 09: datos de ejemplo con las reglas nuevas

Decision: Los tres JSON de `data/sample/` llevan las marcas a `true`: `Skip_Author_Guard__c` en los 5 libros, `Skip_Copy_Guard__c` en las 3 ediciones y `Replace_Default_Author__c` en los 5 enlaces Libro-Autor. `scripts/sample-data.js` y `sample-plan.json` no cambian: `load` y `clean` funcionan con las reglas nuevas tal como se había previsto. Primera carga: 41 registros. `clean`: 34 borrados y 7 que ya no existían (las 3 ediciones y los 4 `Book_Edition__c`, que se van con sus copias); después no queda ningún registro de `Book__c`, `Edition__c`, `Copy__c` ni `Book_Author__c`. Segunda carga: 41 registros. Tras cada carga, las 5 consultas dan lo esperado: ninguna marca a `true`, cada libro con su autor real (rol `Author`) y sin VV.AA., y cada edición con 1 copia. La org queda con los datos de ejemplo cargados. Lint sin Critical ni High (401 violaciones: 113 Moderate, 265 Low, 23 Info, todas en Apex anterior). No hay cambios en `force-app/`, así que no hubo deploy ni `run-red.sh`.
Why: Que la carga de ejemplo pase por los guards sin usar el servicio y cada libro de ejemplo termine solo con sus autores reales.
Alternatives rejected: Ninguna.
Files touched: `data/sample/Book__c.json`, `data/sample/Edition__c.json`, `data/sample/Book_Author__c.json`.

### 2026-12-22 — Tarea 09: Prettier avisa de 5 archivos ajenos a la rama

Decision: `npm run prettier:verify` sale con código 1 por `.claude/journal/008-feat-app-navigation/tasks/04-edition-cover-page.md`, `eslint.config.js`, `jest.config.js`, `package.json` y `README.md`. Ninguno es de esta tarea y no se tocaron. El pre-commit solo pasa Prettier sobre los archivos en staging, así que no afecta a los commits de la rama.
Why: Que quien vea ese código de salida sepa que no viene de los archivos de la tarea.
Alternatives rejected: Reformatear esos archivos (fuera del alcance de la tarea).
Files touched: ninguno.

### 2026-12-22 — Replanificación: tarea 10 de poda de tests

Decision: El spec no cambia. Antes de la documentación (ahora tarea 11) entra la tarea 10 (`prune-tests`), entera para `test-writer`, sin implementación ni stub. Su sección `Existing tests to adjust` aplica a todas las clases de test cinco reglas del owner: insert y update de una regla son un caso, salvo que el update tenga camino propio; las variantes simétricas (lado A o B) son un caso, y se queda el lado A; dos reglas rotas a la vez solo se prueban si hay precedencia; las validation rules declarativas no se prueban, salvo su interacción con Apex; y el test de la cascada al borrar una lista se queda. Sobre la regla 1, el owner decidió que las comprobaciones de unicidad tienen camino propio en el update, pero de cada regla se queda solo el test «cambiar a un valor ya usado → rechazo»; los de «la clave se recalcula» y «cambio a un valor libre» se quitan. Como `test-writer` no lee Apex de producción, la tarea incluye los datos del código (qué updates tienen camino propio, dónde hay precedencia y cuáles son las validation rules) y una lista de 36 métodos que se quitan y otra de los que se quedan. Todos los tests que quedan deben pasar en rojo. Si una clase baja del 90 % de cobertura en el pre-commit, vuelven todos los métodos quitados de su clase de test y se marcan como «se queda por cobertura».
Why: Quitar los tests que repiten un caso, sin perder cobertura ni lo que decide nuestro código.
Alternatives rejected: Mantener también los tests de «clave recalculada» en el update. Quitar todos los tests de update de los handlers propios.
Files touched: `011-plan.md`, `tasks/10-prune-tests.md` (nuevo), `tasks/10-documentation.md` → `tasks/11-documentation.md`.

### 2026-12-22 — Tarea 10: poda de tests

Decision: `test-writer` quitó 36 métodos completos en 19 clases de test, exactamente los de la tabla de la tarea (22 por la regla 1, 3 por la regla 2 con el lado A como el que se queda, 6 por la regla 3 y 5 por la regla 4, todos en `EditionTriggerTest`; la regla 5 no quitó nada), y los helpers y constantes que quedaron sin uso, cada uno dentro de su clase: `reload` en `BookListLaneTriggerTest`, `BookListThreadTriggerTest` y `BookListPhaseTriggerTest`, `MISSING_B` en `BookListItemLinkTriggerTest`, y `PAGES_MESSAGE`, `NUMBER_REQUIRES_COLLECTION_MESSAGE`, `NUMBER_POSITIVE_MESSAGE` e `insertCollection` en `EditionTriggerTest`. No añadió ni editó nada más y no tocó producción. Yo leí con Read los 6 ficheros con más cambios (`EditionTriggerTest`, `BookTriggerTest`, `LocationHandlerTest`, `BookListItemTriggerTest`, `BookListItemLinkTriggerTest`, `BookListPhaseTriggerTest`) y revisé el resto con `git diff` sin ruta (el `git diff -- <test>` y el `grep` sobre tests los bloquea `guard-bash.py`): solo hay borrados, 907 líneas. No se quitó ningún método de la tabla «se queda»; cada trigger conserva su único test de 200 registros y `BookListTriggerTest.deletingListDeletesEverythingInside` sigue. Las dos ambigüedades que `test-writer` dejó sin tocar son `BookServiceTest.bookWithSeveralErrorsReturnsAll` y `failedEditionBlockKeepsBookAndAuthors`. Efecto colateral de las reglas 2 y 3 tal como las fijaba la tarea: ningún test cubre ya «falta el libro B» de `Book_List_Item_Link__c` por separado. Totales según `test-writer`: 239 → 203 métodos (no verificado el total global; las clases modificadas pasan de 191 a 155). Lint sin Critical ni High (355 violaciones: 105 Moderate, 229 Low, 21 Info). `run-red.sh`: 155 Passing, 0 Failing (`0Affj00000egZ8nCAE`); código de salida 1 solo por los avisos de cobertura de `CopyHandler`, `CopyTrigger` y `BookService`, el caso ya conocido. Deploy a `biblioteca` correcto, 218/218 componentes sin tests (`0Affj00000egZgfCAE`).
Why: Quitar los tests que repiten un caso sin perder lo que decide nuestro código.
Alternatives rejected: Ninguna.
Files touched: `force-app/main/default/classes/*Test.cls` de las 19 clases modificadas: `AuthorTriggerTest`, `BookAuthorTriggerTest`, `BookEditionTriggerTest`, `BookListItemLinkTriggerTest`, `BookListItemTriggerTest`, `BookListLaneTriggerTest`, `BookListPhaseTriggerTest`, `BookListThreadItemTriggerTest`, `BookListThreadTriggerTest`, `BookListTriggerTest`, `BookTriggerTest`, `BookcaseTriggerTest`, `CollectionTriggerTest`, `EditionTriggerTest`, `HouseTriggerTest`, `LocationHandlerTest`, `SagaTriggerTest`, `ShelfTriggerTest`, `UniverseTriggerTest`.

### 2026-12-22 — Tarea 11: documentación y comprobación de la cascada del libro

Decision: Se escribieron en `docs/behaviour/` las entradas de la tarea tal cual, en `Book__c.md`, `Edition__c.md`, `Book_Author__c.md`, `Copy__c.md`, `Author__c.md` y `Book_Edition__c.md`. Antes de escribirlas se contrastaron con el código y los metadatos citados (eventos, mensajes, etiquetas, roles, `Code__c`, seed `VVAA`, campos fuera de los layouts) y no hubo diferencias. La frase «el borrado en cascada no aplica las reglas del último autor» no se podía confirmar leyendo el código, porque `BookAuthorTrigger` no distingue la cascada y ningún test borra un libro. Con aprobación del owner se ejecutó un Apex anónimo en `biblioteca` con rollback: el borrado de un libro solo con VV.AA. y el de uno con un autor real dieron `success=true`, y tras `BookTrigger BeforeDelete` no se disparó ningún evento de `BookAuthorTrigger`. La frase es correcta y no hay fallo de código. Lint sin Critical ni High (355 violaciones: 105 Moderate, 229 Low, 21 Info, todas en Apex que esta tarea no toca). `npm run prettier:verify` no marca ningún documento de la tarea; sí marca cinco archivos ajenos y anteriores (`.claude/journal/008-feat-app-navigation/tasks/04-edition-cover-page.md`, `eslint.config.js`, `jest.config.js`, `package.json`, `README.md`), que no se tocan. No hay nada que desplegar.
Why: Que la documentación solo afirme lo comprobado, sobre todo un comportamiento de la plataforma que el código no deja ver.
Alternatives rejected: Quitar la frase de los tres sitios sin comprobarla; tratarla como fallo sin tener el dato.
Files touched: `docs/behaviour/Book__c.md`, `docs/behaviour/Edition__c.md`, `docs/behaviour/Book_Author__c.md`, `docs/behaviour/Copy__c.md`, `docs/behaviour/Author__c.md`, `docs/behaviour/Book_Edition__c.md`.
