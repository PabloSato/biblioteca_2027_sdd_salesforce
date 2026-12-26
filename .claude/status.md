# Status

Status: In progress
<!-- Pick exactly one: In definition | In progress | On review | Complete -->

Date: 2026-12-26
Branch: feat/home-latest-additions
Journal: .claude/journal/018-feat-home-latest-additions/
Current task: .claude/journal/018-feat-home-latest-additions/tasks/05-documentation.md
<!-- The ONE task the executor loads on start. Empty during Phases 1–2 (no task yet).
     When Status is On review, this is the task awaiting the owner's setup by clicks. -->

## Current focus

Tasks 01 (no edition left without books), 02 (own template + Library_Home switch), 03 (latestAdditions LWC in region2) and 04 (addRecords LWC in region3) done; task 05 (documentation) next.

## Key decisions (durable)

<!-- Short, durable decisions the NEXT executor must know without reading the log.
     Full detail lives in NNN-decisions.md. -->

- Template `c:appHomeHeaderTwoColumnsRightSidebar` deployed and `Library_Home` uses it: prefix `c:` and region names `region1`/`region2`/`region3` confirmed. In its `.design`, regions carry only `name` and `defaultWidth` (no `<flexipage:formfactor>`: it only accepts Medium/Large) — owner decision.
- Plan gaps approved by the owner: template has two columns only on large screens (tablet portrait stacks); a latestAdditions tab shows nothing until its call answers (no spinner); each controller method throws when the user can't read the objects — see 018-decisions.md.

- `latestAdditions` deployed in `region2`; `LatestAdditionsController` access only in `LibraryManager`. Test lessons: no `insert` inside a loop in tests (lint High `OperationWithLimitsInLoop`); the project normalises `Name` on save, so tests compare with the stored value, never a literal.

## Next steps

- Phase 3: execute task 05 (last: closes the branch with the cleanup).
