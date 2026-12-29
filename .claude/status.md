# Status

Status: In progress
<!-- Pick exactly one: In definition | In progress | On review | Complete -->

Date: 2026-12-29
Branch: feat/open-library-covers
Journal: .claude/journal/024-feat-open-library-covers/
Current task: .claude/journal/024-feat-open-library-covers/tasks/07-mutation.md
<!-- The ONE task the executor loads on start. Empty during Phases 1–2 (no task yet).
     When Status is On review, this is the task awaiting the owner's setup by clicks. -->

## Current focus

Phase 3: tasks 01, 02 (find covers button), 03 (covers script, run once in the org), 04
(new tags), 05 (lookup backup) and 06 (review) done and approved. Next: task 07 (mutation),
not started.

## Key decisions (durable)

<!-- Short, durable decisions the NEXT executor must know without reading the log.
     Full detail lives in NNN-decisions.md. -->

- An External Credential without authentication uses the `Custom` protocol with no
  parameters: Salesforce rejects `NoAuthentication`. A real callout with it works.
- Google's cover rule lives in `NewBookController.firstVolumeInfo` and `coverOf`, now
  `public` and also used by `FindCoversController`: do not duplicate them.

## Next steps

- Task 07 (mutation), then 08 (documentation).
- For 07: no test covers the wait-time cut in `FindCoversController.findCovers`.
