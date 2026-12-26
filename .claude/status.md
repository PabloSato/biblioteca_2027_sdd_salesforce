# Status

Status: In progress
<!-- Pick exactly one: In definition | In progress | On review | Complete -->

Date: 2026-12-26
Branch: feat/home-client-design
Journal: .claude/journal/019-feat-home-client-design/
Current task: .claude/journal/019-feat-home-client-design/tasks/05-documentation.md
<!-- The ONE task the executor loads on start. Empty during Phases 1–2 (no task yet).
     When Status is On review, this is the task awaiting the owner's setup by clicks. -->

## Current focus

Fase 3, tarea 05 (documentación). La 01 (distribución), la 02 (`libraryTheme` y `addRecords`), la 03 (`latestAdditions`) y la 04 (`bookSearch`) están cerradas.

## Key decisions (durable)

<!-- Short, durable decisions the NEXT executor must know without reading the log.
     Full detail lives in NNN-decisions.md. -->

- Controles en HTML nativo, sin `--slds-c-*` ni CSS sobre el interior de componentes base — no soportados en SLDS 2 (propietario).
- Colores solo en el módulo `libraryTheme` (`--library-color-*`); nombres aprobados por el propietario.
- Un componente usa los colores con `@import 'c/libraryTheme';` al inicio de su CSS. En Jest, `jest.config.js` ya mapea `c/libraryTheme` a su `.css`.
- Los avisos Low `no-hardcoded-values-slds2` de `run-lint.sh` se aceptan: el spec exige las medidas del cliente tal cual.

## Next steps

- Tarea 05 (la última), según `019-plan.md`.
