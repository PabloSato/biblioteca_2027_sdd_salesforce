# Status

Status: In progress
<!-- Pick exactly one: In definition | In progress | On review | Complete -->

Date: 2026-12-18
Branch: feat/book-edition-service
Journal: .claude/journal/011-feat-book-edition-service/
Current task:
<!-- The ONE task the executor loads on start. Empty during Phases 1–2 (no task yet).
     When Status is On review, this is the task awaiting the owner's verdict. -->

## Current focus

Branch 011 (`feat/book-edition-service`): spec approved, Phase 2 (plan) next. Spec in
`.claude/journal/011-feat-book-edition-service/011-spec.md` (owner-approved 2026-12-18):
`BookService` (`createBook`, `createEdition`), insert guards on `Book__c`/`Edition__c`,
automatic VV.AA. (`Author__c.Code__c` = `VVAA`, `Book_Author__c.Replace_Default_Author__c`),
edition deleted when its last copy goes, sample data reload. No `On review` in this branch.

Previous: Branch 010 extension 2 (owner, 2026-12-18): location path «Ubicación» (`Location_Path__c`)
on `Room__c`, `Bookcase__c`, `Shelf__c`, `Copy__c`. Re-plan approved (2026-12-18): task 04
(`location-path`, no `On review`) then 05 (documentation, replaces the old pending 04).
Branch 010 is COMPLETE again: tasks 01–05 done (03: 12 `All` list views, owner-verified; 04:
`Location_Path__c` deployed and checked by retrieve and queries; 05: documented in
`docs/behaviour` for House, Room, Bookcase, Shelf, Copy). Owner pushes and opens the PR.
Previous state: branch 010 complete: tasks 01 (sample data + `scripts/sample-data.js` `load`/`clean`) and
02 (documentation: nothing to document) done; the org holds the 41 sample records. Owner
pushes and opens the PR. Branch 010 is numbered 010 because folder 009
(`feat/library-manager-access`) exists empty with no commits.

## Key decisions (durable)

<!-- Short, durable decisions the NEXT executor must know without reading the log.
     Full detail lives in NNN-decisions.md. -->

- Reusable picklist values are Global Value Sets (`EditionType`, `Tag`, `Language`,
  `ReadingStatus`) — so future `Book__c` / `Edition__c` fields reuse them.
- Picklist values: API name in English PascalCase; label in Spanish, Title Case — owner rule
  (also written into `.claude/agents/sf-admin.md`).
- Seed data (e.g. «VV.AA.») lives in `data/seed/`, loaded with `sf data import tree` with
  owner approval; sample data goes to `data/sample/`, never mixed — owner decision.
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
- Branch 006 (`feat/copy`) complete: `Copy__c` exists; `EditionTrigger` and `ShelfTrigger`
  have `before delete` (copies block). Its no-`On review` exception was for branch 006 only.
- Branch 007 (owner, Phase 2): approved Apex names — triggers `BookListTrigger`,
  `BookListPhaseTrigger`, `BookListLaneTrigger`, `BookListThreadTrigger`,
  `BookListItemTrigger`, `BookListThreadItemTrigger`, `BookListItemLinkTrigger`; classes
  `BookListNumbering`, `BookListItemHandler`, `BookListThreadItemHandler`,
  `BookListItemLinkHandler`; tests `…TriggerTest` per trigger (book delete block in
  existing `BookTriggerTest`). `RecordNameUniqueness`, `LocationHandler` reused unchanged;
  `BookHandler` gains `blockDeleteInLists`.
- Test-writing lessons live in `.claude/agents/test-writer.md` § Known platform traps
  (test-writer reads only its definition and the task); metadata lessons in `sf-admin.md`.
  Before any red, the main agent reads the tests against that list — owner (2026-12-13).
- Branch 007 (task 02): `BookListNumbering` (shared, `inherited sharing`) exists with one
  method `enforceUniquePositiveInteger(newRecords, oldMap, parentField, numberField,
keyField, invalidMessage, duplicateMessage)`; tasks 04 and 06 reuse it. Never `cd` in a
  command: it moves the shell out of `/app/workspace` and the gate scripts are not found.
- Branch 007: in-list lookups (item → phase/lane, diálogo → items) are SetNull + app delete
  blocks so the list cascade delete is never blocked; «integer > 0» is checked in Apex
  (`BookListNumbering`), not validation rules; no `On review` in this branch (owner).
- Layout related lists on a junction (re-plan 2026-12-14): on the related list of the
  SECONDARY master, the primary master-detail is not a valid column (`Invalid field`); write
  the primary master's field as `<MasterObject>.NAME` (e.g. `Book_List_Thread__c.NAME`). If
  a column is rejected, the owner sets it by clicks and we retrieve to learn its name.
- Branch 008 (owner): no `On review` in this branch — verification is deploy + gates only.
- Branch 008 (owner, Phase 2): record pages `Book_Record_Page` («Página de Libro») and
  `Edition_Record_Page` («Página de Edición»); app and pages on desktop AND phone; tab
  deletion via destructive manifest in git at `manifest/008-remove-list-tabs/`; `Cover__c`
  IMAGE() alt text «Portada». No Apex in this branch.
- FlexiPages (branch 008 re-plan): a new page has NO `<mode>` in its regions (`Replace`
  needs a parent template). Dynamic Forms visibility rules reject lookup fields as
  `leftValue` (EQUAL/NE): use `{!Record.<Lookup>__r.Name}`, which reflects SAVED values —
  owner accepted that visibility does not react to unsaved edits.
- A retrieved formula field omits `<formulaTreatBlanksAs>BlankAsBlank` (platform default):
  not a deploy defect; keep it in the local file — task 04, branch 008.
- Committing with uncommitted `force-app/` work in the tree: `require-clean-force-app.sh`
  blocks it; with owner approval, `git stash push --include-untracked -- force-app`,
  commit, then `git stash pop`.
- Branch 010 (owner, Phase 2): names `scripts/sample-data.js` (`load` / `clean`),
  `data/sample/sample-plan.json`, `data/sample/<ObjectApiName>.json`, Ids file
  `data/sample/loaded-ids.json` (git-ignored), blocker test book «Bloqueo de prueba».
- `sf data import tree --plan` loses the Ids already created when a later file fails
  (plugin-data 5.1.32): the script imports one object per `--files` call and resolves the
  `@Ref` itself — owner-approved.
- `ListView` metadata has no sort field: the `All` list views set no row order (owner removed
  the sort requirement from the spec, 2026-12-18).

- Branch 010 extension 2 (owner): field `Location_Path__c` («Ubicación»), compact layouts
  `Location_Path` («Ubicación»); «Ubicación» replaces the parent column where the parent is
  only displayed; record layouts keep the parent lookups. Search layouts get it in BOTH
  «Search Results» and «Lookup Dialogs»: NOT checked against the docs (help.salesforce.com
  renders empty, developer.salesforce.com 403 via the proxy). No `On review` (owner).

## Next steps

- Branch 011: `/clear`, then Phase 2 — write `011-plan.md`, `tasks/` and an empty
  `011-decisions.md` from the approved spec. Branch 011 was created from `develop`.
- Branch 010 complete: the owner pushes and opens the PR (reference branch is `develop`,
  not `main`).
- Sample data lives in `biblioteca` now: `node scripts/sample-data.js clean` removes it
  (takes > 2 min: run it in the background); `loaded-ids.json` is git-ignored.
- Sample data is temporary test data (load → test → clean): no collision pre-checks — owner.
- Never stop `scripts/gates/run-tests.sh` (or a deploy) once launched: killing the `sf` CLI
  does NOT cancel the validation in the org, and orphans queue up one behind another
  (branch 007, task 05). If one must be cancelled, the owner does it in Deployment Status.
