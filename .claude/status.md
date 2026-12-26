# Status

Status: In progress
<!-- Pick exactly one: In definition | In progress | On review | Complete -->

Date: 2026-12-26
Branch: feat/home-client-design
Journal: .claude/journal/019-feat-home-client-design/
Current task: .claude/journal/019-feat-home-client-design/tasks/02-theme-and-add-records.md
<!-- The ONE task the executor loads on start. Empty during Phases 1–2 (no task yet).
     When Status is On review, this is the task awaiting the owner's setup by clicks. -->

## Current focus

Fase 3, tarea 02 (módulo de colores y `addRecords`). La 01 (distribución) está cerrada.

## Key decisions (durable)

<!-- Short, durable decisions the NEXT executor must know without reading the log.
     Full detail lives in NNN-decisions.md. -->

- Controles en HTML nativo, sin `--slds-c-*` ni CSS sobre el interior de componentes base — no soportados en SLDS 2 (propietario).
- Colores solo en el módulo `libraryTheme` (`--library-color-*`); nombres aprobados por el propietario.

## Next steps

- Tareas 02 → 05 en orden, según `019-plan.md`.
