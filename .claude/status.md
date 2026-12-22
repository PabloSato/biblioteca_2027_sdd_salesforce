# Status

Status: Complete
<!-- Pick exactly one: In definition | In progress | On review | Complete -->

Date: 2026-12-22
Branch: feat/book-edition-service
Journal: .claude/journal/011-feat-book-edition-service/
Current task:
<!-- The ONE task the executor loads on start. Empty during Phases 1–2 (no task yet).
     When Status is On review, this is the task awaiting the owner's verdict. -->

## Current focus

Branch 011: all 11 tasks done and committed. Only the owner's push and PR are left.

- Done and deployed:
  - Task 01 (`author-code`): sample data cleaned, `Author__c.Code__c` deployed, VV.AA. has
    `Code__c` = `VVAA` in the org.
  - Task 02 (`book-insert-guard`): `Book__c` insert needs `Skip_Author_Guard__c`, which
    gives the book VV.AA. as author.
  - Task 03 (`edition-insert-guard`): `Edition__c` insert needs `Skip_Copy_Guard__c`,
    which never stays `true`.
  - Task 04 (`trim-existing-tests`): suite cut from 404 to 200 Apex methods (22 test
    classes; new `BookListNumberingTest`). Deployed.
  - Task 05 (`replace-default-author`): `Book_Author__c.Replace_Default_Author__c` removes
    the VV.AA. link of the book when a link is created with it `true`; it never stays
    `true`. `BookAuthorTriggerTest` has 15 methods (one 200-record test). Deployed.
  - Task 06 (`last-author-delete`): deleting the last `Book_Author__c` of a book links
    VV.AA. (role `Author`); VV.AA.'s link is rejected when it is the only one, and the
    delete is rejected when VV.AA. does not exist. `BookAuthorTriggerTest` has 21 methods
    (one 200-record test, `bulkReplaceFlag` removed). Deployed.
  - Task 07 (`last-copy-delete`): `CopyTrigger` → `CopyHandler` deletes an edition left
    without copies, when its last copy is deleted or moved to another edition (once, also
    in bulk). `CopyTriggerTest` has 6 methods (one 200-record test). Deployed, Gate B
    approved by the owner. Committed as `feat(07-last-copy-delete)`.
  - Task 08 (`book-service`): `BookService.createBook` / `createEdition` (never throw; the
    edition block is all or nothing). `BookServiceTest` has 19 methods. Deployed, committed
    as `feat(08-book-service)`.
  - Task 09 (`sample-data-reload`): the sample JSON carry the skip / replace flags `true`;
    `load` and `clean` work unchanged with the new rules; the org has the sample data
    loaded (second load, 41 records) and all checks pass. Committed as
    `feat(09-sample-data-reload)`.
  - Task 10 (`prune-tests`): `test-writer` removed 36 whole test methods in 19 classes
    (the five owner rules) and the helpers left unused; no production code touched. The
    remaining methods of the changed classes pass (155/155; 203/203 in the full suite, all
    classes at 90 % or more). Deployed. Committed as `test(10-prune-tests)`. Side effect: no test covers "missing B" of
    `Book_List_Item_Link__c` on its own (rules 2 and 3, as the task fixed them).
  - Task 11 (`documentation`): `docs/behaviour/` updated in six files (`Book__c`,
    `Edition__c`, `Book_Author__c`, `Copy__c`, `Author__c`, `Book_Edition__c`). The claim
    "cascade delete of a book does not apply the last-author rules" was checked in the org
    with a rolled-back anonymous Apex: it holds. Committed as `docs(11-documentation)`.

## Key decisions (durable)

<!-- Short, durable decisions the NEXT executor must know without reading the log.
     Full detail lives in NNN-decisions.md. -->

- Approved Apex names (owner, Phase 2): `BookService` (inner `BookResult`, `EditionResult`,
  `AuthorFailure`; `createBook(Book__c, List<Book_Author__c>, Edition__c, Id)`,
  `createEdition(Edition__c, List<Id>, Id)`), `CopyTrigger`, `CopyHandler`, tests
  `BookServiceTest`, `CopyTriggerTest`, helper `TestDataFactory`. VV.AA. logic in
  `BookAuthorHandler`; guards in `BookHandler` / `EditionHandler`. No other classes.
- `BookService` bypasses the insert guards with `BookHandler.serviceInsertInProgress` /
  `EditionHandler.serviceInsertInProgress` (true only around its own insert), never with the
  `Skip_*` flags. Direct inserts of books and editions are still rejected.
- `test-writer` may adjust existing tests only as a task's `Existing tests to adjust`
  section lists — owner-approved exception, written in `.claude/agents/test-writer.md`.
- When `createBook` creates nothing because VV.AA. is missing, the result still lists the
  failed authors — owner.
- No `On review` in this branch: verification is gates, deploy and queries — owner.
- Testing rules (owner, 2026-12-19):
  - Shared mechanisms (`RecordNameUniqueness`, `LocationHandler`, `BookListNumbering`) are
    tested in depth only in their own classes; each object keeps wiring tests.
  - Exactly one 200-record test per trigger.
  - Negative guards that pass at red are accepted when they catch a plausible wrong
    implementation.
- Rule 1 of task 10 (owner, 2026-12-22): per uniqueness rule only one update test stays,
  "change to a value already used → rejected"; "key recomputed" and "change to a free
  value" update tests go.
- `run-red.sh` can exit 1 with `Status: Failed` while all its tests pass: the dry-run lists
  org coverage warnings below 75 % for classes whose tests did not run. Read the
  `Test Results Summary` (Passing / Failing), not the exit code. Never launch it twice: the
  runs queue behind each other in the org (task 05 took 15 min).
- `BookAuthorHandler.replaceDefaultAuthor` deletes the VV.AA. link in the `after insert` of
  the new link, when the book already has the new author; the "last author" rule of task 06
  does not block it (the book already has the new link).

## Next steps

- The owner pushes `feat/book-edition-service` and opens the PR (target `develop`). No
  more work is planned on this branch.
