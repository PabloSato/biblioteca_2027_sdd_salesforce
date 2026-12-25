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

### 2026-12-25 — Tarea 01 cerrada (crear y borrar vínculos)

Decision: el owner aprueba el resultado de la tarea 01. `BookDefaultEdition.apply` elige el
ganador de cada libro en este orden: el más antiguo de los vínculos marcados a mano en la
operación, si no el más antiguo de los ya marcados, si no el más antiguo de todos. «Más
antiguo» es `CreatedDate` menor y, a igual fecha, Id menor. Guarda solo los vínculos que
cambian, en un único `Database.update(…, true, AccessLevel.USER_MODE)` con `saving = true`
en `try/finally`. `BookEditionHandler.maintainDefaultEdition` no hace nada en update (tarea 02) ni mientras `saving` es true; el trigger lo llama en la rama after solo si no es update.
Why: reglas 1–5 de la tarea; `LibraryManager` edita `Is_Default__c`, así que no hace falta
modo sistema.
Alternatives rejected: ninguna nueva.
Known limit: el desempate por Id compara `String.valueOf(Id)` con `<`, y la comparación de
Strings de Apex ignora mayúsculas y minúsculas. Solo importa con la misma `CreatedDate` y
dos Ids que difieran únicamente en mayúsculas; ningún criterio ni test lo cubre.
Checks: `run-lint.sh` sin Critical ni High; `run-deploy.sh` Succeeded (ID
`0Affj00000etS4gCAE`), 17 tests pasan, 0 fallan.
Files touched: `Is_Default__c.field-meta.xml`, `LibraryManager.permissionset-meta.xml`,
`BookDefaultEdition.cls`, `BookDefaultEditionTest.cls`, `BookEditionHandler.cls`,
`BookEditionTrigger.trigger`, `BookEditionTriggerTest.cls`.

### 2026-12-25 — Tarea 02 cerrada (editar vínculos)

Decision: el owner aprueba el resultado de la tarea 02. `BookDefaultEdition.apply` pasa a
cuatro parámetros (`bookIds`, `markedIds`, `unmarkedIds`, `arrivedIds`) y `apply(bookIds)`
llama a esa versión con conjuntos vacíos; ya no existe la versión de dos parámetros. El
ganador de cada libro se elige así: el más antiguo de los marcados a mano; si no, el más
antiguo de los ya marcados que no han llegado de otro libro; si no, el más antiguo de los
que no se han desmarcado a mano; y si no queda ninguno, el más antiguo de todos.
`BookEditionHandler.maintainDefaultEdition` en update recorre cada vínculo, reúne su libro
nuevo y el antiguo si cambió, y rellena los tres conjuntos; el trigger lo llama ya en
insert, update y delete.
Why: reglas 1–3 y las de cambio de libro de la tarea.
Deviation: el desempate por Id usa `String.compareTo` en lugar de `<`. La primera vez que se
lanzó el deploy falló solo el test de «editar sin cambiar nada»: con la misma `CreatedDate`
decide el Id y `<` ignora mayúsculas y minúsculas, lo que contradice el orden real de los
Ids de Salesforce (dígitos, mayúsculas, minúsculas). Con `compareTo` pasó. Esto corrige el
«Known limit» de la tarea 01. No se puede descartar del todo que el fallo fuera
intermitente, porque los Ids cambian en cada ejecución.
Alternatives rejected: ninguna nueva.
Checks: `run-lint.sh` sin Critical ni High (ejecutado antes del cambio de una línea del
desempate; el pre-commit lo repite); `run-deploy.sh` Succeeded (ID `0Affj00000etd6XCAQ`),
25 tests pasan, 0 fallan. El primer intento falló (ID `0Affj00000etYekCAE`, 24 de 25) y no
guardó nada.
Files touched: `BookDefaultEdition.cls`, `BookEditionHandler.cls`,
`BookEditionTrigger.trigger`, `BookEditionTriggerTest.cls`.
