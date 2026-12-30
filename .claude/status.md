# Status

Status: In progress
<!-- Pick exactly one: In definition | In progress | On review | Complete -->

Date: 2026-12-30
Branch: feat/saga-number-range
Journal: .claude/journal/026-feat-saga-number-range/
Current task: .claude/journal/026-feat-saga-number-range/tasks/02-new-book-field.md
<!-- The ONE task the executor loads on start. Empty during Phases 1–2 (no task yet).
     When Status is On review, this is the task awaiting the owner's setup by clicks. -->

## Current focus

Issue #48, saga number as a range «1-3». Task 01 done and deployed. Task 02 next, not started.

## Key decisions (durable)

<!-- Short, durable decisions the NEXT executor must know without reading the log.
     Full detail lives in NNN-decisions.md. -->

- The saga page's book list keeps «Nº en la saga» and adds «Números en la saga» next to it (a
  related list can't sort by a field that isn't a column). The `All` list view shows only the range.

## Next steps

- Task 02: number or range in «Nuevo libro».
- Tasks 03–05: review, mutation and documentation.
