# Task 04 — «Ubicación» (`Location_Path__c`): location path on rooms, bookcases, shelves and copies

Branch: feat/sample-data
Depends on: 03
Next: 05
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

A room, bookcase, shelf or copy shows its full path from the house («Ubicación») in its
record header, in the lookup results (rooms, bookcases, shelves), in the copies related list
of an edition and in the `All` list views, instead of only its direct parent's name.

## Context (spec slice)

Goal (extension 2, owner, 2026-12-18): on the standard pages, a room, bookcase, shelf or
copy says where it is with its full path from the house («Ubicación»), not only the name of
its direct parent; so two «Balda 1» on different bookcases can be told apart, also when
picking them in a lookup.

- Text formula field, API name `Location_Path__c`, label «Ubicación», the same on the four
  objects (owner). It joins the names with « › » (space, ›, space):
  - `Room__c`: name of the house.
  - `Bookcase__c`: house › room.
  - `Shelf__c`: house › room › bookcase.
  - `Copy__c`: house › room › bookcase › shelf.
- The four lookups of the chain are required (`Room__c.House__c`, `Bookcase__c.Room__c`,
  `Shelf__c.Bookcase__c`, `Copy__c.Shelf__c`, all `Lookup`, `required` `true`,
  `Restrict`; relationship names `Rooms`, `Bookcases`, `Shelves`, `Copies`): the path never
  has empty segments.
- Read-only in the `LibraryManager` permission set, like the other formulas (owner).
- Compact layout on each of the four objects, API name `Location_Path`, label «Ubicación»,
  with the fields name (on `Copy__c`, the number — it is the `Name` field, auto number) and
  «Ubicación», in that order; assigned as the object's default compact layout: it is what
  the record header shows (owner).
- Where the direct parent is only displayed, «Ubicación» replaces it (owner, 2026-12-18):
  - Copies related list on the Edition page: number, «Ubicación» (before: number,
    `Shelf__c`).
  - `All` list views:
    - `Copy__c`: number, `Edition__c`, «Ubicación» (before `Shelf__c`).
    - `Shelf__c`: name, «Ubicación» (before `Bookcase__c`).
    - `Bookcase__c`: name, «Ubicación» (before `Room__c`).
    - `Room__c`: name, «Ubicación» (before `House__c`).
  - «Ubicación» is plain text without a link: those columns lose the link to the parent;
    accepted (owner).
- On the record page layout of Copy, Shelf, Bookcase and Room the lookup to the parent
  stays (it is the field being edited) and «Ubicación» is NOT added to the body: the path
  shows in the header through the compact layout (owner).
- Lookup search results: on `Room__c`, `Bookcase__c` and `Shelf__c`, «Ubicación» is the
  (only) additional field of the «Search Results» AND «Lookup Dialogs» search layouts, so
  that when picking a room, bookcase or shelf in a lookup its path shows next to the name
  (owner). NOT CHECKED against the documentation (it could not be read): both are set to
  cover whichever Lightning uses; accepted by the owner with no browser check. `Copy__c`
  gets no search layout change (no lookup points to `Copy__c`).
- Out of scope (spec): «Ubicación» on `House__c` or other objects; adding it to the record
  body; removing the parent lookups from the record layouts; links inside the path; FlexiPage
  changes; other columns or list views; Apex.
- Acceptance (spec): no `On review` and no browser checks (owner): gates green, deploy to
  `biblioteca` with no errors, retrieve of compact layouts, search layouts, Edition layout
  and list views equal to this task, and read-only queries on the loaded sample data that
  return exactly:
  - `Copy__c` (3): two with «Casa de ejemplo › Salón › Estantería del salón › Balda 1» (the
    ones of editions «El Hobbit» and «La Comunidad del Anillo») and one with «Casa de
    ejemplo › Salón › Estantería del salón › Balda 2» (the one of «Ficciones / El Aleph»);
  - `Shelf__c` «Balda 1» and «Balda 2»: «Casa de ejemplo › Salón › Estantería del salón»;
  - `Bookcase__c` «Estantería del salón»: «Casa de ejemplo › Salón»;
  - `Room__c` «Salón»: «Casa de ejemplo».
    What only shows on screen (header, lookup dropdown, columns) stays unverified by eye;
    accepted by the owner.

Facts checked in Phase 2 (re-plan 2026-12-18):

- No `Location_Path__c` field, no `compactLayouts/` folder and no `<searchLayouts>` /
  `<compactLayoutAssignment>` element exist in `force-app/` for any object.
- The Edition record page (`Edition_Record_Page`) shows the copies related list with
  `force:relatedListSingleContainer` (`relatedListApiName` `Copies__r`,
  `relatedListComponentOverride` `NONE`): its columns come from the page layout
  `Edition__c-Edition Layout`, related list `Copy__c.Edition__c`, today `NAME`, `Shelf__c`.
  The FlexiPage is NOT changed.
- Current `All` list views (task 03) of the four objects: `Room__c` `NAME`, `House__c`;
  `Bookcase__c` `NAME`, `Room__c`; `Shelf__c` `NAME`, `Bookcase__c`; `Copy__c` `NAME`,
  `Edition__c`, `Shelf__c`.
- The org holds the 41 sample records (task 01); do NOT load or clean sample data.
- `sf-admin verdict (task 01): yes` in `.claude/status.md` → sf-admin writes the fields and
  their permissions (field generator is interactive: hand-written XML at the standard
  path, validated by deploy — owner decision).
- No `sf` generator exists for compact layouts, search layouts, layouts or list views →
  the main agent hand-writes them at their standard path (owner rule) and validates by
  deploy. Editing an `.object-meta.xml` triggers the `custom-object-metadata` skill: follow
  it.
- Retrieve-to-verify: `--target-metadata-dir <scratchpad>/<dir> --unzip` (never
  `--output-dir`); never copy retrieved files into the project. A retrieved formula may come
  back XML-escaped instead of CDATA, and may omit `formulaTreatBlanksAs` `BlankAsBlank`:
  not a defect.
- Run the gates exactly as `.claude/instructions/gates.md` says.

## Work order

No Apex and no tests: formula fields, layouts and list views are not Apex; no task here for
`test-writer`. Nothing to ask the owner: every name and value is below.

### 0. Check the org (read-only)

Announce and run, alone in its call:
`sf org list metadata --metadata-type CompactLayout --target-org biblioteca`.
If any of `Room__c.Location_Path`, `Bookcase__c.Location_Path`, `Shelf__c.Location_Path`,
`Copy__c.Location_Path` exists, STOP and report it to the owner (the deploy would
overwrite it). Otherwise continue.

### 1. Fields and permissions — sf-admin

Read the line `sf-admin verdict (task 01): …` in `.claude/status.md`. `yes` → invoke the
Agent tool with `subagent_type: sf-admin` and exactly the assignment below (verbatim). Any
other value or missing → STOP and ask. Compare every file with the assignment element by
element and list differences at Gate B; if wrong or missing, STOP and report.

> Create four custom formula fields and their permissions in `LibraryManager`. Nothing
> else: no layouts, no compact layouts, no search layouts, no list views, no other fields,
> no change to any `.object-meta.xml`.
>
> 1. Four files, each with exactly these elements, in this order, following the style of
>    `force-app/main/default/objects/Book_List_Thread_Item__c/fields/Book_Title__c.field-meta.xml`
>    (formula wrapped in `<![CDATA[ … ]]>` as the `custom-object-metadata` skill says):
>    `fullName` `Location_Path__c`, `description` (below), `externalId` `false`,
>    `formula` (below), `formulaTreatBlanksAs` `BlankAsBlank`, `label` `Ubicación`,
>    `required` `false`, `trackTrending` `false`, `type` `Text`, `unique` `false`.
>    The separator is the 3-character string space, `›` (U+203A), space.
>    - `force-app/main/default/objects/Room__c/fields/Location_Path__c.field-meta.xml`
>      - description: `Ruta de la habitación desde la casa, para saber dónde está.`
>      - formula: `House__r.Name`
>    - `force-app/main/default/objects/Bookcase__c/fields/Location_Path__c.field-meta.xml`
>      - description: `Ruta de la estantería desde la casa (casa › habitación), para saber dónde está.`
>      - formula: `Room__r.House__r.Name & " › " & Room__r.Name`
>    - `force-app/main/default/objects/Shelf__c/fields/Location_Path__c.field-meta.xml`
>      - description: `Ruta de la balda desde la casa (casa › habitación › estantería), para saber dónde está.`
>      - formula: `Bookcase__r.Room__r.House__r.Name & " › " & Bookcase__r.Room__r.Name & " › " & Bookcase__r.Name`
>    - `force-app/main/default/objects/Copy__c/fields/Location_Path__c.field-meta.xml`
>      - description: `Ruta de la copia desde la casa (casa › habitación › estantería › balda), para encontrarla.`
>      - formula: `Shelf__r.Bookcase__r.Room__r.House__r.Name & " › " & Shelf__r.Bookcase__r.Room__r.Name & " › " & Shelf__r.Bookcase__r.Name & " › " & Shelf__r.Name`
> 2. `force-app/main/default/permissionsets/LibraryManager.permissionset-meta.xml`: add four
>    `fieldPermissions` blocks, each with `editable` `false`, `readable` `true`, keeping the
>    list in alphabetical order:
>    - `Bookcase__c.Location_Path__c` right before the block for `Bookcase__c.Unique_Key__c`;
>    - `Copy__c.Location_Path__c` right after `Bookcase__c.Unique_Key__c` (before
>      `Edition__c.Collection_Number__c`);
>    - `Room__c.Location_Path__c` right before `Room__c.Unique_Key__c`;
>    - `Shelf__c.Location_Path__c` right before `Shelf__c.Unique_Key__c`.
>      Nothing else in the file changes.
>
> Do not deploy.

### 2. Compact layouts — main agent

Create four files, hand-written, 4-space indent, same XML header as the existing object
files, at `force-app/main/default/objects/<Object>/compactLayouts/Location_Path.compactLayout-meta.xml`
for `Room__c`, `Bookcase__c`, `Shelf__c` and `Copy__c`, each with exactly:

```xml
<?xml version="1.0" encoding="UTF-8" ?>
<CompactLayout xmlns="http://soap.sforce.com/2006/04/metadata">
    <fullName>Location_Path</fullName>
    <fields>Name</fields>
    <fields>Location_Path__c</fields>
    <label>Ubicación</label>
</CompactLayout>
```

### 3. Objects: default compact layout and search layouts — main agent

Edit the four `.object-meta.xml` files (follow the `custom-object-metadata` skill). Add
only these elements, keeping the alphabetical element order of the file; nothing else
changes (no description changes):

- `Room__c`, `Bookcase__c`, `Shelf__c`, `Copy__c`: `<compactLayoutAssignment>Location_Path</compactLayoutAssignment>`,
  as the first element, right before `<deploymentStatus>` (today the first element of all
  four files).
- `Room__c`, `Bookcase__c`, `Shelf__c` only (NOT `Copy__c`): right after `<pluralLabel>`
  (before `<sharingModel>`):

  ```xml
  <searchLayouts>
          <lookupDialogsAdditionalFields
    >Location_Path__c</lookupDialogsAdditionalFields>
          <searchResultsAdditionalFields
    >Location_Path__c</searchResultsAdditionalFields>
      </searchLayouts>
  ```

### 4. Edition layout — main agent

In `force-app/main/default/layouts/Edition__c-Edition Layout.layout-meta.xml`, in the
`relatedLists` block whose `relatedList` is `Copy__c.Edition__c`, replace
`<fields>Shelf__c</fields>` with `<fields>Location_Path__c</fields>`. Columns become
`NAME`, `Location_Path__c`. Nothing else in the file changes.

### 5. List views — main agent

In `force-app/main/default/objects/<Object>/listViews/All.listView-meta.xml`, replace one
`<columns>` value, in place (same position); nothing else changes:

| Object        | Replace       | With               | Resulting columns, in order              |
| ------------- | ------------- | ------------------ | ---------------------------------------- |
| `Room__c`     | `House__c`    | `Location_Path__c` | `NAME`, `Location_Path__c`               |
| `Bookcase__c` | `Room__c`     | `Location_Path__c` | `NAME`, `Location_Path__c`               |
| `Shelf__c`    | `Bookcase__c` | `Location_Path__c` | `NAME`, `Location_Path__c`               |
| `Copy__c`     | `Shelf__c`    | `Location_Path__c` | `NAME`, `Edition__c`, `Location_Path__c` |

### 6. Checks

1. `npm run prettier:verify` (announced, alone): no file created or changed by this task
   may appear in its warnings. Warnings on the 5 files older than this branch
   (`eslint.config.js`, `jest.config.js`, `package.json`, `README.md`, a journal 008 task
   file) are known and out of scope.
2. Gates, exactly as `.claude/instructions/gates.md` says: `scripts/gates/run-lint.sh`,
   then `scripts/gates/run-tests.sh` (its dry-run deploy validates the metadata). If the
   org rejects anything (formula, compact layout, search layout, column), STOP and report
   the exact error to the owner — do not change names, formulas or columns on your own.
3. **Deploy** (owner approves the command):
   `sf project deploy start --source-dir force-app --target-org biblioteca`.
4. **Retrieve to verify** (announced, alone):
   `sf project retrieve start --metadata CustomObject:Room__c --metadata CustomObject:Bookcase__c --metadata CustomObject:Shelf__c --metadata CustomObject:Copy__c --metadata CompactLayout:Room__c.Location_Path --metadata CompactLayout:Bookcase__c.Location_Path --metadata CompactLayout:Shelf__c.Location_Path --metadata CompactLayout:Copy__c.Location_Path --metadata "Layout:Edition__c-Edition Layout" --metadata ListView:Room__c.All --metadata ListView:Bookcase__c.All --metadata ListView:Shelf__c.All --metadata ListView:Copy__c.All --target-org biblioteca --target-metadata-dir <scratchpad>/010-location-path --unzip`.
   Read what came back and check: the four `Location_Path__c` fields (label, type `Text`,
   formula); each object's `compactLayoutAssignment` = `Location_Path`; each compact
   layout's fields `Name`, `Location_Path__c` and label «Ubicación»; on `Room__c`,
   `Bookcase__c`, `Shelf__c` the `searchLayouts` hold `Location_Path__c` in both
   `lookupDialogsAdditionalFields` and `searchResultsAdditionalFields`; the Edition layout's
   `Copy__c.Edition__c` related list = `NAME`, `Location_Path__c`; the four list views'
   columns as in step 5. Any difference → STOP and report.
5. **Queries** (read-only, each announced and alone in its call):
   - `sf data query --query "SELECT Name, Edition__r.Name, Shelf__r.Name, Location_Path__c FROM Copy__c ORDER BY Name" --target-org biblioteca`
   - `sf data query --query "SELECT Name, Location_Path__c FROM Shelf__c ORDER BY Name" --target-org biblioteca`
   - `sf data query --query "SELECT Name, Location_Path__c FROM Bookcase__c ORDER BY Name" --target-org biblioteca`
   - `sf data query --query "SELECT Name, Location_Path__c FROM Room__c ORDER BY Name" --target-org biblioteca`

   Expected, exactly (the org holds only the sample data and «VV.AA.»):
   - `Copy__c`, 3 rows: editions «El Hobbit» and «La Comunidad del Anillo» → «Casa de
     ejemplo › Salón › Estantería del salón › Balda 1»; edition «Ficciones / El Aleph» →
     «Casa de ejemplo › Salón › Estantería del salón › Balda 2».
   - `Shelf__c`, 2 rows: «Balda 1» and «Balda 2» → «Casa de ejemplo › Salón › Estantería
     del salón».
   - `Bookcase__c`, 1 row: «Estantería del salón» → «Casa de ejemplo › Salón».
   - `Room__c`, 1 row: «Salón» → «Casa de ejemplo».

   Any other row count or value → STOP and report. Paste the four outputs at Gate B.

6. Gate B. No `On review` (owner): after Gate B approval, close the task (step 7 of
   CLAUDE.md § Phase 3).

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] Step 0: no `<Object>.Location_Path` compact layout existed in the org before.
- [ ] sf-admin assignment delivered exactly (four fields, four permission blocks in the
      stated positions); differences listed at Gate B.
- [ ] Four compact layouts `Location_Path` exist with fields `Name`, `Location_Path__c`
      and label «Ubicación».
- [ ] `Room__c`, `Bookcase__c`, `Shelf__c`, `Copy__c` objects carry
      `compactLayoutAssignment` `Location_Path`; `Room__c`, `Bookcase__c`, `Shelf__c` carry
      the `searchLayouts` block of step 3; `Copy__c` has no `searchLayouts`.
- [ ] Edition layout's copies related list = `NAME`, `Location_Path__c`.
- [ ] The four `All` list views have the columns of the step 5 table, in that order.
- [ ] No other file under `force-app/` changed (the FlexiPages and the record layouts of
      Room, Bookcase, Shelf and Copy are untouched).
- [ ] No file of this task appears in `npm run prettier:verify` warnings.
- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-tests.sh` green (Apex tests in the org, ≥ 90 % per class; no LWC
      change).
- [ ] Deployed to `biblioteca` with no errors.
- [ ] Step 6.4: the retrieve matches this task.
- [ ] Step 6.5: the four queries return exactly the expected values.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

**Owner verification:** none (owner: no manual tests in the org). The search-layout part is
recorded as NOT checked against the documentation and not seen in the browser.

## Out of scope for this task

- «Ubicación» on `House__c` or any other object; adding it to the body of any record page
  layout; removing or changing the parent lookups on the record layouts of Room, Bookcase,
  Shelf or Copy.
- `Edition_Record_Page`, `Book_Record_Page` or any FlexiPage; the `Shelf__c` layout's copies
  related list; any list view other than the four above; other columns.
- Search layouts on `Copy__c` or other objects.
- Apex, triggers, tests, LWC; `docs/` (task 05); `data/`, `scripts/`.
- Loading or cleaning sample data.
