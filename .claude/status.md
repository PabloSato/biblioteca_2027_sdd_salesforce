# Status

Status: In progress
<!-- Pick exactly one: In definition | In progress | On review | Complete -->

Date: 2026-12-18
Branch: feat/book-edition-service
Journal: .claude/journal/011-feat-book-edition-service/
Current task: .claude/journal/011-feat-book-edition-service/tasks/04-replace-default-author.md
<!-- The ONE task the executor loads on start. Empty during Phases 1–2 (no task yet).
     When Status is On review, this is the task awaiting the owner's verdict. -->

## Current focus

Branch 011: plan approved (owner, 2026-12-18): 9 tasks in `tasks/`. Task 01
(`author-code`) done: sample data cleaned, `Author__c.Code__c` deployed, VV.AA. has
`Code__c` = `VVAA` in the org. Task 02 (`book-insert-guard`) done and deployed: `Book__c`
insert needs `Skip_Author_Guard__c`, which gives the book VV.AA. as author. Task 03 (`edition-insert-guard`) done and deployed: `Edition__c` insert
needs `Skip_Copy_Guard__c`, which never stays `true`. Phase 3 next: task 04
(`replace-default-author`).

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

## Next steps

- `/clear`, then Phase 3 with task 04. The org's sample data is already cleaned; it is reloaded in task 08.
