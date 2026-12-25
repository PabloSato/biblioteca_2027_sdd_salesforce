# Status

Status: In progress
<!-- Pick exactly one: In definition | In progress | On review | Complete -->

Date: 2026-12-25
Branch: feat/book-owned-flag
Journal: .claude/journal/014-feat-book-owned-flag/
Current task: .claude/journal/014-feat-book-owned-flag/tasks/03-initial-calculation.md
<!-- The ONE task the executor loads on start. Empty during Phases 1–2 (no task yet).
     When Status is On review, this is the task awaiting the owner's setup by clicks. -->

## Current focus

Tasks 01 (copy-ownership) and 02 (book-edition-ownership) done and committed; task 03 (initial-calculation) next.

## Key decisions (durable)

<!-- Short, durable decisions the NEXT executor must know without reading the log.
     Full detail lives in NNN-decisions.md. -->

- `BookOwnership.recalculate` saves books with `AccessLevel.SYSTEM_MODE`, only that DML — `Is_Owned__c` is read-only in `LibraryManager` (owner, plan 2026-12-25).
- `LibraryReader` gets no entry: `viewAllFields` + no edit already give read-only (owner, plan).
- Bulk 200 tests extend the existing ones per trigger; the 200-move covers the 200-delete path (owner, plan).
- `BookEditionTrigger` has a `Trigger.isAfter` branch for the recalculation; the before branch (one link per book and edition) is unchanged (task 02).

## Next steps

- Task 03: initial script. Task 04: documentation.
