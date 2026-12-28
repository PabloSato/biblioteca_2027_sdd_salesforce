# Status

Status: In progress
<!-- Pick exactly one: In definition | In progress | On review | Complete -->

Date: 2026-12-28
Branch: feat/new-book-tickets
Journal: .claude/journal/023-feat-new-book-tickets/
Current task: .claude/journal/023-feat-new-book-tickets/tasks/03-tag-dialog.md
<!-- The ONE task the executor loads on start. Empty during Phases 1–2 (no task yet).
     When Status is On review, this is the task awaiting the owner's setup by clicks. -->

## Current focus

Tasks 01 (clean forms, ticket 37) and 02 (space tag, ticket 41) are done. Task 03 (tag-dialog) is next.

## Key decisions (durable)

<!-- Short, durable decisions the NEXT executor must know without reading the log.
     Full detail lives in NNN-decisions.md. -->

- `newBook` and `newEdition`: new form state is initialised in `reset()`, not in
  `connectedCallback`; `clear()` runs after creating or cancelling.
- Keeping what was typed after leaving the screen is nice to have, not critical (owner).

## Next steps

- 03 tag-dialog, 04 book-tags, 05 review, 06 documentation.
