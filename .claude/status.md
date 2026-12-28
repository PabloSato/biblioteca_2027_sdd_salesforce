# Status

Status: In progress
<!-- Pick exactly one: In definition | In progress | On review | Complete -->

Date: 2026-12-28
Branch: feat/new-book-tickets
Journal: .claude/journal/023-feat-new-book-tickets/
Current task: .claude/journal/023-feat-new-book-tickets/tasks/06-documentation.md
<!-- The ONE task the executor loads on start. Empty during Phases 1–2 (no task yet).
     When Status is On review, this is the task awaiting the owner's setup by clicks. -->

## Current focus

Tasks 01 (clean forms, ticket 37), 02 (space tag, ticket 41), 03 (`tagDialog`, ticket 42) 04 (tag summary in `newBook`, tickets 42 and 40) and 05 (review) are done. Task 06 (documentation) is next.

## Key decisions (durable)

<!-- Short, durable decisions the NEXT executor must know without reading the log.
     Full detail lives in NNN-decisions.md. -->

- `newBook` and `newEdition`: new form state is initialised in `reset()`, not in
  `connectedCallback`; `clear()` runs after creating or cancelling.
- Owner: whether a half-written form is still there on return doesn't matter; add no
  logic to clean it. After creating or cancelling it must be clean.

## Next steps

- 06 documentation.
