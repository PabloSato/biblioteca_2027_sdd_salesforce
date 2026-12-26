# Status

Status: In progress
<!-- Pick exactly one: In definition | In progress | On review | Complete -->

Date: 2026-12-26
Branch: feat/new-book-screen
Journal: .claude/journal/021-feat-new-book-screen/
Current task: .claude/journal/021-feat-new-book-screen/tasks/03-edition-and-copy.md
<!-- The ONE task the executor loads on start. Empty during Phases 1–2 (no task yet).
     When Status is On review, this is the task awaiting the owner's setup by clicks. -->

## Current focus

Phase 3: tasks 01 (book-and-authors) and 02 (saga-and-universe) done and committed; task 03 (edition-and-copy) next

## Key decisions (durable)

<!-- Short, durable decisions the NEXT executor must know without reading the log.
     Full detail lives in NNN-decisions.md. -->

- LWC `newBook` (target `lightning__UrlAddressable`, opened with `standard__component` `c__newBook`); controller `NewBookController`, test `NewBookControllerTest`.
- Alphabetical order of every record list = `Normalized_Name__c` (authors: VV.AA. first).
- New colors go to `libraryTheme` with the names approved in `021-decisions.md`; disabled controls use the existing `disabled` variables. `--library-color-error` and `--library-color-selected-background` already exist (task 01).
- The dual list (Etiquetas) is written only for tags inside `newBook`; task 03 must generalize it before using it for Idiomas.
- `textarea` takes no `value` binding (LWC1057): task 06 must set the synopsis another way.

## Next steps

- Phase 3: execute task 03, then 04–07 in order.
