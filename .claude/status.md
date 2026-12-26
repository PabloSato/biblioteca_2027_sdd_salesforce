# Status

Status: In progress
<!-- Pick exactly one: In definition | In progress | On review | Complete -->

Date: 2026-12-26
Branch: feat/google-books-isbn-lookup
Journal: .claude/journal/020-feat-google-books-isbn-lookup/
Current task: .claude/journal/020-feat-google-books-isbn-lookup/tasks/01-google-books-credentials.md
<!-- The ONE task the executor loads on start. Empty during Phases 1–2 (no task yet).
     When Status is On review, this is the task awaiting the owner's setup by clicks. -->

## Current focus

Plan approved; task 01 (External and Named Credential, LibraryManager access) next.

## Key decisions (durable)

<!-- Short, durable decisions the NEXT executor must know without reading the log.
     Full detail lives in NNN-decisions.md. -->

- The API key is never in the repo, nor asked for, nor written as an example — owner rule.
- Task 01 ends On review until the owner sets `ApiKey` by hand; task 02 waits for it.

## Next steps

- 01 google-books-credentials → 02 isbn-lookup-service → 03 documentation.
