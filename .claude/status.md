# Status

Status: In progress
<!-- Pick exactly one: In definition | In progress | On review | Complete -->

Date: 2026-12-23
Branch: feat/name-normalization
Journal: .claude/journal/012-feat-name-normalization/
Current task: .claude/journal/012-feat-name-normalization/tasks/02-app-wide-names.md
<!-- The ONE task the executor loads on start. Empty during Phases 1–2 (no task yet).
     When Status is On review, this is the task awaiting the owner's verdict. -->

## Current focus

Tarea 01 cerrada (`TextNormalizer` y `Spelling_Exception__mdt` desplegados); siguiente:
tarea 02 (nombres únicos en toda la app).

## Key decisions (durable)

<!-- Short, durable decisions the NEXT executor must know without reading the log.
     Full detail lives in NNN-decisions.md. -->

- Spec approved by the owner on 2026-12-22; all behaviour, API names and lengths are in
  `012-spec.md`.
- Plan and the 7 task files approved by the owner on 2026-12-22; each task embeds its
  spec slice.
- Task 07: the text rules are documented once in `docs/behaviour/Spelling_Exception__mdt.md`
  and linked from the 14 object files.
- `TextNormalizer` (`titleCase`, `normalize`, `normalizeSearch`) is deployed; tests set
  custom exceptions via `TextNormalizer.spellings`.
- `run-deploy.sh` deploys only the changed `force-app` files and runs the changed test
  classes plus `<Class>Test` of each changed class. A changed class covered only by a
  test with another name (e.g. a handler covered by `<Object>TriggerTest`) fails the 75 %
  per-class coverage unless that test also changes: check it before the deploy.

## Next steps

- Phase 3: execute task 02 (`/clear`, then `/start`).
