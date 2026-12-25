# Status

Status: In progress
<!-- Pick exactly one: In definition | In progress | On review | Complete -->

Date: 2026-12-25
Branch: feat/home-book-search
Journal: .claude/journal/016-feat-home-book-search/
Current task: .claude/journal/016-feat-home-book-search/tasks/04-documentation.md
<!-- The ONE task the executor loads on start. Empty during Phases 1–2 (no task yet).
     When Status is On review, this is the task awaiting the owner's setup by clicks. -->

## Current focus

Tareas 01 (home-page), 02 (text-search) y 03 (filters) hechas y desplegadas; tarea 04 (documentation) lista para ejecutar.

## Key decisions (durable)

<!-- Short, durable decisions the NEXT executor must know without reading the log.
     Full detail lives in NNN-decisions.md. -->

- Plantilla de `Library_Home`: `flexipage:appHomeTemplateHeaderTwoColumnsLeftSidebar` (la `RightSidebar` no existe; la columna estrecha queda a la izquierda) — dueño, tarea 01.
- `LibraryReader` no recibe `classAccesses` ni pestaña: su licencia `SalesforceAPIIntegrationPsl` no admite acceso a clases — dueño, tarea 01. Los permisos de clases nuevas van solo a `LibraryManager`.
- `eslint.config.js` lleva `settings.jest.version` (lo puso el dueño): sin él, Code Analyzer falla con cualquier JS de LWC.
- `TextNormalizer.stripSigns(word)` ya existe (tarea 02), sin cambiar lo anterior.
- `BookSearchController.search(text, tag, language)` filtra por texto, etiqueta e idioma (tarea 03): `tag` y `language` en blanco = nulos; sin palabras ni filtros devuelve vacío sin consultas. El `WHERE` de la lista y del contador sale de `booksWhere(binds)`; el idioma usa un único semi-join.
- El LWC calcula el criterio activo en el cliente (`countSearchWords`, espejo de `normalizeSearch`/`stripSigns`) más Etiqueta/Idioma distintos de `__all__`. Los desplegables buscan en el momento (`searchNow`); la caja espera 300 ms.
- Confirmado en la org: el escape de `\` en un bind de LIKE funciona, la subconsulta hija con `LIMIT 1` es aceptada y `INCLUDES (:bind)` con el semi-join de idioma también.

## Next steps

- Tarea 04 (documentation, sin cambios previstos en `force-app/`). Es la última: al cerrarla, cierre de rama (`Complete` y limpieza de `Key decisions`).
