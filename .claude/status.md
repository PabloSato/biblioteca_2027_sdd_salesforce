# Status

Status: On review
<!-- Pick exactly one: In definition | In progress | On review | Complete -->

Date: 2026-12-26
Branch: feat/google-books-isbn-lookup
Journal: .claude/journal/020-feat-google-books-isbn-lookup/
Current task: .claude/journal/020-feat-google-books-isbn-lookup/tasks/01-google-books-credentials.md
<!-- The ONE task the executor loads on start. Empty during Phases 1–2 (no task yet).
     When Status is On review, this is the task awaiting the owner's setup by clicks. -->

## Current focus

Task 01 deployed and committed; waiting for the owner to set `ApiKey` by hand in the org.

## Key decisions (durable)

<!-- Short, durable decisions the NEXT executor must know without reading the log.
     Full detail lives in NNN-decisions.md. -->

- The API key is never in the repo, nor asked for, nor written as an example — owner rule.
- Task 01 ends On review until the owner sets `ApiKey` by hand; task 02 waits for it.
- Manual setup pending: Setup → Named Credentials → External Credentials → `API de Google
Books` → Principals → `GoogleBooksKey` → Edit → Authentication Parameters → Add `ApiKey`.
  When the owner confirms it, tick task 01 `[x]` in the plan and point to task 02.

## Next steps

- Owner confirms `ApiKey` is set → close 01 → 02 isbn-lookup-service → 03 documentation.
