# Plan — 012 feat/name-normalization

Status: In progress
<!-- Pick exactly one: In definition | In progress | On review | Complete -->

## Tasks

<!-- Ordered. Each line links its self-contained work order in tasks/.
     Tick [ ] -> [x] ONLY when the task is truly complete (Gate B approved AND, if
     required, owner-verified). "Waiting for feedback" is not complete: the box stays [ ]
     and status.md carries On review. -->

- [x] 01 — text-utility → tasks/01-text-utility.md
  - Objetivo: utilidad Apex de texto (title case español, normalizado para guardar,
    normalizado del texto buscado) y Custom Metadata Type de excepciones con sus registros
    iniciales (FBI, CIA, TIA, MIT, VV.AA.).
  - Objetos: `Spelling_Exception__mdt` (campo `Spelling__c`) y sus 5 registros; clase
    nueva de utilidad y su test.
  - Ningún trigger la usa todavía.
- [ ] 02 — app-wide-names → tasks/02-app-wide-names.md <!-- depends on: 01 -->
  - Objetivo: visible en title case + `Normalized_Name__c` en cada insert y update, y
    unicidad en toda la app comparada por el normalizado.
  - Objetos: `Author__c` (también `Alias__c` → 254 y `Normalized_Alias__c`), `Saga__c`,
    `Universe__c`, `Collection__c`, `House__c`, `Book_List__c`; permisos de lectura en
    `LibraryManager`; mecanismo compartido de unicidad (`RecordNameUniqueness`, por
    confirmar al detallar).
  - Incluye la consulta de solo lectura a la org de que ningún alias pasa de 254.
- [ ] 03 — parent-scoped-names → tasks/03-parent-scoped-names.md <!-- depends on: 01 -->
  - Objetivo: visible en title case + `Normalized_Name__c`, y `Unique_Key__c` = Id del
    padre + `|` + normalizado.
  - Objetos: `Room__c`, `Bookcase__c`, `Shelf__c`, `Book_List_Phase__c`,
    `Book_List_Lane__c`, `Book_List_Thread__c`; permisos en `LibraryManager`.
- [ ] 04 — book-and-edition-titles → tasks/04-book-and-edition-titles.md <!-- depends on: 01 -->
  - Objetivo: título en title case + `Normalized_Name__c` («Título normalizado»),
    subtítulo solo en title case, y nombre de edición en title case + normalizado (sin
    unicidad).
  - Objetos: `Book__c`, `Edition__c`; permisos en `LibraryManager`.
- [ ] 05 — duplicate-books-per-author → tasks/05-duplicate-books-per-author.md <!-- depends on: 02, 04 -->
  - Objetivo: un autor (salvo VV.AA.) no puede tener dos libros con el mismo título
    normalizado, comprobado en `Book_Author__c` (alta y cambio de autor) y en `Book__c`
    (cambio de título), con los mensajes del spec; y `BookService.createBook` deshace el
    alta entera ante ese fallo.
  - Objetos: `Book_Author__c`, `Book__c`, `BookService`.
  - Van juntos porque, con la regla activa y sin el cambio del servicio, `createBook`
    dejaría altas a medias y sus tests no cuadrarían con el spec.
- [ ] 06 — sample-data-and-org-recalculation → tasks/06-sample-data-and-org-recalculation.md <!-- depends on: 02, 03, 04, 05 -->
  - Objetivo: revisar `data/sample/` con las reglas nuevas (cambios enseñados al owner),
    y en la org: clean, comprobar que solo queda VV.AA., update de VV.AA., load y
    consultas finales sin normalizados vacíos.
  - Objetos: los 14 objetos con nombre afectado; `data/sample/`, VV.AA. de `data/seed/`.
  - Cada comando lo anuncia el agente y lo aprueba el owner.
- [ ] 07 — documentation → tasks/07-documentation.md <!-- always last; always present -->
  - Objetivo: actualizar `docs/behaviour/` de los objetos afectados, incluida la
    limitación de restaurar desde la papelera.
