# Status

Status: In progress
<!-- Pick exactly one: In definition | In progress | On review | Complete -->

Date: 2026-12-26
Branch: feat/new-book-screen
Journal: .claude/journal/021-feat-new-book-screen/
Current task: .claude/journal/021-feat-new-book-screen/tasks/04-fix-edition.md
<!-- The ONE task the executor loads on start. Empty during Phases 1–2 (no task yet).
     When Status is On review, this is the task awaiting the owner's setup by clicks. -->

## Current focus

Phase 3: tasks 01 (book-and-authors), 02 (saga-and-universe) and 03 (edition-and-copy) done and committed; task 04 (fix-edition) next

## Key decisions (durable)

<!-- Short, durable decisions the NEXT executor must know without reading the log.
     Full detail lives in NNN-decisions.md. -->

- LWC `newBook` (target `lightning__UrlAddressable`, opened with `standard__component` `c__newBook`); controller `NewBookController`, test `NewBookControllerTest`.
- Alphabetical order of every record list = `Normalized_Name__c` (authors: VV.AA. first).
- New colors go to `libraryTheme` with the names approved in `021-decisions.md`; disabled controls use the existing `disabled` variables. `--library-color-error` and `--library-color-selected-background` already exist (task 01).
- The dual list is generic inside `newBook` (`data-list` = `tags` | `languages`; handlers `handleListToggle/Add/Remove`). Idiomas arrows have their own `aria-label`s.
- The location cascade (`data-level` = house | room | bookcase | shelf) needs `renderedCallback` to set each `select.value` from state: `selected` alone fails when a lower level is emptied.
- Jest: existing tests that save or read the bar use `mountBookOnly()` (clears the edition checkbox); `fillEdition(element, skip)` fills the edition and the whole location.
- `result` of «Guardado a medias» carries `hasEditionFailure`, `editionMessages` and `editionNotCreated`; task 04 adds the «Corregir la edición» button there.
- `textarea` takes no `value` binding (LWC1057): task 06 must set the synopsis another way.

## Next steps

- Phase 3: execute task 04, then 05–07 in order.
