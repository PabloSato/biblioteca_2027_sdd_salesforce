# Status

Status: In progress
<!-- Pick exactly one: In definition | In progress | On review | Complete -->

Date: 2026-12-25
Branch: feat/book-default-edition
Journal: .claude/journal/015-feat-book-default-edition/
Current task: .claude/journal/015-feat-book-default-edition/tasks/02-link-update.md
<!-- The ONE task the executor loads on start. Empty during Phases 1–2 (no task yet).
     When Status is On review, this is the task awaiting the owner's setup by clicks. -->

## Current focus

Phase 3: task 01 done (field, BookDefaultEdition, rules on link insert/delete). Task 02 (link update) next.

## Key decisions (durable)

<!-- Short, durable decisions the NEXT executor must know without reading the log.
     Full detail lives in NNN-decisions.md. -->

- `BookDefaultEdition` is the single mechanism (triggers and the 04 script) — no duplicated logic.
- The mark is saved in `AccessLevel.USER_MODE`, no system mode — `LibraryManager` edits `Is_Default__c`.
- `BookDefaultEdition.saving` skips the maintenance during its own update; tests use it to build broken states.
- Cascade delete of links is handled in `EditionTrigger` (books remembered before delete, fixed after) — link triggers don't fire there.
- No dedicated test for the copy path (last copy deleted) — same `EditionTrigger` path as E1, owner approved.

## Next steps

- Task 02 → 03 → 04 (run the script once) → 05 (documentation).
