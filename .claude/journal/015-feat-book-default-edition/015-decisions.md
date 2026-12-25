# Journal 015 — feat/book-default-edition — Decisions

Branch: feat/book-default-edition

## Decisions log

<!-- Append-only. Add newest entries at the bottom. Never edit or delete past entries. -->

### 2026-12-25 — Plan aprobado

Decision: el owner aprueba el plan de cinco tareas (link-insert-delete, link-update,
edition-delete, initial-marking, documentation) tal como se presentó. Nombres: clase
`BookDefaultEdition` (`apply`, indicador `saving`), `BookEditionHandler.maintainDefaultEdition`,
`EditionHandler.rememberBooksOfDeletedEditions` y `EditionHandler.restoreDefaultEditions`,
script `scripts/apex/book-default-edition-initial-marking.apex` con tope de 10000 libros.
Descripción del campo: «Marca el vínculo cuya edición representa al libro cuando hay que
enseñar una sola portada. La mantiene el sistema.» La marca se guarda en
`AccessLevel.USER_MODE`. Los tests montan estados que incumplen la regla 1 con
`BookDefaultEdition.saving = true`. Los tests de 200 amplían `bulkRejectsLaterDuplicateOnly`
y `bulkDeleteBlocksOnlyEditionsWithCopies`. El borrado automático de la edición al perder su
última copia no tiene test propio.
Why: `LibraryManager` puede editar `Is_Default__c`, así que no hace falta modo sistema; el
borrado en cascada de los vínculos no lanza su trigger, así que lo resuelve `EditionTrigger`
(before delete anota los libros, after delete corrige la marca); `CopyHandler` borra la
edición con `delete as user`, que pasa por el mismo `EditionTrigger` que prueba E1.
Alternatives rejected: un test propio del camino de la copia en `CopyTriggerTest` (mismo
camino que E1); guardar la marca en modo sistema.
Files touched: `.claude/journal/015-feat-book-default-edition/`, `.claude/status.md`
