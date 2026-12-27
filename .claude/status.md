# Status

Status: In progress
<!-- Pick exactly one: In definition | In progress | On review | Complete -->

Date: 2026-12-27
Branch: feat/new-edition-screen
Journal: .claude/journal/022-feat-new-edition-screen/
Current task: .claude/journal/022-feat-new-edition-screen/tasks/01-dual-list.md
<!-- The ONE task the executor loads on start. Empty during Phases 1–2 (no task yet).
     When Status is On review, this is the task awaiting the owner's setup by clicks. -->

## Current focus

plan approved; task 01 (extract `dualList` from `newBook`) next

## Key decisions (durable)

<!-- Short, durable decisions the NEXT executor must know without reading the log.
     Full detail lives in NNN-decisions.md. -->

- Tasks 01–05 extract `dualList`, `createDialog`, `copyLocation`, `editionFields`, `isbnLookup` from `newBook` without changing its behaviour — owner decision, phase 2.
- Jest tests of an extracted behaviour move to the component's own test with the same assertions; `newBook.test.js` keeps its own and wiring tests — owner decision.
- `newEdition` reuses `NewBookController.getFormData`, `createOption`, `searchIsbn` unchanged; `NewEditionController` only has `searchBooks` and `saveEdition` — owner decision.

## Next steps

- `/start` to execute task 01.
