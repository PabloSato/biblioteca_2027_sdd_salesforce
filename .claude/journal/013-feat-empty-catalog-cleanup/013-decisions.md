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
