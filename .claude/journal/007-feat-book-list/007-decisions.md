# Journal 007 — feat/book-list — Decisions

Branch: feat/book-list

## Decisions log

<!-- Append-only. Add newest entries at the bottom. Never edit or delete past entries. -->

### 2026-12-13 — Nombres Apex y división en tareas (Fase 2)

Decision: el propietario aprueba los nombres Apex: triggers `BookListTrigger`,
`BookListPhaseTrigger`, `BookListLaneTrigger`, `BookListThreadTrigger`,
`BookListItemTrigger`, `BookListThreadItemTrigger`, `BookListItemLinkTrigger`; clases
`BookListNumbering` (compartida: entero > 0, clave de número y su unicidad),
`BookListItemHandler`, `BookListThreadItemHandler`, `BookListItemLinkHandler`; tests
`BookListTriggerTest`, `BookListPhaseTriggerTest`, `BookListLaneTriggerTest`,
`BookListThreadTriggerTest`, `BookListItemTriggerTest`, `BookListThreadItemTriggerTest`,
`BookListItemLinkTriggerTest`; el bloqueo de borrado del libro se prueba en el
`BookTriggerTest` existente. Se reutilizan sin cambios `RecordNameUniqueness` y
`LocationHandler`; `BookHandler` gana un método (tarea 05). Ocho tareas: lista, fase,
carril e hilo, libro de la lista, bloqueo de borrado del libro, libro del hilo, diálogo,
documentación.
Why: el `status.md` pedía preguntar los nombres en la Fase 2; la división es vertical (cada
tarea pasa las comprobaciones sola).
Alternatives rejected: comprobar «entero mayor que 0» con reglas de validación (como
`Edition__c.Pages_Positive_Integer`): se hace en Apex para que «no válido antes que
repetido» viva en un solo sitio y no depender de si las reglas de validación se ejecutan
cuando el trigger ya ha marcado error en otro campo (no comprobado en esta org).
Files touched: `.claude/journal/007-feat-book-list/007-plan.md`,
`.claude/journal/007-feat-book-list/tasks/`
