# Status

Status: In progress
<!-- Pick exactly one: In definition | In progress | On review | Complete -->

Date: 2026-12-10
Branch: feat/catalog-base-objects
Journal: .claude/journal/001-feat-catalog-base-objects/
Current task:
<!-- The ONE task the executor loads on start. Empty during Phases 1–2 (no task yet).
     When Status is On review, this is the task awaiting the owner's verdict. -->

## Current focus

Spec approved, Phase 2 (plan) next.

## Key decisions (durable)

<!-- Short, durable decisions the NEXT executor must know without reading the log.
     Full detail lives in NNN-decisions.md. -->

- Reusable picklist values are Global Value Sets (`EditionType`, `Tag`, `Language`,
  `ReadingStatus`) — so future `Book__c` / `Edition__c` fields reuse them.
- Picklist values: API name in English PascalCase; label in Spanish, Title Case — owner rule.
- Name uniqueness ignores case, accents and leading/trailing spaces; inner spaces count.
- User-facing messages are custom, in Spanish, non-technical — owner rule.

## Next steps

- Phase 2: write 001-plan.md and tasks/ from 001-spec.md; owner approval.
