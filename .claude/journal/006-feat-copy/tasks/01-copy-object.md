# Task 01 — Copia (`Copy__c`): object, fields, access, tab, layouts and the SOQL check

Branch: feat/copy
Depends on: none
Next: 02
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

Deliver `Copy__c` («Copia») end to end with no Apex: object and its two required lookups
(edition and shelf), `LibraryManager` access, the «Copias» tab, the Copia layout, the
«Copias» related list on Edición and on Balda; confirm the UI in the org (two steps, no
owner review) and run the SOQL check with «PRUEBA 006» records, then clean them up.

## Context (spec slice)

- Goal of the feature: the library records Copias (`Copy__c`): each physical copy of an
  edition (`Edition__c`), always placed on a shelf (`Shelf__c`). Two identical copies of the
  same book are two copies of the same edition. From a copy you reach its edition and,
  through Libro-Edición (`Book_Edition__c`), the books it contains.
- `Copy__c` does not exist in `force-app/` today (checked in Phase 2). If you find an
  equivalent, STOP and ask.
- Existing objects this task touches only through relationships/layouts: `Edition__c`
  («Edición»; `Name` required, trimmed; `Pages__c` required integer > 0;
  `Edition_Type__c` required, e.g. `Pocket` «Bolsillo»; layout `Edition__c-Edition Layout`
  with related list `Book_Edition__c.Edition__c`), `Shelf__c` («Balda»; `Name` required,
  unique in its bookcase; `Bookcase__c` required; layout `Shelf__c-Shelf Layout`, no related
  lists), `Book_Edition__c` (master-detail to `Edition__c`, lookup `Book__c`; deleting an
  edition deletes its links).

### Copy object (owner decisions)

- `Copy__c`, label «Copia», plural «Copias». Search and reports enabled (you can search
  «C-00012» in global search and report on copies); no activities, no history.
- `Name`: auto number, format `C-{00000}`, label «Número». First copy of the org is
  `C-00001` (`startingNumber` 1, set explicitly).
- `Copy__c.Edition__c`, label «Edición». Lookup to `Edition__c`, required, delete
  constraint Restrict («no permitir borrado»). Relationship `Copies` (`Copies__r` from the
  edition), label «Copias».
- `Copy__c.Shelf__c`, label «Balda». Lookup to `Shelf__c`, required, delete constraint
  Restrict. Relationship `Copies` (`Copies__r` from the shelf), label «Copias».
- Edition and shelf of a copy can be changed after creating it; no check on change except
  that they stay required. No other field or validation on `Copy__c`.
- The Spanish delete messages for editions and shelves with copies come in tasks 02 and 03.
  Until then, deleting such an edition or shelf fails with the platform's Restrict error.

### Access (owner decision)

- `LibraryManager`: object entry for `Copy__c` like the others (create, read, edit,
  delete; no view all, no modify all). **No field entries**: `Edition__c` and `Shelf__c` are
  required (the platform does not accept field permissions on required fields) and `Name`
  carries none, as in every other object. Tab `Copy__c` with visibility `Visible`.

### UI (owner decision)

- Tab «Copias» for `Copy__c`, icon `Custom45: Ticket`.
- Copia layout: one section «Información» with `Name` («Número», read-only), `Edition__c`
  («Edición», required) and `Shelf__c` («Balda», required), in that order.
- Edición layout: related list «Copias» with columns Número and Balda.
- Balda layout: related list «Copias» with columns Número and Edición.
- Row order in the related lists: platform default, no sort set.
- **Branch exception (owner, 2026-12-12): no `On review`.** The UI is accepted when the
  deploy passes and the agent confirms in the org in two steps: (1) a query in the org
  returns the `Copy__c` tab and the Copia, Edición and Balda layouts; (2) the agent
  retrieves from the org, only to read them, into a temporary folder **outside the
  project**, those three layouts and the tab, and checks them against this task (fields and
  order of the Copia layout, «Copias» list with its columns on Edición and Balda, tab
  icon). The owner reviews the UI visually later, for the whole app.

### SOQL check (owner decision)

- Query, starting from a copy by its number, one row per book of that copy's edition:

  ```
  SELECT Edition__r.Name, Book__r.Name FROM Book_Edition__c
  WHERE Edition__c IN (SELECT Edition__c FROM Copy__c WHERE Name = '<número de la copia>')
  ORDER BY Book__r.Name
  ```

- Test records, created in the org with owner approval and deleted at the end, all with the
  prefix «PRUEBA 006»: location (house, room, bookcase, shelf); books «PRUEBA 006 Libro A»,
  «PRUEBA 006 Libro B», «PRUEBA 006 Libro C»; editions (100 pages, type `Pocket`) «PRUEBA
  006 Edición 1 libro» with Libro A and «PRUEBA 006 Edición 2 libros» with Libros B and C;
  copies, all on the test shelf: one of «Edición 1 libro» and two of «Edición 2 libros».
- Expected result:

  | Query with the copy of…                 | Rows | Content (Edición – Libro)                              |
  | --------------------------------------- | ---- | ------------------------------------------------------ |
  | «Edición 1 libro»                       | 1    | Edición 1 libro – Libro A                              |
  | each of the two «Edición 2 libros» ones | 2    | Edición 2 libros – Libro B; Edición 2 libros – Libro C |

- Cleanup, in this order: copies; editions (their Libro-Edición go with them); books;
  shelf, bookcase, room and house. At the end, a check confirms no «PRUEBA 006» record is
  left in any of those objects.
- Decision (Phase 2, owner, 2026-12-12): the three test copies take `C-00001`, `C-00002`,
  `C-00003`; the counter does not go back when they are deleted, so the owner's first real
  copy will be `C-00004` or later. Accepted.

### Project rules that apply

- API names in English, labels in Spanish. No `gender` (org `en_US`).
- `sf-admin verdict (task 01): yes` in `.claude/status.md` → sf-admin writes the object and
  fields (sobject/field generators are interactive: hand-written XML at the standard path,
  validated by deploy — owner decision).
- Tabs: `sf schema generate tab`; `--directory` must end in `/tabs`. A `tabSettings` entry
  goes with its tab, never before it.
- Deploy warnings `<Name>__gvs ... not found in the local project` are harmless.
- Retrieve-to-verify: `--output-dir` fails outside the project; use
  `--target-metadata-dir <dir> --unzip`.
- No Apex classes, triggers or tests in this task (no Apex logic).

## Work order

### 1. Object and fields — sf-admin

Read the line `sf-admin verdict (task 01): …` in `.claude/status.md`. `yes` → invoke the
Agent tool with `subagent_type: sf-admin` and exactly the assignment below (verbatim). Any
other value or missing → STOP and ask. Compare every file with the assignment element by
element and list differences at Gate B; if wrong or missing, STOP and report.

> Create the custom object `Copy__c` and its two custom fields in
> `force-app/main/default/objects/Copy__c/`. Nothing else: no validation rules, no other
> objects, layouts, tabs or permission sets.
>
> 1. `Copy__c.object-meta.xml`: same elements and values as
>    `force-app/main/default/objects/Edition__c/Edition__c.object-meta.xml`, except
>    `label` «Copia», `pluralLabel` «Copias», `startsWith` Consonant, and `nameField`:
>    `displayFormat` `C-{00000}`, `label` «Número», `startingNumber` 1, `type` AutoNumber
>    (same element order as the `nameField` of
>    `force-app/main/default/objects/Book_Edition__c/Book_Edition__c.object-meta.xml`). Do
>    NOT add `gender`.
> 2. `fields/Edition__c.field-meta.xml`: `fullName` `Edition__c`, `deleteConstraint`
>    Restrict, `label` «Edición», `referenceTo` `Edition__c`, `relationshipLabel` «Copias»,
>    `relationshipName` `Copies`, `required` true, `trackTrending` false, `type` Lookup
>    (same shape as `force-app/main/default/objects/Shelf__c/fields/Bookcase__c.field-meta.xml`).
> 3. `fields/Shelf__c.field-meta.xml`: `fullName` `Shelf__c`, `deleteConstraint` Restrict,
>    `label` «Balda», `referenceTo` `Shelf__c`, `relationshipLabel` «Copias»,
>    `relationshipName` `Copies`, `required` true, `trackTrending` false, `type` Lookup
>    (same shape).
>
> Use the XML element order of the existing files. Report the files you created.

If the deploy rejects `startingNumber`, STOP and report the exact error (do not remove it).

### 2. Permission set `LibraryManager` — object entry

`force-app/main/default/permissionsets/LibraryManager.permissionset-meta.xml`: add one
`objectPermissions` for `Copy__c` (allowCreate, allowDelete, allowEdit, allowRead `true`;
modifyAllRecords, viewAllRecords `false`; same element order as the others), placed
alphabetically (after `Collection__c`, before `Edition__c`). No `fieldPermissions`. Do not
touch existing entries.

### 3. Tab and its `tabSettings`

- `sf schema generate tab --object Copy__c --icon 45 --directory force-app/main/default/tabs`
  (`45` → `Custom45: Ticket` in the plugin's list). The resulting
  `force-app/main/default/tabs/Copy__c.tab-meta.xml` must have `customObject` true and
  `motif` `Custom45: Ticket`; if the generator writes another shape than
  `Edition__c.tab-meta.xml`, STOP and report.
- `LibraryManager`: add `tabSettings` `<tab>Copy__c</tab>` `<visibility>Visible</visibility>`,
  alphabetically (after `Collection__c`, before `Edition__c`).

### 4. Layouts

- New `force-app/main/default/layouts/Copy__c-Copy Layout.layout-meta.xml`: same structure
  as `Book_Edition__c-Book Edition Layout.layout-meta.xml` (section «Información»,
  `OneColumn`, same `show…` flags), with `layoutItems` in order: `Name` Readonly,
  `Edition__c` Required, `Shelf__c` Required. No related lists.
- `Edition__c-Edition Layout.layout-meta.xml`: add a second `relatedLists`, right after the
  existing `Book_Edition__c.Edition__c` one (unchanged), with, in this element order:
  `<fields>NAME</fields>`, `<fields>Shelf__c</fields>`,
  `<relatedList>Copy__c.Edition__c</relatedList>`.
- `Shelf__c-Shelf Layout.layout-meta.xml`: add, after `layoutSections`, one `relatedLists`
  with `<fields>NAME</fields>`, `<fields>Edition__c</fields>`,
  `<relatedList>Copy__c.Shelf__c</relatedList>`.
- No `sortField`, `sortOrder` or `excludeButtons`. Nothing else changes.

### 5. Gates and deploy

Run `scripts/gates/run-lint.sh`, then `scripts/gates/run-tests.sh` (existing tests must stay
green; no test is added in this task). Then
`sf project deploy start --source-dir force-app --target-org biblioteca` (owner approves).

### 6. UI confirmation in the org (two steps)

`<scratch>` = the session's scratchpad directory (absolute path, outside the project).

1. Existence: `sf org list metadata --metadata-type CustomTab --target-org biblioteca` lists
   `Copy__c`; `sf org list metadata --metadata-type Layout --target-org biblioteca` lists
   `Copy__c-Copy Layout`, `Edition__c-Edition Layout` and `Shelf__c-Shelf Layout`.
2. Content:
   `sf project retrieve start --metadata "Layout:Copy__c-Copy Layout" --metadata "Layout:Edition__c-Edition Layout" --metadata "Layout:Shelf__c-Shelf Layout" --metadata CustomTab:Copy__c --target-org biblioteca --target-metadata-dir <scratch>/006-ui-check --unzip`.
   Read the retrieved files (never copy them into the project) and check: Copia layout
   section «Información» with `Name` Readonly, `Edition__c` Required, `Shelf__c` Required in
   that order; Edición layout has related list `Copy__c.Edition__c` with columns `NAME`,
   `Shelf__c`; Balda layout has related list `Copy__c.Shelf__c` with columns `NAME`,
   `Edition__c`; tab `motif` `Custom45: Ticket`. Any difference → STOP and report.

### 7. SOQL check with «PRUEBA 006» records

Announce each command and wait for the owner's approval (records in the org).

1. Write `<scratch>/006-create.apex` (outside the project) that, in this order, inserts:
   `House__c` «PRUEBA 006 Casa»; `Room__c` «PRUEBA 006 Habitación» (`House__c` = the
   house); `Bookcase__c` «PRUEBA 006 Estantería» (`Room__c` = the room); `Shelf__c`
   «PRUEBA 006 Balda» (`Bookcase__c` = the bookcase); `Book__c` «PRUEBA 006 Libro A»,
   «PRUEBA 006 Libro B», «PRUEBA 006 Libro C» (only `Name`); `Edition__c` «PRUEBA 006
   Edición 1 libro» and «PRUEBA 006 Edición 2 libros» (`Pages__c` 100, `Edition_Type__c`
   `Pocket`); `Book_Edition__c` (Edición 1 libro, Libro A), (Edición 2 libros, Libro B),
   (Edición 2 libros, Libro C); then **one** insert of a list of three `Copy__c`, all with
   `Shelf__c` = the test shelf, in this order: Edición 1 libro, Edición 2 libros, Edición 2
   libros. Run `sf apex run --file <scratch>/006-create.apex --target-org biblioteca`.
2. `sf data query --query "SELECT Name, Edition__r.Name FROM Copy__c WHERE Shelf__r.Name = 'PRUEBA 006 Balda' ORDER BY Name" --target-org biblioteca`
   → exactly 3 rows: `C-00001` «PRUEBA 006 Edición 1 libro», `C-00002` and `C-00003`
   «PRUEBA 006 Edición 2 libros». If the numbers differ, STOP and report (do not clean up
   yet).
3. Run the spec query three times with `sf data query --query "<query>" --target-org biblioteca`,
   with `C-00001`, `C-00002` and `C-00003`. Expected: `C-00001` → 1 row («PRUEBA 006
   Edición 1 libro», «PRUEBA 006 Libro A»); `C-00002` and `C-00003` → 2 rows each («PRUEBA
   006 Edición 2 libros» with «PRUEBA 006 Libro B», then «PRUEBA 006 Libro C»). Any
   difference → STOP and report (do not clean up yet).
4. Write `<scratch>/006-cleanup.apex` that deletes, each with its own query and DML, in
   this order: `Copy__c WHERE Shelf__r.Name = 'PRUEBA 006 Balda'`; `Edition__c WHERE Name
LIKE 'PRUEBA 006%'`; `Book__c WHERE Name LIKE 'PRUEBA 006%'`; then `Shelf__c`,
   `Bookcase__c`, `Room__c`, `House__c`, each `WHERE Name LIKE 'PRUEBA 006%'`. Run
   `sf apex run --file <scratch>/006-cleanup.apex --target-org biblioteca`.
5. Write `<scratch>/006-verify-clean.apex` that counts, and `Assert.areEqual(0, …)` with a
   message naming the object, the records left in: `House__c`, `Room__c`, `Bookcase__c`,
   `Shelf__c`, `Book__c`, `Edition__c` (each `WHERE Name LIKE 'PRUEBA 006%'`);
   `Book_Edition__c WHERE Edition__r.Name LIKE 'PRUEBA 006%' OR Book__r.Name LIKE 'PRUEBA 006%'`;
   `Copy__c WHERE Edition__r.Name LIKE 'PRUEBA 006%' OR Shelf__r.Name LIKE 'PRUEBA 006%'`.
   Run `sf apex run --file <scratch>/006-verify-clean.apex --target-org biblioteca` →
   success, no failed assertion. Paste each command's full output at Gate B.

Only the Apex in these scratch files may do DML on test data; every query has a `WHERE`.

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] sf-admin assignment delivered exactly; differences listed at Gate B.
- [ ] Permission set diff: only the `Copy__c` object entry and `tabSettings`; no field
      entries.
- [ ] Tab `Copy__c` with `Custom45: Ticket`; layout diffs match step 4.
- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-tests.sh` green (Apex tests in the org, ≥ 90 % per class; Jest if LWC).
- [ ] Deployed to `biblioteca` with no errors (`startingNumber` 1 accepted).
- [ ] UI confirmed in the org in the two steps of step 6.
- [ ] Test copies are `C-00001`…`C-00003`; the spec query returns the expected table for
      each; cleanup done and the verify script passes (no «PRUEBA 006» records left).
- [ ] Gates pass with this task applied alone (no dependency on a later task).

**Owner verification (only if the behaviour can only be seen in the org or is configured by clicks):**

- (none: branch exception — the UI is confirmed by the agent in step 6; the owner reviews
  it visually later for the whole app. Do NOT set `On review`.)

## Out of scope for this task

- The Spanish messages when deleting an edition or shelf with copies (tasks 02 and 03).
- Any Apex class, trigger or test.
- Any other field or validation on `Copy__c`; any change to `Edition__c`, `Book_Edition__c`,
  `Book__c`, `Shelf__c` beyond the related lists.
- Lightning app, Lightning record page, LWC.
- `docs/behaviour/` (task 04).
