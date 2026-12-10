# Status

Status: In progress
<!-- Pick exactly one: In definition | In progress | On review | Complete -->

Date: 2026-12-10
Branch: feat/location-hierarchy
Journal: .claude/journal/002-feat-location-hierarchy/
Current task: .claude/journal/002-feat-location-hierarchy/tasks/05-documentation.md
<!-- The ONE task the executor loads on start. Empty during Phases 1–2 (no task yet).
     When Status is On review, this is the task awaiting the owner's verdict. -->

## Current focus

Phase 3 — tasks 01 (`House__c`), 02 (`Room__c`, `LocationHandler`), 03 (`Bookcase__c`) and
04 (`Shelf__c`) done and owner-verified; task 05 (documentation) of 5 next.
Location hierarchy Casa → Habitación → Estantería → Balda.

## Key decisions (durable)

<!-- Short, durable decisions the NEXT executor must know without reading the log.
     Full detail lives in NNN-decisions.md. -->

- Reusable picklist values are Global Value Sets (`EditionType`, `Tag`, `Language`,
  `ReadingStatus`) — so future `Book__c` / `Edition__c` fields reuse them.
- Picklist values: API name in English PascalCase; label in Spanish, Title Case — owner rule.
- Name uniqueness ignores case, accents and leading/trailing spaces; inner spaces count.
  `ñ` is NOT folded to `n`; `ç` IS folded to `c` — owner decision (Phase 2).
- User-facing messages are custom, in Spanish, non-technical — owner rule.
- Metadata: use `sf` generators when they run non-interactively (apex class/trigger, tab);
  otherwise hand-write the XML at its standard path/name and validate by deploy — owner
  decision (Phase 2), because sobject/field generators are interactive.
- Approved Apex names: `RecordNameUniqueness` (+Test), `CollectionTrigger`,
  `UniverseTrigger`, `SagaTrigger` (+ `…Test` each). No other classes without asking.
- The owner talks in Spanish (castellano) in chat.
- Org default language is `en_US`: custom objects cannot carry `gender` (deploy fails) —
  omit it for `Saga__c` / `Universe__c` too (owner decision, task 02).
- Platform does NOT reject a blank Name via API (saves the Id as Name):
  `RecordNameUniqueness` adds "El nombre es obligatorio." on `Name` (owner decision, task 02).
- Tab icon for books: `Custom55: Books` (`--icon 55`); universes: `Custom68: Globe`;
  sagas: `Custom8: Diamond` (owner's choice in replan, replaces `Custom67: Gears`).
  Icon names live in the `sf` plugin source (`plugin-sobject/.../schema/generate/tab.js`).
- `sf schema generate tab --directory` must end in `/tabs`.
- `NNN-decisions.md` is written in Spanish (Spain) — owner rule.
- Org and owner's user stay in English: Salesforce UI chrome shows in English next to our
  Spanish labels ("New Colección") — accepted by the owner, not a defect.
- `LocationHandler` (exists since task 02) signatures are fixed by the plan (tasks 03–04 reuse them): `enforceUniqueNameInParent`,
  `blockDeleteWithChildren`. No `fieldPermissions` on required lookups (owner-approved).
- Run the gates exactly as `.claude/instructions/gates.md` says (bare command, nothing
  around it), or the hook blocks them.
- Retrieve-to-verify: `--output-dir` fails outside the project; use
  `--target-metadata-dir <scratchpad>/<dir> --unzip` instead. Deploy warnings
  `<Name>__gvs ... not found in the local project` are harmless (real API name has no
  suffix).

## Next steps

- Execute task 05 (`tasks/05-documentation.md`), the last one; then mark the branch `Complete`.
- No custom Lightning app: the owner dropped it again in the replan (stays out of scope).
