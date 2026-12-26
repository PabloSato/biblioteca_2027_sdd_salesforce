# Status

Status: In progress
<!-- Pick exactly one: In definition | In progress | On review | Complete -->

Date: 2026-12-26
Branch: feat/google-books-isbn-lookup
Journal: .claude/journal/020-feat-google-books-isbn-lookup/
Current task: .claude/journal/020-feat-google-books-isbn-lookup/tasks/02-isbn-lookup-service.md
<!-- The ONE task the executor loads on start. Empty during Phases 1–2 (no task yet).
     When Status is On review, this is the task awaiting the owner's setup by clicks. -->

## Current focus

Task 01 closed (credentials deployed, `ApiKey` set by the owner); task 02 (ISBN lookup service) next.

## Key decisions (durable)

<!-- Short, durable decisions the NEXT executor must know without reading the log.
     Full detail lives in NNN-decisions.md. -->

- The API key is never in the repo, nor asked for, nor written as an example — owner rule.
- External Credential `GoogleBooksApi` (principal `GoogleBooksKey`) and Named Credential
  `GoogleBooks` (`https://www.googleapis.com/books/v1`) exist in the org; `LibraryManager` has
  the principal access. The service adds `/volumes?q=isbn:<ISBN>`; its class access in
  `LibraryManager` is task 02's.

## Next steps

- 02 isbn-lookup-service → 03 documentation.
