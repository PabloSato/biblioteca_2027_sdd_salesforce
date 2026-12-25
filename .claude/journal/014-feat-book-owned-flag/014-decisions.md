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
