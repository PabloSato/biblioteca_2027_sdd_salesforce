# Status

Status: In progress
<!-- Pick exactly one: In definition | In progress | On review | Complete -->

Date: 2026-12-25
Branch: feat/name-normalization
Journal: .claude/journal/012-feat-name-normalization/
Current task: .claude/journal/012-feat-name-normalization/tasks/06-sample-data-and-org-recalculation.md
<!-- The ONE task the executor loads on start. Empty during Phases 1–2 (no task yet).
     When Status is On review, this is the task awaiting the owner's verdict. -->

## Current focus

Tareas 01, 02, 03, 04 y 05 cerradas (`TextNormalizer`, `Spelling_Exception__mdt`, nombres
únicos en toda la app, nombres únicos dentro de su padre, títulos de libro y edición, y libros
duplicados por autor con `BookAuthorHandler`, `BookHandler` y `BookService`, todo desplegado);
siguiente: tarea 06 (datos de ejemplo y recálculo en la org).

## Key decisions (durable)

<!-- Short, durable decisions the NEXT executor must know without reading the log.
     Full detail lives in NNN-decisions.md. -->

- Spec approved by the owner on 2026-12-22; all behaviour, API names and lengths are in
  `012-spec.md`.
- Plan and the 7 task files approved by the owner on 2026-12-22; each task embeds its
  spec slice.
- Task 07: the text rules are documented once in `docs/behaviour/Spelling_Exception__mdt.md`
  and linked from the 14 object files. It also documents that restoring from the recycle bin
  does not check duplicate books.
- `TextNormalizer` (`titleCase`, `normalize`, `normalizeSearch`) is deployed; tests set
  custom exceptions via `TextNormalizer.spellings`.
- `RecordNameUniqueness.enforce` (same signature) now stores `Name` in title case and
  `Normalized_Name__c`, and compares uniqueness on the normalized value. `AuthorHandler`
  does the same for `Alias__c` / `Normalized_Alias__c`. Both deployed in task 02.
- `LocationHandler.enforceUniqueNameInParent` (same signature) now stores `Name` in title
  case and `Normalized_Name__c`, and `Unique_Key__c` = parent Id + `|` + normalized, for
  the 6 parent-scoped objects. Deployed in task 03. Records already in the org keep their
  old `Unique_Key__c` until task 06 recalculates them.
- `BookHandler.trimAndRequireTitle` stores `Book__c.Name` and `Subtitle__c` in title case
  and `Normalized_Name__c` (always recalculated); `EditionHandler.trimAndRequireName` does
  the same for `Edition__c` (no uniqueness). Deployed in task 04.
- Task 05 (deployed): `BookAuthorHandler.blockDuplicateBookTitles` (before insert/update of
  `Book_Author__c`) and `BookHandler.blockDuplicateTitlesPerAuthor` (before update of
  `Book__c`) block an author (not VV.AA.) with two books of the same normalized title.
  `BookService.createBook` rolls the whole creation back when a link fails for that rule,
  using `BookAuthorHandler.duplicateTitleRejections` (read only by the service). Task 06
  must not create two books with the same title for the same real author in sample data.
- `run-deploy.sh` deploys only the changed `force-app` files and runs the changed test
  classes plus `<Class>Test` of each changed class. A changed class covered only by a
  test with another name (e.g. a handler covered by `<Object>TriggerTest`) fails the 75 %
  per-class coverage unless that test also changes: check it before the deploy.
- Red lesson (task 02): a duplicate test must use data the OLD code does not already
  reject, or it passes at red. Accent and case variants were already folded by the old
  code: use an inner double space (`la  fundacion`, two spaces between the words) to tell
  old from new. Prettier collapses double spaces in plain Markdown text: write them in
  inline code.
- `test-writer` cannot list or search the repo, and the hook blocks it for the main agent,
  so existing tests affected by a change are not found up front: the pre-push full suite
  catches them.
- The owner added `pmd-biblioteca.xml` and changed `code-analyzer.yml` to cut noise from
  Code Analyzer; documented in `docs/quality-gates.md` (25 December section).

## Next steps

- Phase 3: execute task 06 (`/clear`, then `/start`).
