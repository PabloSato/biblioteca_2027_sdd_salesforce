# Status

Status: In progress
<!-- Pick exactly one: In definition | In progress | On review | Complete -->

Date: 2026-12-29
Branch: feat/open-library-covers
Journal: .claude/journal/024-feat-open-library-covers/
Current task: .claude/journal/024-feat-open-library-covers/tasks/03-covers-script.md
<!-- The ONE task the executor loads on start. Empty during Phases 1–2 (no task yet).
     When Status is On review, this is the task awaiting the owner's setup by clicks. -->

## Current focus

Phase 3: tasks 01 and 02 (find covers button) done, deployed and approved. Next: task 03
(covers script), not started.

The plan was redone on 2026-12-29: task 05 is new (data from Open Library when Google Books
does not give the book).

## Key decisions (durable)

<!-- Short, durable decisions the NEXT executor must know without reading the log.
     Full detail lives in NNN-decisions.md. -->

- An External Credential without authentication uses the `Custom` protocol with no
  parameters: Salesforce rejects `NoAuthentication`. A real callout with it works.
- Google's cover rule lives in `NewBookController.firstVolumeInfo` and `coverOf`, now
  `public` and also used by `FindCoversController`: do not duplicate them.

## Next steps

- Task 03 (script), then 04 (tags), 05 (lookup backup), 06 (review), 07 (mutation), 08
  (documentation).
