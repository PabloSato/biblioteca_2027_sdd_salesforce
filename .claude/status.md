# Status

Status: In progress
<!-- Pick exactly one: In definition | In progress | On review | Complete -->

Date: 2026-12-11
Branch: feat/book-saga-universe
Journal: .claude/journal/004-feat-book-saga-universe/
Current task: .claude/journal/004-feat-book-saga-universe/tasks/03-saga-universe-delete-block.md
<!-- The ONE task the executor loads on start. Empty during Phases 1–2 (no task yet).
     When Status is On review, this is the task awaiting the owner's verdict. -->

## Current focus

Task 02 (`book-page-effective-universe`) done and committed: `Effective_Universe__c`
formula, «Cómic» label, «Saga y universo» section on the Libro page, `LibraryManager`
read permission; owner-verified in the org. **Before task 03 the owner will open a
redefinition session:** having both «Universo» and «Universo efectivo» on the Libro page
does not convince them. Do not start task 03 until the owner says how to proceed.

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
- Retrieve-to-verify: `--output-dir` fails outside the project; use
  `--target-metadata-dir <scratchpad>/<dir> --unzip` instead. Deploy warnings
  `<Name>__gvs ... not found in the local project` are harmless.

## Next steps

- Owner: redefinition session about «Universo» / «Universo efectivo» on Book. Then
  Phase 3: task 03 and 04 (documentation), unless the redefinition changes the plan. Task 04 must document the
  rounding and the one-error-per-field amendment of task 01.
- Owner: push `feat/book-author` and open the PR if not done yet (the agent never pushes).
