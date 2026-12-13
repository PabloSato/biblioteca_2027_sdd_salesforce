# Status

Status: In progress
<!-- Pick exactly one: In definition | In progress | On review | Complete -->

Date: 2026-12-13
Branch: feat/copy
Journal: .claude/journal/006-feat-copy/
Current task: .claude/journal/006-feat-copy/tasks/04-documentation.md
<!-- The ONE task the executor loads on start. Empty during Phases 1–2 (no task yet).
     When Status is On review, this is the task awaiting the owner's verdict. -->

## Current focus

Tasks 01 `copy-object`, 02 `edition-delete-block` and 03 `shelf-delete-block` done
(`EditionTrigger` and `ShelfTrigger` now have `before delete`, deployed). Phase 3 next:
task 04 `documentation` (last). Branch `feat/copy`: new object `Copy__c` («Copia»).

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
- sf-admin verdict (task 01): yes
- The owner talks in Spanish (castellano) in chat.
- `Book_Author__c` auto number starts at `LA-0000` (not `LA-0001`): accepted by the owner.
- Org default language is `en_US`: custom objects cannot carry `gender` (deploy fails).
- Platform does NOT reject a blank Name via API (saves the Id as Name):
  `RecordNameUniqueness` adds "El nombre es obligatorio." on `Name`.
- `sf schema generate tab --directory` must end in `/tabs`; tab icon names live in the `sf`
  plugin source (`plugin-sobject/.../schema/generate/tab.js`).
- `NNN-decisions.md` is written in Spanish (Spain) — owner rule.
- Org and owner's user stay in English: Salesforce UI chrome shows in English next to our
  Spanish labels — accepted by the owner, not a defect.
- Branch 004 (owner-approved plan): no new Apex classes or triggers. `BookHandler` gains
  `enforceSagaRules`; `SagaTrigger` adds before delete via
  `LocationHandler.blockDeleteWithChildren` (unchanged); `UniverseTrigger` delete branch
  extended inline. Tests go into existing `BookTriggerTest`, `SagaTriggerTest`,
  `UniverseTriggerTest`.
- Salesforce keeps only ONE error per field (the last `addError` wins, also with
  `record.addError(SObjectField, …)`): never design two errors on the same field — owner
  decision (branch 004, task 01).
- Apex DML does NOT round Number fields to their scale: round in the handler if the value
  feeds a key (`BookHandler` rounds `Saga_Number__c` HALF_UP, 2 decimals) — branch 004.
- `guard-bash.py` blocks any shell command whose text mentions a test class name (even a
  heredoc into the journal): write journal text that names tests with Edit/Write.
- Run the gates exactly as `.claude/instructions/gates.md` says (bare command, nothing
  around it), or the hook blocks them.
- Lightning caches pages: after deploying layout/label changes, the owner hard-reloads
  (Cmd + Shift + R) before verifying — branch 004, task 02.
- Book labels (owner, re-planning): `Universe__c` = «Universo propio», `Effective_Universe__c`
  = «Universo»; both fields stay. A Lightning record page with conditional fields is left
  for later, together with the other objects' pages — not in branch 004.
- Retrieve-to-verify: `--output-dir` fails outside the project; use
  `--target-metadata-dir <scratchpad>/<dir> --unzip` instead. Deploy warnings
  `<Name>__gvs ... not found in the local project` are harmless.
- Branch 005 (owner, Phase 2): `default.jpeg` is really a PNG → `Default_Cover.png`,
  `image/png`. Validation rule names on `Edition__c`: `ISBN_Format`,
  `Pages_Positive_Integer`, `Collection_Number_Requires_Collection`,
  `Collection_Number_Positive_Integer`. `BookAuthorHandler` keeps its pair query for
  duplicates; it only adds the `Unique_Key__c` computation.
- Branch 005 re-plan (owner, 2026-12-12): `LibraryManager` object/field permissions go
  BEFORE the tests (right after the metadata); `tabSettings` goes with its tab.
- Confirmed in task 02: object/field permissions in `LibraryManager` before the tests fix
  «fields being inaccessible» / `tmpVar…` on new optional fields — keep that order.
- Platform already trims leading/trailing spaces of `Name` on DML: a «name is trimmed»
  test is green before any handler; list it as «expected to pass at red» in plans.
- Apex `!=` on Strings ignores case: use `equals()` when case matters (`EditionHandler`).
- Approved Apex names branch 005: `EditionTrigger`, `EditionHandler`, `EditionTriggerTest`.
- `CollectionTrigger` has `before delete` → `LocationHandler.blockDeleteWithChildren` on
  `Edition__c.Collection__c` (task 03).
- A test that does the "remove children, then delete" path is green before any handler
  (Restrict already allows it): list it as «expected to pass at red» — task 03.
- Approved Apex names (task 04): `BookEditionTrigger`, `BookEditionHandler`,
  `BookEditionTriggerTest`. `Book_Edition__c` auto number `LE-{0000}` with
  `startingNumber` 1 deploys fine.
- «fields being inaccessible» also appears when an update writes a non-reparentable
  master-detail (e.g. `Book_Edition__c.Edition__c`): not always a missing field permission
  — task 04. Assigning such a field on a record with Id throws `SObjectException` «Field is
  not writeable».
- Every task with tests carries an expected-red table (red on assertion / expected to
  pass, and why); decisions that change a pending task are applied to its file in the same
  commit — owner rule in `CLAUDE.md` (re-planning, 2026-12-12).

## Next steps

- Phase 3: execute task 04 (documentation), the last one.
- `Copy__c` counter is at 3 after task 01's test copies (`C-00001`…`C-00003`); the Apex
  tests of tasks 02 and 03 consumed more numbers (seen `C-100004`) — reported, touched
  nothing.
- Branch 006 (owner, Phase 2): the three «PRUEBA 006» copies take `C-00001`…`C-00003`;
  the owner's first real copy will be `C-00004` or later — accepted. Branch 006 adds no
  Apex classes or triggers: `EditionTrigger` and `ShelfTrigger` gain `before delete`; tests
  go into the existing `EditionTriggerTest` and `ShelfTriggerTest`.
- Branch 006 exception (owner): no task goes `On review`; the visual part is confirmed by
  the agent in the org (detail in the spec, Constraints).
- Later (owner): Lightning record pages with conditional fields for all objects.
