# Status

Status: In progress
<!-- Pick exactly one: In definition | In progress | On review | Complete -->

Date: 2026-12-26
Branch: feat/google-books-isbn-lookup
Journal: .claude/journal/020-feat-google-books-isbn-lookup/
Current task: .claude/journal/020-feat-google-books-isbn-lookup/tasks/03-documentation.md
<!-- The ONE task the executor loads on start. Empty during Phases 1–2 (no task yet).
     When Status is On review, this is the task awaiting the owner's setup by clicks. -->

## Current focus

Tasks 01 (credentials) and 02 (ISBN lookup service, deployed with 9/9 tests) closed; task 03 (documentation) next.

## Key decisions (durable)

<!-- Short, durable decisions the NEXT executor must know without reading the log.
     Full detail lives in NNN-decisions.md. -->

- The API key is never in the repo, nor asked for, nor written as an example — owner rule.
- External Credential `GoogleBooksApi` (principal `GoogleBooksKey`) and Named Credential
  `GoogleBooks` (`https://www.googleapis.com/books/v1`) exist in the org; `LibraryManager` has
  the principal access. The service adds `/volumes?q=isbn:<ISBN>`; its class access in
  `LibraryManager` is task 02's (done).
- `GoogleBooksService.searchByIsbn(String isbn)` exists and is deployed; `LibraryManager` has
  its class access. Empty values in `Result` are `null`. Coverage of the class is not printed
  by `run-deploy.sh`; the pre-push measures it (≥ 90 %).

## Next steps

- 03 documentation.
