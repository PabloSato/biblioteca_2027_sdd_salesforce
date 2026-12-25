# Status

Status: In progress
<!-- Pick exactly one: In definition | In progress | On review | Complete -->

Date: 2026-12-25
Branch: feat/home-book-search
Journal: .claude/journal/016-feat-home-book-search/
Current task: .claude/journal/016-feat-home-book-search/tasks/03-filters.md
<!-- The ONE task the executor loads on start. Empty during Phases 1–2 (no task yet).
     When Status is On review, this is the task awaiting the owner's setup by clicks. -->

## Current focus

Tareas 01 (home-page) y 02 (text-search) hechas y desplegadas; tarea 03 (filters) lista para ejecutar.

## Key decisions (durable)

<!-- Short, durable decisions the NEXT executor must know without reading the log.
     Full detail lives in NNN-decisions.md. -->

- Plantilla de `Library_Home`: `flexipage:appHomeTemplateHeaderTwoColumnsLeftSidebar` (la `RightSidebar` no existe; la columna estrecha queda a la izquierda) — dueño, tarea 01.
- `LibraryReader` no recibe `classAccesses` ni pestaña: su licencia `SalesforceAPIIntegrationPsl` no admite acceso a clases — dueño, tarea 01. Los permisos de clases nuevas van solo a `LibraryManager`.
- `eslint.config.js` lleva `settings.jest.version` (lo puso el dueño): sin él, Code Analyzer falla con cualquier JS de LWC.
- `TextNormalizer.stripSigns(word)` ya existe (tarea 02), sin cambiar lo anterior.
- `BookSearchController.search(text, tag, language)` existe; `tag` y `language` aún no se usan. El `WHERE` de la lista y del contador sale de `booksWhere()`: la tarea 03 añade ahí los filtros.
- El LWC calcula el criterio activo en el cliente (`countSearchWords`, espejo de `normalizeSearch`/`stripSigns`) — la zona no parpadea con texto sin palabras. Hoy `runSearch` llama a `search` con `tag: null, language: null`.
- Confirmado en la org: el escape de `\` en un bind de LIKE funciona y la subconsulta hija con `LIMIT 1` es aceptada.

## Next steps

- Tarea 03 → 04 (documentation, sin cambios previstos).
