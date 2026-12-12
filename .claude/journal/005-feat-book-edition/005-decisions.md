# Journal 005 — feat/book-edition — Decisions

Branch: feat/book-edition

## Decisions log

<!-- Append-only. Add newest entries at the bottom. Never edit or delete past entries. -->

### Tarea 01 — default-cover

- **La carpeta `staticresources/` vacía no cuenta como «static resource existente».** El
  paso 1 de la tarea decía que la carpeta no existía; existía pero vacía (git no la
  registra). El dueño confirmó que se puede continuar.
- **`sf static-resource generate` crea `Default_Cover.resource`, no `Default_Cover.png`.**
  Como el placeholder habría convivido con el `.png`, el dueño eligió la opción A: borrar
  `Default_Cover.resource`, mover `default.jpeg` a `Default_Cover.png` y reescribir el
  `-meta.xml` con el XML literal de la tarea (`cacheControl` `Public`, `contentType`
  `image/png`).
- **El comando `sf static-resource generate` está deprecado** (`sf template generate
static-resource` es el sustituto) pero sigue funcionando. Se añadió a
  `docs/command-sheet.md` por petición del dueño.
- **El despliegue real tardó 6 min 54 s** (6 min 36 s esperando a la org). El primer intento
  se colgó más de 10 minutos con CPU alta en local; se paró y se relanzó con la misma orden
  y terminó bien. La imagen (869 124 bytes) no fue la causa: el despliegue en seco con el
  mismo archivo tardó 1 min 36 s.
- **No se obtuvo la URL del paso 8** (`sf org open --url-only`): el permiso fue denegado y
  no se buscó alternativa. El dueño abrió `/resource/Default_Cover` por su cuenta.
- **Verificación del dueño:** la imagen se ve correctamente.

### 2026-12-12 — Re-planificación: permisos de campo antes de los tests

Decision: en las tareas 02, 04 y 06 los permisos de `LibraryManager` (objeto y campos) pasan
a ir justo después de los metadatos y antes de los tests. En la 02, el `tabSettings` de
`Edition__c` se queda con la pestaña (paso 6), porque un `tabSettings` que apunta a una
pestaña inexistente hace fallar el despliegue. Si ya existe la clase de tests de la tarea 02
(escrita en el primer intento, sin commit), no se vuelve a invocar a `test-writer`: se
ejecuta el gate de tests y se juzga el rojo. Las tres tareas paran si vuelve a salir un
error que no sea de assertion.
Why: en el primer intento de la tarea 02, 19 de 19 tests nuevos fallaron sin llegar a las
assertions: 17 con `CANNOT_INSERT_UPDATE_ACTIVATE_ENTITY` «fields being inaccessible on
Sobject Edition__c» (solo campos opcionales: `ISBN__c`, `Collection__c`,
`Collection_Number__c`; nunca los obligatorios) y uno con `Variable does not exist:
tmpVar1` en una query que filtra por `ISBN__c`. Hipótesis, sin confirmar: los campos
opcionales nuevos aún no tenían permiso de campo. En las ramas anteriores no se vio porque
los tests solo escribían campos obligatorios. Defecto de Fase 2: `CLAUDE.md` fijaba el
orden «metadatos → stub → tests → implementación» sin mencionar los permisos.
Alternatives rejected: ejecutar los tests con `System.runAs` y un usuario de prueba con
`LibraryManager` (cambia la forma de escribir los tests del proyecto; queda como plan B si
la hipótesis falla). Cambiar a editable el permiso de solo lectura de `Unique_Key__c`
(es decisión del dueño; si `manualUniqueKeyIsOverwritten` choca con él, la tarea para).
Files touched: `tasks/02-edition-object.md`, `tasks/04-book-edition-object.md`,
`tasks/06-book-author-unique-key.md`.

### 2026-12-12 — Tarea 02: confirmada la causa del primer rojo (permisos de campo)

Decision: con los permisos de objeto y de campo de `Edition__c` en `LibraryManager` antes
de los tests, el rojo salió limpio: 9 tests fallan en assertions, sin `fields being
inaccessible` ni `Variable does not exist: tmpVar…`, y ningún test de fuera de
`EditionTriggerTest` falla. La hipótesis del re-planning queda confirmada.
Why: es el resultado observado de `run-tests.sh` en la tarea 02.
Alternatives rejected: el plan B (`System.runAs` con un usuario de prueba) no hace falta.
Files touched: `force-app/main/default/permissionsets/LibraryManager.permissionset-meta.xml`.

### 2026-12-12 — Tarea 02: la plataforma ya recorta el `Name`; `nameIsTrimmed` verde en el rojo

Decision: `nameIsTrimmed` pasó antes de que existiera `EditionHandler`. Se leyó el test sin
modificarlo (con permiso del dueño): inserta `'  Cien años de soledad  '`, vuelve a
consultar y compara exacto con `'Cien años de soledad'`. El test es correcto: Salesforce
quita los espacios del principio y del final del `Name` en el DML. El dueño aprobó corregir
la tarea 02 para poner `nameIsTrimmed` en «Expected to pass already at red».
`trimAndRequireName` se mantiene (rechaza el nombre en blanco con «El nombre es
obligatorio.»; el recorte es redundante pero inofensivo).
Why: la tarea mandaba parar si un test «que debía fallar» salía verde; era un defecto de
Fase 2, no del test.
Alternatives rejected: pedir a `test-writer` que cambiara el test (prohibido, y el test
estaba bien).
Files touched: `.claude/journal/005-feat-book-edition/tasks/02-edition-object.md`.

### 2026-12-12 — Tarea 02: `equals()` para detectar el cambio de ISBN

Decision: en `EditionHandler.isChecked`, «el ISBN ha cambiado» se compara con
`String.equals()` y no con `!=`.
Why: en Apex `!=` entre Strings ignora mayúsculas y minúsculas; la tarea pide revisar si el
ISBN «differs from the old record's», y `equals()` lo hace de forma exacta.
Alternatives rejected: `!=` (trataría `x` y `X` como iguales).
Files touched: `force-app/main/default/classes/EditionHandler.cls`.

### 2026-12-12 — Tarea 02: cabecera XML sin espacio en ficheros generados

Decision: se aceptan tal cual las reglas de validación (sf-admin) y la pestaña (generador
`sf`) con `<?xml version="1.0" encoding="UTF-8"?>`, sin el espacio antes de `?>` que
llevan los demás ficheros. Si Prettier lo cambia o lo marca en el commit, se informa al
dueño.
Why: no cambia el contenido; la tarea no pide reformatear lo que entregan sf-admin y el
generador.
Alternatives rejected: corregirlo a mano (fuera del alcance).
Files touched: `objects/Edition__c/validationRules/*.validationRule-meta.xml`,
`tabs/Edition__c.tab-meta.xml`.

### 2026-12-12 — Tarea 02 cerrada

Decision: Gate B aprobada y verificación en el org confirmada por el dueño («ok, todo
bien»). Desplegado en `biblioteca` (Deploy ID 0Affj00000deTeNCAU).
Why: se cumplen la Definition of done y la verificación del dueño.
Alternatives rejected: —
Files touched: los de la tarea 02 (objeto `Edition__c`, campos, reglas, `EditionHandler`,
`EditionTrigger`, `EditionTriggerTest`, pestaña, layout, `LibraryManager`).

### 2026-12-12 — Tarea 03: `deleteCollectionSucceedsAfterRemovingEditions` en verde ya en rojo

Decision: se acepta que `deleteCollectionSucceedsAfterRemovingEditions` pase antes de
implementar; el rojo válido de la tarea son 2 tests (`deleteCollectionWithEditionIsBlocked`
y `bulkDeleteBlocksOnlyCollectionsWithEditions`, ambos en la aserción con `DELETE_FAILED`).
Why: al quitar la colección de la edición, el `Restrict` de la plataforma ya permite borrar;
el test es correcto y queda como protección frente a regresiones. Fue un error de
clasificación del plan (Phase 2) — decisión del dueño (opción 1).
Alternatives rejected: parar y corregir el fichero de la tarea antes de seguir.
Files touched: `force-app/main/default/classes/CollectionTriggerTest.cls` (test-writer).

### 2026-12-12 — Tarea 03: Gate B aprobada, en revisión

Decision: Gate B aprobada por el dueño; desplegado en `biblioteca` (Deploy ID
0Affj00000deh6ECAQ). La tarea queda `On review` hasta que el dueño verifique en el org.
Why: la tarea tiene una parte que solo se ve en el navegador (lista relacionada y mensaje
de borrado).
Alternatives rejected: —
Files touched: `CollectionTrigger.trigger`, `Collection__c-Collection Layout.layout-meta.xml`,
`CollectionTriggerTest.cls`.

### 2026-12-12 — Tarea 03 cerrada

Decision: verificación en el org confirmada por el dueño («todo ok»): lista relacionada
«Ediciones» en «Austral», borrado bloqueado con el mensaje propio y «Contemporánea» se
borra.
Why: se cumplen la Definition of done y la verificación del dueño.
Alternatives rejected: —
Files touched: los de la tarea 03.

### 2026-12-12 — Tarea 04: «fields being inaccessible» venía del maestro-detalle no reparentable

Decision: se registra que, en el primer rojo de la tarea 04, el error
`CANNOT_INSERT_UPDATE_ACTIVATE_ENTITY` «fields being inaccessible» lo provocó el propio test
al actualizar registros completos que llevaban `Edition__c` (maestro-detalle con
`reparentableMasterDetail` false), no la falta de permiso de campo. test-writer lo corrigió
actualizando con `new Book_Edition__c(Id=…, Book__c=…)`. Matiza la conclusión de la tarea 02:
el orden «permisos antes de los tests» se mantiene, pero ese error también aparece al
escribir un maestro-detalle no reparentable en un update.
Why: hallazgo durante la ejecución; evita diagnósticos erróneos en tareas futuras.
Alternatives rejected: —
Files touched: `force-app/main/default/classes/BookEditionTriggerTest.cls` (test-writer).

### 2026-12-12 — Tarea 04: `editionCannotBeChanged` acepta `SObjectException`

Decision: el test acepta como rechazo tanto un `SaveResult` con error como la
`SObjectException` «Field is not writeable: Book_Edition__c.Edition__c» que lanza la
plataforma al asignar el campo en un registro con Id; en ambos casos comprueba que el
vínculo sigue en E1.
Why: la tarea no exige mensaje y la plataforma rechaza el cambio antes del DML.
Alternatives rejected: —
Files touched: `force-app/main/default/classes/BookEditionTriggerTest.cls` (test-writer).

### 2026-12-12 — Tarea 04: objeto escrito a mano por sf-admin

Decision: sf-admin escribió a mano el XML de `Book_Edition__c` y sus campos (los
generadores de objeto/campo son interactivos), según la decisión del dueño ya vigente;
comparado elemento a elemento con el encargo, sin diferencias. `startingNumber` 1 desplegó
sin error.
Why: regla del proyecto para metadata sin generador no interactivo.
Alternatives rejected: —
Files touched: `force-app/main/default/objects/Book_Edition__c/**`.

### 2026-12-12 — Tarea 04 cerrada

Decision: Gate B aprobada y verificación en el org confirmada por el dueño («verificado,
todo ok»). Desplegado en `biblioteca` (Deploy ID 0Affj00000deGlyCAE); gates en verde
(202/202, cobertura ≥ 90 % por clase).
Why: se cumplen la Definition of done y la verificación del dueño.
Alternatives rejected: —
Files touched: objeto `Book_Edition__c` y campos, `BookEditionHandler`,
`BookEditionTrigger`, `BookEditionTriggerTest`, `Book_Edition__c-Book Edition Layout`,
`Edition__c-Edition Layout`, `Book__c-Book Layout`, `LibraryManager`.

### 2026-12-12 — Re-planificación: rojo esperado por test en las tareas 05 y 06

Decision: la tarea 05 lleva una tabla con el resultado esperado en rojo de cada test:
3 rojos en la aserción (`DELETE_FAILED`) y 2 que deben pasar ya
(`deleteBookWithoutEditionsDeletesItsAuthorLinks` y
`deleteBookSucceedsAfterRemovingFromEditions`). Si `BookTriggerTest` ya tiene los 5 tests
del primer intento, no se vuelve a invocar a `test-writer`: se ejecuta el gate de tests y
se compara con la tabla. La tarea 06 lleva su tabla (los 4 tests en rojo, ninguno debe
pasar ya), la lección de la tarea 04 (actualizar con `new Book_Author__c(Id = …, campo = …)`)
y deja de llamar «hipótesis» a los permisos de campo antes de los tests. La tarea 07 no
cambia. Además, `CLAUDE.md` gana dos reglas (aprobadas por el dueño): en la Fase 2, cada
tarea con tests da el rojo esperado por test y su motivo; en la Fase 3, paso 7, una
decisión que cambie una tarea pendiente se aplica a ese fichero en el mismo commit.
Why: en el primer intento de la tarea 05, `deleteBookSucceedsAfterRemovingFromEditions`
pasó en rojo: borrar el vínculo antes del libro deja al `Restrict` sin nada que bloquear.
Es el mismo caso de la tarea 03. La lección se apuntó en el log y en `status.md`, pero la
tarea 05 (escrita en el plan original, antes de la 03) nunca se corrigió. El test es
correcto y se queda; el defecto era del plan.
Alternatives rejected: pedir a `test-writer` que cambie o quite el test (prohibido, y el
test está bien); aceptar otra vez la desviación sin corregir el plan (es lo que dejó la 05
con el mismo defecto).
Files touched: `tasks/05-book-delete-block.md`, `tasks/06-book-author-unique-key.md`,
`CLAUDE.md`.

### 2026-12-12 — Tarea 05 cerrada

Decision: `BookTrigger` gana `before delete` y llama a
`LocationHandler.blockDeleteWithChildren` sobre `Book_Edition__c.Book__c` con el mensaje
acordado; `BookHandler` y `LocationHandler` no cambian. El rojo fue el de la tabla:
exactamente 3 fallos en aserción (`DELETE_FAILED`) y los otros 2 tests nuevos pasaron ya
antes de implementar. Tras implementar: 207/207 en verde, cobertura ≥ 90 % por clase, lint
sin Critical ni High, desplegado en `biblioteca` (Deploy ID 0Affj00000df1mTCAQ). Gate B
aprobada y verificación en el org confirmada por el dueño («todo ok»).
Why: se cumplen la Definition of done y la verificación del dueño. No se invocó de nuevo a
`test-writer`: los 5 tests del primer intento ya estaban y coincidían con la tabla.
Alternatives rejected: —
Files touched: `force-app/main/default/triggers/BookTrigger.trigger` y los 5 tests nuevos de
`BookTriggerTest` (del primer intento, sin cambios en esta sesión).

### 2026-12-12 — Tarea 06 cerrada

Decision: `Book_Author__c.Unique_Key__c` («Clave única», Text 100, Unique, case sensitive)
se crea idéntico al de `Room__c` y `LibraryManager` lo recibe en solo lectura.
`BookAuthorHandler.enforceOneLinkPerAuthorAndBook` rellena la clave `Book__c|Author__c` en
todos los registros al principio (siempre sobrescribe; `null` si falta alguno de los dos);
el resto de la clase y `BookAuthorTrigger` no cambian. El rojo fue el de la tabla: los 4
tests nuevos fallaron en aserción y ninguno pasó antes de implementar. Tras implementar:
211/211 en verde, cobertura ≥ 90 % por clase, lint sin Critical ni High, desplegado en
`biblioteca` (Deploy ID 0Affj00000df5uvCAA). Backfill: 0 pares duplicados antes, 1 enlace
sin clave (`LA-0000`) actualizado, 0 sin clave después, clave de muestra correcta. Gate B
aprobada y verificación en el org confirmada por el dueño.
Why: se cumplen la Definition of done y la verificación del dueño. La consulta de
duplicados contra la base de datos se queda con la query por pares (decisión de Fase 2), por
lo que sigue funcionando con enlaces guardados antes del backfill.
Alternatives rejected: —
Files touched: `force-app/main/default/objects/Book_Author__c/fields/Unique_Key__c.field-meta.xml`,
`force-app/main/default/permissionsets/LibraryManager.permissionset-meta.xml`,
`force-app/main/default/classes/BookAuthorHandler.cls`, 4 tests nuevos y el helper
`storedKey(Id)` en `BookAuthorTriggerTest`.

### 2026-12-12 — Tarea 07 cerrada

Decision: se documenta el comportamiento de la rama en `docs/behaviour/`. Se crean
`Edition__c.md` (9 entradas) y `Book_Edition__c.md` (5 entradas) y se actualizan
`Book__c.md` (borrado en cascada ampliado + «No se puede borrar si tiene ediciones»),
`Collection__c.md` («No se puede borrar si tiene ediciones») y `Book_Author__c.md` (clave
única y resumen del borrado). Cada entrada se comprobó contra el código y la metadata que
cita (eventos, mensajes carácter a carácter, campos, restricciones): sin diferencias. Gate B
aprobada; no hay verificación del dueño (solo documentación). Prettier pasa en los 5 `.md`;
`prettier:verify` sigue avisando de `eslint.config.js`, `jest.config.js`, `package.json` y
`README.md`, que ya estaban así y quedan fuera de la rama. Lint sin Critical ni High; tests
en el org 211/211 en verde, cobertura ≥ 90 % por clase (dry-run, Deploy ID
0Affj00000df8G5CAI). Sin cambios bajo `force-app/` ni despliegue.
Why: se cumplen la Definition of done y la verificación contra el código. La frase de que
los Libro-Autor existentes se rellenaron con una actualización puntual se toma de la tarea
06 (el código no la puede confirmar).
Alternatives rejected: corregir el formato de los 4 archivos ajenos (fuera de alcance).
Files touched: `docs/behaviour/Edition__c.md`, `docs/behaviour/Book_Edition__c.md`,
`docs/behaviour/Book__c.md`, `docs/behaviour/Collection__c.md`,
`docs/behaviour/Book_Author__c.md`.
