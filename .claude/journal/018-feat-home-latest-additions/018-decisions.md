# Journal 018 — feat/home-latest-additions — Decisions

Branch: feat/home-latest-additions

## Decisions log

<!-- Append-only. Add newest entries at the bottom. Never edit or delete past entries. -->

### 2026-12-26 — Huecos de la spec rellenados en el plan

Decision: el propietario aprueba el plan con tres decisiones que la spec no fijaba: (1) la plantilla pone las dos columnas solo en pantallas grandes (`largeDeviceSize`); en tableta en vertical y en móvil las regiones se apilan; (2) en `latestAdditions`, una pestaña cuya llamada aún no ha respondido no muestra nada (ni spinner, ni texto de vacío, ni aviso); (3) cada método de `LatestAdditionsController` lanza una excepción si el usuario no puede leer los objetos (consultas en modo usuario, sin `try/catch`), y el LWC muestra el aviso de esa pestaña.
Why: la spec no lo decía y el ejecutor no debe elegir.
Alternatives rejected: un spinner mientras carga; dos columnas también en tableta.
Files touched: `.claude/journal/018-feat-home-latest-additions/tasks/02-home-template.md`, `tasks/03-latest-additions.md`

### 2026-12-26 — Tests existentes afectados por la tarea 01

Decision: `BookEditionTriggerTest.unlinkingOnlyEditionWithCopyClearsBookOwned` y `deletingMarkedLinkMarksOldestByDateNotById` borran el único Libro-Edición de una edición; `test-writer` los ajusta en la tarea 01 dando a esa edición un segundo libro. `scripts/sample-data.js clean` no se rompe: las 3 ediciones de muestra tienen copia y se borran solas, con sus Libro-Edición en cascada.
Why: la regla nueva rechaza ese borrado; lo que comprueban los tests no cambia.
Alternatives rejected: ninguna.
Files touched: `.claude/journal/018-feat-home-latest-additions/tasks/01-edition-keeps-a-book.md`
