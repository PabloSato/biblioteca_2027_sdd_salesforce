# Status

Status: In progress
<!-- Pick exactly one: In definition | In progress | On review | Complete -->

Date: 2026-12-25
Branch: feat/empty-catalog-cleanup
Journal: .claude/journal/013-feat-empty-catalog-cleanup/
Current task: .claude/journal/013-feat-empty-catalog-cleanup/tasks/02-edition-collection-cleanup.md
<!-- The ONE task the executor loads on start. Empty during Phases 1–2 (no task yet).
     When Status is On review, this is the task awaiting the owner's verdict. -->

## Current focus

Tarea 01 (sagas y universos vacíos) cerrada. Tarea 02 (borrado automático de ediciones y
colecciones vacías) por empezar.

## Key decisions (durable)

<!-- Short, durable decisions the NEXT executor must know without reading the log.
     Full detail lives in NNN-decisions.md. -->

- Spec approved by the owner on 2026-12-25; plan approved on 2026-12-25 (3 tasks).
- Si el borrado automático de un padre falla, falla la operación entera (todo o nada),
  también en cargas de 200 registros; sin `try/catch` — owner.
- Borrado silencioso, sin aviso; sin lógica nueva al restaurar desde la papelera
  (limitación conocida) — owner.
- Tests de 200: `BookTriggerTest` añade uno de borrado y conserva el de renombrar (excepción
  a «uno por trigger»); `CopyTriggerTest` amplía `bulkMoveDeletesEachSourceEdition` — owner.

## Next steps

- `/clear` y `/start` para ejecutar la tarea 02.
