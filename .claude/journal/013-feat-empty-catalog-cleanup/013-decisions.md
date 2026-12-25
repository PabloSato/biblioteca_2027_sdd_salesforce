# Journal 013 — feat/empty-catalog-cleanup — Decisions

Branch: feat/empty-catalog-cleanup

## Decisions log

<!-- Append-only. Add newest entries at the bottom. Never edit or delete past entries. -->

### 2026-12-25 — Tests de 200 de las dos cadenas

Decision: en `CopyTrigger` se amplía el test de 200 que ya existe
(`CopyTriggerTest.bulkMoveDeletesEachSourceEdition`) para que cada edición de origen tenga
su propia colección y compruebe que se borran las 200. En `BookTrigger` se añade un test de
200 nuevo que borra libros (cadena libro → saga → universo) y se mantiene el de renombrar
200 libros de la rama 012: `BookTriggerTest` queda con dos tests de 200, como excepción a
«un test de 200 por trigger».
Why: el spec pide 200 en las dos cadenas. El de renombrar no pasa por el borrado, y
quitarlo dejaría sin guarda de límites la regla de títulos duplicados por autor.
Alternatives rejected: sustituir los tests de 200 viejos (se pierden sus guardas);
ampliar solo el de copias (la cadena del libro se queda sin prueba de 200).
Files touched: `.claude/journal/013-feat-empty-catalog-cleanup/tasks/01-book-saga-universe-cleanup.md`, `.claude/journal/013-feat-empty-catalog-cleanup/tasks/02-edition-collection-cleanup.md`

### 2026-12-25 — Subconsultas con `!= NULL` en la tarea 01

Decision: las consultas de sagas y universos vacíos (`BookHandler.deleteEmptiedSagasAndUniverses`
y `UniverseHandler.deleteIfEmpty`) usan anti-joins `Id NOT IN (SELECT <lookup> FROM … WHERE
<lookup> != NULL)`. El resto de la implementación sigue la tarea tal cual.
Why: los lookups `Saga__c`, `Universe__c` son opcionales, así que la subconsulta puede
devolver nulos; filtrarlos deja el resultado sin ambigüedad.
Alternatives rejected: anti-join sin filtro (depende de cómo trate SOQL los nulos).
Files touched: `force-app/main/default/classes/BookHandler.cls`, `force-app/main/default/classes/UniverseHandler.cls`

### 2026-12-25 — Tarea 01 cerrada sin verificación manual en la org

Decision: el owner da la tarea 01 por verificada sin comprobarla a mano en la org. El
comportamiento lo cubren los tests (L1–L9, G1–G2; 47/47 en el deploy `0Affj00000esRCHCA2`).
Why: decisión del owner, permanente: no verifica a mano en la org; la interfaz la revisa una
sola vez, al final, con la app entera. El flujo se corrige en un commit aparte.
Alternatives rejected: mantener la tarea en `On review` hasta una comprobación manual.
Files touched: `.claude/journal/013-feat-empty-catalog-cleanup/013-plan.md`, `.claude/status.md`

### 2026-12-25 — Tarea 02: borrado de colecciones vacías en `EditionHandler`

Decision: `EditionHandler.deleteEmptiedCollections` busca las colecciones vacías con una sola
consulta anti-join `Id NOT IN (SELECT Collection__c FROM Edition__c WHERE Collection__c IN
:candidateIds)` y las borra con `delete as user`, sin `try/catch`. `EditionTrigger` añade
`after update, after delete` con la rama `Trigger.isAfter` primera. Tests escritos por
`test-writer` (C1–C4); el de 200 es `bulkMoveDeletesEachSourceEdition` de `CopyTriggerTest`,
ampliado. Verificado con el deploy `0Affj00000esUYLCA2` (22/22).
Why: el filtro `Collection__c IN :candidateIds` de la subconsulta excluye los nulos; la
cadena copia → edición → colección sale sola del `after delete` de `EditionTrigger`.
Alternatives rejected: ninguna; se siguió la orden de trabajo sin desviaciones.
Files touched: `force-app/main/default/classes/EditionHandler.cls`, `force-app/main/default/triggers/EditionTrigger.trigger`, `force-app/main/default/classes/CopyTriggerTest.cls`, `force-app/main/default/classes/EditionTriggerTest.cls`
