# Status

Status: In progress
<!-- Pick exactly one: In definition | In progress | On review | Complete -->

Date: 2026-12-27
Branch: feat/new-edition-screen
Journal: .claude/journal/022-feat-new-edition-screen/
Current task: .claude/journal/022-feat-new-edition-screen/tasks/02-create-dialog.md
<!-- The ONE task the executor loads on start. Empty during Phases 1–2 (no task yet).
     When Status is On review, this is the task awaiting the owner's setup by clicks. -->

## Current focus

task 01 done (`dualList` extracted from `newBook`); task 02 (extract `createDialog`) next

## Key decisions (durable)

<!-- Short, durable decisions the NEXT executor must know without reading the log.
     Full detail lives in NNN-decisions.md. -->

- Tasks 01–05 extract `dualList`, `createDialog`, `copyLocation`, `editionFields`, `isbnLookup` from `newBook` without changing its behaviour — owner decision, phase 2.
- Jest tests of an extracted behaviour move to the component's own test with the same assertions; `newBook.test.js` keeps its own and wiring tests — owner decision.
- `dualList` is done: `value` in, `change` out; marks are internal and cleared when `value` is set. In `newBook.test.js` the helpers `groupButtons` / `buttonByAriaLabel` look inside each `c-dual-list` shadow root — owner decision, task 01.
- `newEdition` reuses `NewBookController.getFormData`, `createOption`, `searchIsbn` unchanged; `NewEditionController` only has `searchBooks` and `saveEdition` — owner decision.

## Next steps

- `/start` to execute task 02.
