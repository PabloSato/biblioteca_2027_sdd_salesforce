# Status

Status: In progress
<!-- Pick exactly one: In definition | In progress | On review | Complete -->

Date: 2026-12-25
Branch: feat/home-book-search
Journal: .claude/journal/016-feat-home-book-search/
Current task: .claude/journal/016-feat-home-book-search/tasks/01-home-page.md
<!-- The ONE task the executor loads on start. Empty during Phases 1–2 (no task yet).
     When Status is On review, this is the task awaiting the owner's setup by clicks. -->

## Current focus

Plan aprobado; tarea 01 (home-page) lista para ejecutar.

## Key decisions (durable)

<!-- Short, durable decisions the NEXT executor must know without reading the log.
     Full detail lives in NNN-decisions.md. -->

- Plantilla de `Library_Home`: primer intento `flexipage:appHomeTemplateHeaderTwoColumnsRightSidebar` (sin confirmar); si el dry-run la rechaza, parar y preguntar — dueño, plan.
- `TextNormalizer` se amplía con `stripSigns(word)` público, sin cambiar lo existente — evita copiar la lista de signos.
- El LWC calcula el criterio activo en el cliente (`countSearchWords`, espejo de `normalizeSearch`/`stripSigns`) — la zona no parpadea con texto sin palabras.

## Next steps

- Tarea 01 → 02 → 03 → 04 (documentation, sin cambios previstos).
