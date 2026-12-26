# Status

Status: In progress
<!-- Pick exactly one: In definition | In progress | On review | Complete -->

Date: 2026-12-26
Branch: feat/new-book-screen
Journal: .claude/journal/021-feat-new-book-screen/
Current task: .claude/journal/021-feat-new-book-screen/tasks/07-documentation.md
<!-- The ONE task the executor loads on start. Empty during Phases 1–2 (no task yet).
     When Status is On review, this is the task awaiting the owner's setup by clicks. -->

## Current focus

Phase 3: tasks 01 (book-and-authors), 02 (saga-and-universe), 03 (edition-and-copy), 04 (fix-edition), 05 (create-on-the-fly) and 06 (google-books) done and committed; task 07 (documentation) next

## Key decisions (durable)

<!-- Short, durable decisions the NEXT executor must know without reading the log.
     Full detail lives in NNN-decisions.md. -->

- LWC `newBook` (target `lightning__UrlAddressable`, opened with `standard__component` `c__newBook`); controller `NewBookController`, test `NewBookControllerTest`.
- Alphabetical order of every record list = `Normalized_Name__c` (authors: VV.AA. first).
- New colors go to `libraryTheme` with the names approved in `021-decisions.md`; disabled controls use the existing `disabled` variables. `--library-color-error`, `--library-color-selected-background` and `--library-color-overlay` already exist.
- The dual list is generic inside `newBook` (`data-list` = `tags` | `languages`; handlers `handleListToggle/Add/Remove`). Idiomas arrows have their own `aria-label`s.
- The location cascade (`data-level` = house | room | bookcase | shelf) needs `renderedCallback` to set each `select.value` from state: `selected` alone fails when a lower level is emptied.
- Jest: existing tests that save or read the bar use `mountBookOnly()` (clears the edition checkbox); `fillEdition(element, skip)` fills the edition and the whole location. `mountCorrecting()` (task 04) leaves «Corregir la edición» on screen.
- «Corregir la edición» is the `correcting` flag of `newBook`: `result` is kept, the form state is untouched, `showBookCards` hides Libro and Autores, and «Cancelar» opens the book. The edition checks live in `checkEdition(active)`, shared with the new-book save. `NewBookController.saveEdition` returns `EditionSaveResult` (`editionId`, `errors`).
- `textarea` takes no `value` binding (LWC1057): `renderedCallback` sets the synopsis from the state (`data-id="book-synopsis"`).
- Google search (task 06): `NewBookController.searchIsbn` returns `IsbnResult` (`status` FOUND | NOT_FOUND | KO, data, `authors` as `AuthorProposal`). The messages box has `data-id="google-message"` and no `role="status"` (the bar owns it). Author rows carry `proposed` (Google's name when no author matches); it clears only when an author is chosen or created. `searchId` discards stale answers.
- Create on the fly (task 05): one `dialog` state object in `newBook` (null = closed), opened by `handleNew` from any button with `data-kind` (author | saga | universe | collection | house | room | bookcase | shelf; author also `data-key` = row). `handleNew` opens it with `name: ""`, except an author row with Google's `proposed` name (task 06). Created values are chosen through `applyAuthor/applySaga/applyCollection/applyLocation`, shared with the `onchange` handlers. LWC rewrites static `id`s: query inside the template by `data-id`, never `#id`. Jest helpers: `openDialog`, `dialogButton`, `dialogOf`, `newButtons`; `createOption` is mocked like the other Apex methods.

## Next steps

- Phase 3: execute task 07 (the last one; it closes with the branch close cleanup).
