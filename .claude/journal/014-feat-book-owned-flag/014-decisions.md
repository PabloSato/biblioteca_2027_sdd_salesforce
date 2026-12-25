# Journal 014 — feat/book-owned-flag — Decisions

Branch: feat/book-owned-flag

## Decisions log

<!-- Append-only. Add newest entries at the bottom. Never edit or delete past entries. -->

### 2026-12-25 — Plan aprobado

Decision: el owner aprueba el plan de cuatro tareas (copy-ownership, book-edition-ownership,
initial-calculation, documentation). Nombres: clase `BookOwnership` (`recalculate`,
`booksOfEditions`), métodos `recalculateBookOwnership` en `CopyHandler` y
`BookEditionHandler`, script `scripts/apex/book-owned-initial-calculation.apex` con tope de
10000 libros. El guardado de libros en `BookOwnership.recalculate` va con
`AccessLevel.SYSTEM_MODE`, y solo ese DML. `LibraryReader` no cambia. Los tests de 200
amplían los que ya existen en cada trigger; el movimiento de 200 copias cubre el camino del
borrado de 200.
Why: `Is_Owned__c` es de solo lectura en `LibraryManager`, pero sus operaciones deben
poder cambiarlo; `LibraryReader` ya da lectura sin edición con `viewAllFields`; una sola
prueba de 200 por trigger (`.claude/rules/testing.md`).
Alternatives rejected: un test nuevo de borrado de 200 copias (mismo camino que el
movimiento); una entrada `fieldPermissions` en `LibraryReader` (sería la única).
Files touched: `.claude/journal/014-feat-book-owned-flag/`

### 2026-12-25 — Tarea 01 cerrada (copy-ownership)

Decision: `Is_Owned__c` se crea sin `<description>`, tal como pedía la tarea («nada más»),
aunque la skill `custom-object-metadata` pide una descripción en español. En `CopyTrigger`
el recálculo corre antes de `deleteEditionsLeftWithoutCopies`, para que los Libro-Edición de
la edición que se borra sola existan todavía al buscar sus libros. `BookOwnership.recalculate`
consulta en `WITH USER_MODE` y solo el `Database.update` va en `AccessLevel.SYSTEM_MODE`, sin
`try/catch` (todo o nada).
Why: el campo es de solo lectura para `LibraryManager`, pero sus operaciones tienen que
poder cambiarlo; C1 lo comprueba con un usuario con solo ese permission set.
Alternatives rejected: añadir la descripción sin que la tarea la pida; recalcular después de
borrar la edición (se perderían los vínculos y con ellos los libros a recalcular).
Files touched: `BookOwnership.cls`, `CopyHandler.cls`, `CopyTrigger.trigger`, los dos tests
de la tarea, `Is_Owned__c.field-meta.xml`, `LibraryManager.permissionset-meta.xml`,
`Book_Record_Page.flexipage-meta.xml`, `Book__c-Book Layout.layout-meta.xml`,
`All.listView-meta.xml`.

### 2026-12-25 — Tarea 02 cerrada (book-edition-ownership)

Decision: `BookEditionTrigger` pasa a tener ramas: `Trigger.isAfter` llama a
`BookEditionHandler.recalculateBookOwnership(Trigger.new, Trigger.old)` y las ramas before
siguen con `enforceOneLinkPerBookAndEdition` sin cambios. En el update, el método empareja
`Trigger.new` y `Trigger.old` por posición y solo recalcula los libros (antiguo y nuevo) de
los vínculos cuyo `Book__c` cambia. Los ids nulos se quitan del conjunto y, sin libros, no se
llama a `BookOwnership`. Sin `try/catch`: si el recálculo falla, falla la operación entera.
Why: el recálculo debe ocurrir en la misma transacción y no alterar la regla de «un libro
solo una vez en cada edición» ni su mensaje.
Alternatives rejected: recalcular siempre en el update aunque el libro no cambie (trabajo
inútil y más riesgo con límites).
Files touched: `BookEditionHandler.cls`, `BookEditionTrigger.trigger`,
`BookEditionTriggerTest.cls` (L1–L4; L4 amplía `bulkRejectsLaterDuplicateOnly`).

### 2026-12-25 — Tarea 03 cerrada (initial-calculation)

Decision: el script `scripts/apex/book-owned-initial-calculation.apex` se lanzó una sola vez
en `biblioteca` con `sf apex run`: `Compiled successfully.`, `Executed successfully.` y la
línea `Is_Owned__c updated on 4 of 5 books.` (N = 4, M = 5). Un único DML de 4 filas, sin
errores de `BookTrigger`. No se relanzó para comprobar el segundo pase, porque el spec pide un
solo lanzamiento. El script solo llama a `BookOwnership.recalculate`, sin repetir la regla, y
no hay cambios bajo `force-app/`.
Why: los libros que ya existían antes de la rama no pasaban por los triggers y necesitaban el
cálculo inicial.
Alternatives rejected: relanzar el script para verificar que da 0 (el spec pide un solo
lanzamiento).
Files touched: `scripts/apex/book-owned-initial-calculation.apex`.

### 2026-12-25 — Tarea 04 cerrada (documentation)

Decision: las cuatro fichas de `docs/behaviour/` (`Book__c`, `Copy__c`, `Book_Edition__c`,
`Edition__c`) describen el cálculo automático de «Lo tengo», tal como pedía la tarea, tras
comprobar cada entrada contra `CopyTrigger`, `BookEditionTrigger`, los handlers,
`BookOwnership`, `Is_Owned__c`, `LibraryManager` y el script. 34 enlaces internos
comprobados, ninguno roto. `run-lint.sh` sin violaciones Critical ni High. No hubo despliegue,
porque no se toca `force-app/`. La ficha de `Book_Edition__c` dice que el borrado en cascada
de los Libro-Edición no lanza su trigger: es lo que afirma el spec aprobado y no se verificó
en el org.
Why: el comportamiento del campo no se ve en el propio registro y debe quedar documentado.
Alternatives rejected: ninguna.
Files touched: `docs/behaviour/Book__c.md`, `docs/behaviour/Copy__c.md`,
`docs/behaviour/Book_Edition__c.md`, `docs/behaviour/Edition__c.md`.
