# Status

Status: In progress
<!-- Pick exactly one: In definition | In progress | On review | Complete -->

Date: 2026-12-19
Branch: feat/book-edition-service
Journal: .claude/journal/011-feat-book-edition-service/
Current task: .claude/journal/011-feat-book-edition-service/tasks/05-replace-default-author.md
<!-- The ONE task the executor loads on start. Empty during Phases 1–2 (no task yet).
     When Status is On review, this is the task awaiting the owner's verdict. -->

## Current focus

Branch 011: plan re-approved (owner, 2026-12-19): 10 tasks in `tasks/`.

- Done and deployed:
  - Task 01 (`author-code`): sample data cleaned, `Author__c.Code__c` deployed, VV.AA. has
    `Code__c` = `VVAA` in the org.
  - Task 02 (`book-insert-guard`): `Book__c` insert needs `Skip_Author_Guard__c`, which
    gives the book VV.AA. as author.
  - Task 03 (`edition-insert-guard`): `Edition__c` insert needs `Skip_Copy_Guard__c`,
    which never stays `true`.
  - Task 04 (`trim-existing-tests`): suite cut from 404 to 200 Apex methods (22 test
    classes; new `BookListNumberingTest`). Deployed.
- Old tasks 04–09 are now 05–10, rewritten to the new testing rules.
- Phase 3 next: task 05.

## Key decisions (durable)

<!-- Short, durable decisions the NEXT executor must know without reading the log.
     Full detail lives in NNN-decisions.md. -->

- Approved Apex names (owner, Phase 2): `BookService` (inner `BookResult`, `EditionResult`,
  `AuthorFailure`; `createBook(Book__c, List<Book_Author__c>, Edition__c, Id)`,
  `createEdition(Edition__c, List<Id>, Id)`), `CopyTrigger`, `CopyHandler`, tests
  `BookServiceTest`, `CopyTriggerTest`, helper `TestDataFactory`. VV.AA. logic in
  `BookAuthorHandler`; guards in `BookHandler` / `EditionHandler`. No other classes.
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

## Next steps

- `/clear`, then Phase 3 with task 05. The org's sample data is already cleaned; it is reloaded in task 09.
