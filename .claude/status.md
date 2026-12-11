# Status

Status: In progress
<!-- Pick exactly one: In definition | In progress | On review | Complete -->

Date: 2026-12-11
Branch: feat/book-author
Journal: .claude/journal/003-feat-book-author/
Current task: .claude/journal/003-feat-book-author/tasks/01-author-object.md
<!-- The ONE task the executor loads on start. Empty during Phases 1–2 (no task yet).
     When Status is On review, this is the task awaiting the owner's verdict. -->

## Current focus

Plan approved, Phase 3 — task 01: sf-admin creates `Author__c`; main agent adds
`AuthorTrigger`, tests, layout, tab, permissions; owner reviews sf-admin and gives verdict.

## Key decisions (durable)

<!-- Short, durable decisions the NEXT executor must know without reading the log.
     Full detail lives in NNN-decisions.md. -->

- Reusable picklist values are Global Value Sets (`EditionType`, `Tag`, `Language`,
  `ReadingStatus`) — so future `Book__c` / `Edition__c` fields reuse them.
- Picklist values: API name in English PascalCase; label in Spanish, Title Case — owner rule
  (also written into `.claude/agents/sf-admin.md` in this branch).
- Seed data (e.g. «VV.AA.») lives in `data/seed/`, loaded with `sf data import tree` with
  owner approval; sample data will go to `data/sample/`, never mixed — owner decision.
- Name uniqueness ignores case, accents and leading/trailing spaces; inner spaces count.
  `ñ` is NOT folded to `n`; `ç` IS folded to `c` — owner decision (branch 001).
- User-facing messages are custom, in Spanish, non-technical — owner rule.
- Metadata: use `sf` generators when they run non-interactively (apex class/trigger, tab);
  otherwise hand-write the XML at its standard path/name and validate by deploy — owner
  decision, because sobject/field generators are interactive.
- Approved Apex names so far: `RecordNameUniqueness` (+Test), `CollectionTrigger`,
  `UniverseTrigger`, `SagaTrigger`, `HouseTrigger`, `RoomTrigger`, `BookcaseTrigger`,
  `ShelfTrigger`, `LocationHandler` (+ `…Test` each); branch 003: `AuthorTrigger`,
  `BookTrigger`, `BookHandler`, `BookAuthorTrigger`, `BookAuthorHandler` (+ tests
  `AuthorTriggerTest`, `BookTriggerTest`, `BookAuthorTriggerTest`). No other classes
  without asking.
- Branch 003 reuses `RecordNameUniqueness` (Author name) and
  `LocationHandler.blockDeleteWithChildren` (Author delete block) unchanged — owner decision.
- sf-admin verdict: recorded here after task 01 as `sf-admin verdict (task 01): yes|no`;
  tasks 03–04 read it to decide who creates the metadata.
- The owner talks in Spanish (castellano) in chat.
- Org default language is `en_US`: custom objects cannot carry `gender` (deploy fails).
- Platform does NOT reject a blank Name via API (saves the Id as Name):
  `RecordNameUniqueness` adds "El nombre es obligatorio." on `Name`.
- `sf schema generate tab --directory` must end in `/tabs`; tab icon names live in the `sf`
  plugin source (`plugin-sobject/.../schema/generate/tab.js`).
- `NNN-decisions.md` is written in Spanish (Spain) — owner rule.
- Org and owner's user stay in English: Salesforce UI chrome shows in English next to our
  Spanish labels — accepted by the owner, not a defect.
- Run the gates exactly as `.claude/instructions/gates.md` says (bare command, nothing
  around it), or the hook blocks them.
- Retrieve-to-verify: `--output-dir` fails outside the project; use
  `--target-metadata-dir <scratchpad>/<dir> --unzip` instead. Deploy warnings
  `<Name>__gvs ... not found in the local project` are harmless.

## Next steps

- Task 01 author-object → 02 seed-vvaa → 03 book-object → 04 book-author-object →
  05 documentation.
- `feat/location-hierarchy` was complete; the owner pushes it / it is merged into `develop`.
