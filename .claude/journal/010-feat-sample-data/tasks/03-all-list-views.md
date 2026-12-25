# Task 03 — List view `All` («Todos los registros») on the 12 objects with a tab

Branch: feat/sample-data
Depends on: 01
Next: 04
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

From the tab of each of the 12 objects with a tab, the owner can pick the view «Todos los
registros» and see every record of that object, with the columns below.

## Context (spec slice)

Goal (extension, owner, 2026-12-14): from the tab of each object, the owner can see all the
records of that object, not only the recently viewed ones.

- Objects: the 12 with a tab: `Author__c`, `Book__c`, `Book_List__c`, `Bookcase__c`,
  `Collection__c`, `Copy__c`, `Edition__c`, `House__c`, `Room__c`, `Saga__c`, `Shelf__c`,
  `Universe__c`.
- On each one, a list view with API name `All` and label «Todos los registros» (owner).
- No filters: it shows every record of the object (owner).
- Visible to all users of the org; the org has one user, the owner (owner).
- In the tab's view picker it appears next to «Recently Viewed».
- Columns, in this order (owner):
  - `House__c`, `Universe__c`, `Collection__c`: name.
  - `Room__c`: name, `House__c`.
  - `Bookcase__c`: name, `Room__c`.
  - `Shelf__c`: name, `Bookcase__c`.
  - `Author__c`: name, `Alias__c`.
  - `Saga__c`: name, `Universe__c`.
  - `Book__c`: name, `Saga__c`, `Saga_Number__c`, `Effective_Universe__c`,
    `Reading_Status__c`.
  - `Edition__c`: name, `Edition_Type__c`, `Collection__c`, `Pages__c`, `ISBN__c`.
  - `Copy__c`: number (auto number, it is the `Name` field), `Edition__c`, `Shelf__c`.
  - `Book_List__c`: name, `Version__c`.
- Row order: whatever the platform applies by default; the list view sets no order (the
  `ListView` metadata type has no sort field) — owner decision, 2026-12-18.
- Out of scope (spec): list views on objects without a tab (`Book_Author__c`,
  `Book_Edition__c` and the children of `Book_List__c`); other list views with filters;
  changes to «Recently Viewed»; any other change in `force-app/`.
- Acceptance (spec): the 12 list views `All` deploy to `biblioteca` with no errors and the
  gates pass. Owner verification in the browser (`On review`): on the tab of each of the 12
  objects, «Todos los registros» appears in the picker and shows all the sample records of
  that object, with the columns above (row order is not checked). Only the owner's
  confirmation closes the task.
- The org holds the 41 sample records loaded in task 01 (`House__c` 1, `Room__c` 1,
  `Bookcase__c` 1, `Shelf__c` 2, `Author__c` 3 incl. «VV.AA.», `Universe__c` 1, `Saga__c` 1,
  `Book__c` 5, `Collection__c` 1, `Edition__c` 3, `Copy__c` 3, `Book_List__c` 1). Do NOT
  load or clean sample data in this task.

Checked in Phase 2: `force-app/` has no `*.listView-meta.xml` file today; every column field
above exists under `force-app/main/default/objects/<Object>/fields/`.

## Work order

No Apex, no tests, no `test-writer`, no `sf-admin` (its scope does not cover list views),
no permission-set change (list views need none).

1. **Check the org** (read-only): announce and run, alone in its call,
   `sf org list metadata --metadata-type ListView --target-org biblioteca`.
   If any of the 12 `<Object>.All` list views already exists in the org, STOP and report it
   to the owner (the deploy would overwrite it). Otherwise continue.
2. **Create 12 files**, hand-written (no `sf` generator exists for list views — owner rule:
   hand-write at the standard path and validate by deploy), at
   `force-app/main/default/objects/<Object>/listViews/All.listView-meta.xml`, with exactly
   this structure (4-space indent, same XML header as the existing object files):

   ```xml
   <?xml version="1.0" encoding="UTF-8" ?>
   <ListView xmlns="http://soap.sforce.com/2006/04/metadata">
       <fullName>All</fullName>
       <columns>NAME</columns>
       <!-- one <columns> per extra column, in the order of the table -->
       <filterScope>Everything</filterScope>
       <label>Todos los registros</label>
   </ListView>
   ```

   - No `<filters>`, no `<booleanFilter>`, no `<sharedTo>` (no `sharedTo` = visible to all
     users), no `<language>`.
   - `<columns>` values per object, in this order:

     | Object          | `<columns>`, in order                                                             |
     | --------------- | --------------------------------------------------------------------------------- |
     | `House__c`      | `NAME`                                                                            |
     | `Universe__c`   | `NAME`                                                                            |
     | `Collection__c` | `NAME`                                                                            |
     | `Room__c`       | `NAME`, `House__c`                                                                |
     | `Bookcase__c`   | `NAME`, `Room__c`                                                                 |
     | `Shelf__c`      | `NAME`, `Bookcase__c`                                                             |
     | `Author__c`     | `NAME`, `Alias__c`                                                                |
     | `Saga__c`       | `NAME`, `Universe__c`                                                             |
     | `Book__c`       | `NAME`, `Saga__c`, `Saga_Number__c`, `Effective_Universe__c`, `Reading_Status__c` |
     | `Edition__c`    | `NAME`, `Edition_Type__c`, `Collection__c`, `Pages__c`, `ISBN__c`                 |
     | `Copy__c`       | `NAME`, `Edition__c`, `Shelf__c`                                                  |
     | `Book_List__c`  | `NAME`, `Version__c`                                                              |

3. `npm run prettier:verify` (announced, alone): the 12 new files must not appear in its
   warnings. Warnings on files older than this branch are known and out of scope.
4. Gates, exactly as `.claude/instructions/gates.md` says: `scripts/gates/run-lint.sh`,
   then `scripts/gates/run-tests.sh` (its dry-run deploy validates the 12 list views). If
   the org rejects a column (e.g. `Invalid field`), STOP and report the exact error to the
   owner — do not change the column list on your own.
5. **Deploy** (owner approves the command):
   `sf project deploy start --source-dir force-app --target-org biblioteca`.
6. **Retrieve to verify** (announced, alone):
   `sf project retrieve start --metadata ListView:House__c.All --metadata ListView:Universe__c.All --metadata ListView:Collection__c.All --metadata ListView:Room__c.All --metadata ListView:Bookcase__c.All --metadata ListView:Shelf__c.All --metadata ListView:Author__c.All --metadata ListView:Saga__c.All --metadata ListView:Book__c.All --metadata ListView:Edition__c.All --metadata ListView:Copy__c.All --metadata ListView:Book_List__c.All --target-org biblioteca --target-metadata-dir <scratchpad>/010-listviews --unzip`
   (`--output-dir` fails outside the project). Read each retrieved list view and check
   label, `filterScope`, no filters and the columns in the table order. A difference →
   STOP and report.
7. Gate B, then `On review` (see below).

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] Step 1: none of the 12 `<Object>.All` list views existed in the org before.
- [ ] 12 files `force-app/main/default/objects/<Object>/listViews/All.listView-meta.xml`
      exist, one per object of the table, with `fullName` `All`, label «Todos los
      registros», `filterScope` `Everything`, no filters, no `sharedTo`, and the columns of
      the table in that order. No other file under `force-app/` changed.
- [ ] The 12 new files do not appear in `npm run prettier:verify` warnings.
- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-tests.sh` green (Apex tests in the org, ≥ 90 % per class; no LWC
      change).
- [ ] Deployed to `biblioteca` with no errors.
- [ ] Step 6: the 12 retrieved list views match the table (label, scope, no filters,
      columns and their order).
- [ ] Gates pass with this task applied alone (no dependency on a later task).

**Owner verification (browser, after a hard reload — Cmd + Shift + R):**

- [ ] On the tab of each of the 12 objects, «Todos los registros» appears in the view
      picker next to «Recently Viewed».
- [ ] Each view shows all the records of that object currently in the org (counts in
      «Context»), with the columns of the table in that order. Row order is not checked.

After Gate B, set `status.md` to `On review` and STOP. Do NOT tick this task or advance the
pointer until the owner confirms. "No, more X" reopens THIS task — never a new one.

## Out of scope for this task

- List views on `Book_Author__c`, `Book_Edition__c`, `Book_List_Phase__c`,
  `Book_List_Lane__c`, `Book_List_Thread__c`, `Book_List_Item__c`,
  `Book_List_Thread_Item__c`, `Book_List_Item_Link__c`, `Skill_Probe__c`.
- Any other list view, filter or sort; «Recently Viewed».
- Objects, fields, layouts, FlexiPages, tabs, apps, permission sets, Apex, LWC.
- `data/`, `scripts/`, `docs/` (task 04 decides on docs).
- Loading or cleaning sample data.
