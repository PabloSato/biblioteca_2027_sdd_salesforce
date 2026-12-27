# Status

Status: In progress
<!-- Pick exactly one: In definition | In progress | On review | Complete -->

Date: 2026-12-27
Branch: feat/new-edition-screen
Journal: .claude/journal/022-feat-new-edition-screen/
Current task: .claude/journal/022-feat-new-edition-screen/tasks/09-documentation.md
<!-- The ONE task the executor loads on start. Empty during Phases 1–2 (no task yet).
     When Status is On review, this is the task awaiting the owner's setup by clicks. -->

## Current focus

tasks 01–08 done (`dualList`, `createDialog`, `copyLocation`, `editionFields`, `isbnLookup` extracted from `newBook`; `newEdition` opens from the home, chooses the books, shows «Edición y copia», saves and fills in from Google Books); task 09 (documentation) next

## Key decisions (durable)

<!-- Short, durable decisions the NEXT executor must know without reading the log.
     Full detail lives in NNN-decisions.md. -->

- Tasks 01–05 extract `dualList`, `createDialog`, `copyLocation`, `editionFields`, `isbnLookup` from `newBook` without changing its behaviour — owner decision, phase 2.
- Jest tests of an extracted behaviour move to the component's own test with the same assertions; `newBook.test.js` keeps its own and wiring tests — owner decision.
- `dualList` is done: `value` in, `change` out; marks are internal and cleared when `value` is set. In `newBook.test.js` the helpers `groupButtons` / `buttonByAriaLabel` look inside each `c-dual-list` shadow root — owner decision, task 01.
- `createDialog` is done: `created` / `close` out, it stays blocked after `created` until its owner unmounts it. In `newBook.test.js` the helpers `dialogOf` / `dialogControl` look inside `c-create-dialog` — owner decision, task 02.
- `copyLocation` is done: `houses` / `rooms` / `bookcases` / `shelves`, `value`, `disabled`, `dialogNote` in; `change` and `optionschange` (`{ name, options }`, before `change`) out; `validate()`. `newBook` keeps the four Ids and the four lists. In `newBook.test.js` the helpers `labelControl`, `newButtons`, `allNewButtons`, `dialogOf`, `labelTexts` and `fullText` look through `shadowRoots(element)`, which includes `c-copy-location`: task 04 adds `c-edition-fields` there — owner decision, task 03.
- `copyLocation` and `editionFields` keep no data: `value` in, `change` out, and `optionschange` (`{ name, options }`) after a «Nueva»; the screen keeps values and lists, so they survive unmounting (checkbox, «Corregir la edición»). `validate()` / `getEdition()` stay; no `fill()`: the screen writes Google's data into its `value`. Error marks are internal and lost on unmount — owner decision, replan of 03–08.
- `editionFields` is done: `editionTypes` / `languages` / `collections` / `houses` / `rooms` / `bookcases` / `shelves`, `value`, `disabled`, `dialogNote` in; `change` (whole `value`) and `optionschange` (`collections` or the location's) out; `validate()` → `{ missing, formats }`, `getEdition()` → `{ edition, shelfId }`. `newBook` keeps `editionValue` (`name`, `coverUrl`, `isbn`, `pages`, `editionType`, `languages`, `collectionId`, `collectionNumber`, `location`) and the lists; Google writes into `editionValue`. In `newBook.test.js` `shadowRoots` and `dualListRoots` look inside `c-edition-fields` and its `c-copy-location` — owner decision, task 04.
- `isbnLookup` is done: `disabled`, `foundMessage`, `notFoundMessage`, `errorMessage` in; `found` (the whole `IsbnResult`, only with `FOUND`) out. It keeps its own query, searching state and message; the empty-field message is its own. `newBook` keeps the `<section class="card">` around it and writes Google's data (`handleIsbnFound`). In `newBook.test.js` `shadowRoots` looks inside `c-isbn-lookup`; `searchButton` / `googleBox` too — owner decision, task 05.
- `newEdition` reuses `NewBookController.getFormData`, `createOption`, `searchIsbn` unchanged; `NewEditionController` only has `searchBooks` and `saveEdition` — owner decision.
- `newEdition` and `searchBooks` are done (task 06): `searchBooks(text, excludedIds)` → `{ searched, books: [{ id, title, authors }], hasMore }`, 10 per page, words as in the home search (a lone «el» is a valid word) but only title and authors. `newEdition` keeps `chosen` (`{ id, title, authors }`, in order) and `requestId`; its bar has an empty `role="status"` message and «Cancelar», ready for task 07 — owner decision, task 06.
- `newEdition` and «Guardar» are done (task 07): `NewEditionController.saveEdition(edition, bookIds, shelfId)` → `{ editionId, errors }`, a plain translation of `BookService.createEdition`. The screen loads with `getFormData` on mount and paints nothing until it loads; it keeps `editionValue` (like `newBook`), `saving`, `booksInvalid`, `barText` / `barIsError` and `saveErrors` (the «No se ha guardado nada» card). Google's data (task 08) is written into `editionValue`. In `newEdition.test.js` `mount()` is async (waits for the load) and `stubFields(element, check)` replaces `validate()` / `getEdition()` of the child — owner decision, task 07.
- Google Books in `newEdition` is done (task 08): `handleIsbnFound` writes only `name`, `pages`, `coverUrl` and `isbn` into `editionValue` (never languages, type, collection or location). With no chosen books and a title, it writes the title into the search and runs `searchBooks` at once; it never chooses a book — owner decision, task 08.
- Never use `cd` or `&&` in a command: it leaves the shell (and subagents) outside `/app/workspace` and `scripts/gates/*` is not found.

## Next steps

- `/start` to execute task 09.
