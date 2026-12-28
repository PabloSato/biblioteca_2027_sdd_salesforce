# Status

Status: In progress
<!-- Pick exactly one: In definition | In progress | On review | Complete -->

Date: 2026-12-28
Branch: feat/new-book-tickets
Journal: .claude/journal/023-feat-new-book-tickets/
Current task: .claude/journal/023-feat-new-book-tickets/tasks/05-review.md
<!-- The ONE task the executor loads on start. Empty during Phases 1–2 (no task yet).
     When Status is On review, this is the task awaiting the owner's setup by clicks. -->

## Current focus

Tasks 01 (clean forms, ticket 37), 02 (space tag, ticket 41), 03 (`tagDialog`, ticket 42) and 04 (tag summary in `newBook`, tickets 42 and 40) are done. Task 05 (review) is next.

## Key decisions (durable)

<!-- Short, durable decisions the NEXT executor must know without reading the log.
     Full detail lives in NNN-decisions.md. -->

- `newBook` and `newEdition`: new form state is initialised in `reset()`, not in
  `connectedCallback`; `clear()` runs after creating or cancelling.
- Keeping what was typed after leaving the screen is nice to have, not critical (owner).

## Next steps

- 05 review, 06 documentation.
