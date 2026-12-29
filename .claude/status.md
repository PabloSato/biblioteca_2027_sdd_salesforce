# Status

Status: In progress
<!-- Pick exactly one: In definition | In progress | On review | Complete -->

Date: 2026-12-29
Branch: feat/open-library-covers
Journal: .claude/journal/024-feat-open-library-covers/
Current task: .claude/journal/024-feat-open-library-covers/tasks/02-find-covers-button.md
<!-- The ONE task the executor loads on start. Empty during Phases 1–2 (no task yet).
     When Status is On review, this is the task awaiting the owner's setup by clicks. -->

## Current focus

Phase 3: task 01 done and deployed. Task 02 (find covers button) is half done, uncommitted
in the working tree: the `FindCoversController` stub, its access in `LibraryManager` and the
tests C1–C7 in `FindCoversControllerTest`, written by `test-writer` and red as expected (7
failing on their assertion). Next step of the task: the Apex implementation. Do not write
those tests again.

The plan was redone on 2026-12-29: task 05 is new (data from Open Library when Google Books
does not give the book).

## Key decisions (durable)

<!-- Short, durable decisions the NEXT executor must know without reading the log.
     Full detail lives in NNN-decisions.md. -->

- An External Credential without authentication uses the `Custom` protocol with no
  parameters: Salesforce rejects `NoAuthentication`. A real callout with it works.

## Next steps

- Finish task 02 (button), then 03 (script), 04 (tags), 05 (lookup backup), 06 (review),
  07 (mutation), 08 (documentation).
