# Task 03 — Carril (`Book_List_Lane__c`) e hilo (`Book_List_Thread__c`): name unique in the list

Branch: feat/book-list
Depends on: 01 (`Book_List__c` and its layout), 02 (`Book_List_Phase__c`, related list «Fases» on the Lista layout)
Next: 04
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

Deliver `Book_List_Lane__c` («Carril») and `Book_List_Thread__c` («Hilo») end to end:
objects and fields, system-maintained `Unique_Key__c`, required and trimmed name unique in
its list (`BookListLaneTrigger` / `BookListThreadTrigger` → `LocationHandler`, unchanged,
tests first); tabs «Carriles» and «Hilos», layouts, related lists «Carriles» and «Hilos» on
the Lista and `LibraryManager` access.

## Context (spec slice)

- Feature goal: book lists (`Book_List__c`, «Lista») are ordered sequences of books with
  optional layers. A **lane** is a line running in parallel along the whole list; a
  **thread** is a theme crossing phases (e.g. «autoras» or «España»). No layer is
  mandatory. Books join lanes in task 04 and threads in task 06.
- Both objects: searchable and reportable; no activities, no history; sharing controlled by
  parent.

| Object                | Label / plural (= tab) | `Name`         |
| --------------------- | ---------------------- | -------------- |
| `Book_List_Lane__c`   | Carril / Carriles      | text, «Nombre» |
| `Book_List_Thread__c` | Hilo / Hilos           | text, «Nombre» |

Fields of **each** object:

| Field (label) | API name         | Type / rules                                                                                                               |
| ------------- | ---------------- | -------------------------------------------------------------------------------------------------------------------------- |
| Nombre        | `Name`           | Required, unique inside the list (see below).                                                                              |
| Lista         | `Book_List__c`   | Master-detail to `Book_List__c`, not reparentable. Relationship `Lanes` / «Carriles» (lane), `Threads` / «Hilos» (thread). |
| Descripción   | `Description__c` | Long text area, optional. Length 32768, 10 visible lines.                                                                  |
| Clave única   | `Unique_Key__c`  | Text(100), Unique, case-sensitive. List Id (18) `                                                                          | ` name lowercased and trimmed. System-filled on every save; manual/API values overwritten; Unique flag only a safety net. Empty if a part is missing. |

### Name (owner decision: like the locations)

- Leading/trailing spaces removed; blank → «El nombre es obligatorio.» on `Name`.
- Another record of the **same object and same list** with the same name → not saved, on
  `Name`: lane «Ya existe un carril con ese nombre en esta lista.», thread «Ya existe un
  hilo con ese nombre en esta lista.». Comparison ignores case and leading/trailing spaces;
  **accents and inner spaces count**. Different lists → may repeat. A phase, a lane and a
  thread of the same list **can** share a name (different objects).
- Same load with two equal names in the same list → the first is saved, the next rejected.
  Checked again on edit. The list cannot be changed after creation.

### Layouts, tabs, permissions (owner decision)

- Layout «Carril»: section «Información»: Nombre, Lista, Descripción. Layout «Hilo»: same
  three. No layout shows the key.
- Lista layout: related lists «Carriles» (column Nombre) and «Hilos» (column Nombre). Final
  order on the Lista (spec): Fases, Carriles, Libros, Hilos, Diálogos — «Libros» comes in
  task 04 between Carriles and Hilos, «Diálogos» in task 07.
- Tabs «Carriles» icon `Custom73: Highway Sign`; «Hilos» icon `Custom12: Circle`; both
  `Visible` in `LibraryManager`.
- `LibraryManager`: create, read, edit, delete on both objects, no view all / modify all.
  `Description__c` read and edit; `Unique_Key__c` read-only; `Name`, `Book_List__c` no
  field permission.

### Project rules that apply

- Apex names approved: triggers `BookListLaneTrigger`, `BookListThreadTrigger`; tests in
  `BookListLaneTriggerTest`, `BookListThreadTriggerTest`. `LocationHandler` reused
  **unchanged**. No new classes.
- API names English, labels Spanish; no `gender`. Messages custom, Spanish. Bulk tests
  (200), ≥ 90 % per class, red → green. Only `test-writer` writes tests.
- `sf-admin verdict (task 01): yes` in `.claude/status.md` → sf-admin writes objects and
  fields. Tabs: `sf schema generate tab`, `--directory` ending in `/tabs`; `tabSettings`
  with its tab. Retrieve-to-verify with `--target-metadata-dir <scratchpad>/<dir> --unzip`.
- Field permissions before the tests (avoids «fields being inaccessible»). Updates in
  tests: see `.claude/agents/test-writer.md` § Known platform traps (records with
  `Book_List__c` are updated as `new X(Id = …, <changed field>)`).
- `guard-bash.py` blocks shell commands mentioning a test class name. Gates exactly as
  `.claude/instructions/gates.md`.

## Work order

Neither object exists in `force-app/` today. If you find an equivalent, STOP and ask.

### 1. Objects and fields — sf-admin

Read `sf-admin verdict (task 01): …` in `.claude/status.md`. `yes` → invoke the Agent tool
with `subagent_type: sf-admin` and exactly the assignment below (verbatim). Other value or
missing → STOP and ask. Compare every file element by element; list differences at Gate B;
wrong or missing → STOP and report.

> Create two custom objects with three custom fields each. Nothing else: no validation
> rules, no other objects, layouts, tabs or permission sets.
>
> A. `force-app/main/default/objects/Book_List_Lane__c/`:
>
> 1. `Book_List_Lane__c.object-meta.xml`: same elements and values as
>    `force-app/main/default/objects/Book_List_Phase__c/Book_List_Phase__c.object-meta.xml`,
>    except `label` «Carril» and `pluralLabel` «Carriles». Do NOT add `gender`.
> 2. `fields/Book_List__c.field-meta.xml`: same as
>    `objects/Book_List_Phase__c/fields/Book_List__c.field-meta.xml`, except
>    `relationshipLabel` «Carriles», `relationshipName` `Lanes`.
> 3. `fields/Description__c.field-meta.xml`: identical to
>    `objects/Book_List_Phase__c/fields/Description__c.field-meta.xml`.
> 4. `fields/Unique_Key__c.field-meta.xml`: identical to
>    `objects/Book_List_Phase__c/fields/Unique_Key__c.field-meta.xml`.
>
> B. `force-app/main/default/objects/Book_List_Thread__c/`: the same four files, except
> `label` «Hilo», `pluralLabel` «Hilos», and in `Book_List__c` `relationshipLabel`
> «Hilos», `relationshipName` `Threads`.
>
> Use the XML element order of the existing files. Report the files you created.

### 2. Permission set `LibraryManager` (before the tests)

ASCII order (`Book_List_Lane__c` < `Book_List_Phase__c` < `Book_List_Thread__c` <
`Book_List__c`); do not touch existing entries; same element order as existing entries.

- `fieldPermissions`:
  - `Book_List_Lane__c.Description__c` (editable `true`, readable `true`) and
    `Book_List_Lane__c.Unique_Key__c` (editable `false`, readable `true`): after
    `Book_Edition__c.Unique_Key__c`, before `Book_List_Phase__c.Description__c`.
  - `Book_List_Thread__c.Description__c` (editable `true`, readable `true`) and
    `Book_List_Thread__c.Unique_Key__c` (editable `false`, readable `true`): after
    `Book_List_Phase__c.Unique_Key__c`, before `Book_List__c.Description__c`.
- `objectPermissions` (allowCreate, allowDelete, allowEdit, allowRead `true`;
  modifyAllRecords, viewAllRecords `false`): `Book_List_Lane__c` after `Book_Edition__c`,
  before `Book_List_Phase__c`; `Book_List_Thread__c` after `Book_List_Phase__c`, before
  `Book_List__c`.
- No `tabSettings` yet (step 5).

### 3. Tests first — `test-writer`

No stub needed (DML only). Invoke `@agent-test-writer` (Agent tool,
`subagent_type: test-writer`) with this task file path. It creates
`BookListLaneTriggerTest` and `BookListThreadTriggerTest` (+ `-meta.xml`) and returns the
red. STOP and report (do not fix, do not ask for changes, do not change permissions) if: it
stops; red is missing; any failure is not an assertion failure; a test does not match the
expected-red table; or any test of another class fails.

Contract (conventions of the existing `RoomTriggerTest`: `Database.SaveResult` with
`allOrNone` false; on rejection exactly one error, `FIELD_CUSTOM_VALIDATION_EXCEPTION`,
fields contain `Name`, exact message; re-query stored values). A list needs only `Name`.

In **each** class (lane: message «Ya existe un carril con ese nombre en esta lista.»;
thread: «Ya existe un hilo con ese nombre en esta lista.»), the same tests:

- `nameIsTrimmed`: « Autoras » → stored «Autoras».
- `blankNameIsRejected`: `Name` null, `''`, `'   '` → each «El nombre es obligatorio.» on
  `Name`.
- `duplicateNameInListIsRejected`: «España» in L; insert «ESPAÑA» in L → rejected with the
  object's message (not `DUPLICATE_VALUE`).
- `accentsCount`: «Iniciación» in L; insert «Iniciacion» in L → saved.
- `innerSpacesCount`: «Línea uno» in L; insert «Línea uno» (two inner spaces) in L →
  saved.
- `sameNameInOtherListIsAllowed`: «Autoras» in L1 and L2 → both saved.
- `renameToExistingNameIsRejected`: «Uno» and «Dos» in L; update «Dos» to «UNO» → rejected
  with the message; still «Dos».
- `uniqueKeyIsListPipeLowerName`: « Mujeres Autoras » in L → `Unique_Key__c` = L's 18-char
  Id + `|mujeres autoras`.
- `manualKeyIsOverwritten`: insert with `Unique_Key__c = 'manual'` → computed; update only
  `Unique_Key__c = 'otro'` → still computed.
- `listCannotBeChanged`: record in L1; update `Book_List__c` to L2 → not saved (no message
  assertion); still L1. (Known: assigning a non-reparentable master-detail on a record with
  Id may throw `SObjectException` «Field is not writeable» before any DML; either that
  exception or a failed save counts as «not saved».)
- `deletingListDeletesRecords`: L with 2 records; delete L → 0 left.
- `bulkDistinctSave`: 200 records in one list, distinct names → 200 saved.
- `bulkRejectsLaterDuplicateOnly`: 200 in one list, distinct except index 199 equals index
  0's name in upper case → indexes 0–198 saved, index 199 rejected with the message, 199
  stored (the first is saved, the later duplicate is rejected).

Only in `BookListThreadTriggerTest`:

- `phaseLaneAndThreadCanShareName`: in L, a phase «Comienzo» (order 1), a lane «Comienzo»
  and a thread «Comienzo» → all three saved.

**Expected red** (without the two triggers), the same for each class:

| Test                             | At red           | Why                                                                 |
| -------------------------------- | ---------------- | ------------------------------------------------------------------- |
| `nameIsTrimmed`                  | expected to pass | the platform trims `Name` on DML (known case)                       |
| `blankNameIsRejected`            | red on assertion | the platform saves a blank `Name` via API                           |
| `duplicateNameInListIsRejected`  | red on assertion | no uniqueness in the platform                                       |
| `accentsCount`                   | expected to pass | different names are saved                                           |
| `innerSpacesCount`               | expected to pass | different names are saved                                           |
| `sameNameInOtherListIsAllowed`   | expected to pass | no uniqueness at all                                                |
| `renameToExistingNameIsRejected` | red on assertion | no uniqueness                                                       |
| `uniqueKeyIsListPipeLowerName`   | red on assertion | nothing fills the key                                               |
| `manualKeyIsOverwritten`         | red on assertion | the manual value is stored as typed                                 |
| `listCannotBeChanged`            | expected to pass | master-detail not reparentable                                      |
| `deletingListDeletesRecords`     | expected to pass | master-detail cascade                                               |
| `bulkDistinctSave`               | expected to pass | plain insert                                                        |
| `bulkRejectsLaterDuplicateOnly`  | red on assertion | no uniqueness                                                       |
| `phaseLaneAndThreadCanShareName` | expected to pass | different objects; the phase trigger (task 02) only compares phases |

### 4. Triggers

- `sf apex generate trigger --name BookListLaneTrigger --sobject Book_List_Lane__c --event "before insert,before update" --output-dir force-app/main/default/triggers`.
  Body: one call
  `LocationHandler.enforceUniqueNameInParent(Trigger.new, Trigger.oldMap, Book_List_Lane__c.Book_List__c, 'Ya existe un carril con ese nombre en esta lista.');`.
  No `before delete` here (the «lane with books» block comes in task 04).
- `sf apex generate trigger --name BookListThreadTrigger --sobject Book_List_Thread__c --event "before insert,before update" --output-dir force-app/main/default/triggers`.
  Body: one call
  `LocationHandler.enforceUniqueNameInParent(Trigger.new, Trigger.oldMap, Book_List_Thread__c.Book_List__c, 'Ya existe un hilo con ese nombre en esta lista.');`.
  No `before delete` (deleting a thread deletes its thread items; nothing blocks it).

### 5. Tabs and `tabSettings`

- `sf schema generate tab --object Book_List_Lane__c --icon 73 --directory force-app/main/default/tabs`
  → `motif` `Custom73: Highway Sign`.
- `sf schema generate tab --object Book_List_Thread__c --icon 12 --directory force-app/main/default/tabs`
  → `motif` `Custom12: Circle`.
- Both must have `customObject` true; other shape than `Copy__c.tab-meta.xml` → STOP.
- `LibraryManager` `tabSettings` (`Visible`): `Book_List_Lane__c` after `Author__c`, before
  `Book_List_Phase__c`; `Book_List_Thread__c` after `Book_List_Phase__c`, before
  `Book_List__c`.

### 6. Layouts

- New `Book_List_Lane__c-Book List Lane Layout.layout-meta.xml` and
  `Book_List_Thread__c-Book List Thread Layout.layout-meta.xml` in
  `force-app/main/default/layouts/`: same structure as
  `Book_List_Phase__c-Book List Phase Layout.layout-meta.xml`, `layoutItems` in order:
  `Name` Required, `Book_List__c` Required, `Description__c` Edit. No related lists.
- `Book_List__c-Book List Layout.layout-meta.xml`: after the existing
  `Book_List_Phase__c.Book_List__c` related list (unchanged), add in this order:
  1. `relatedLists`: `<fields>NAME</fields>`,
     `<relatedList>Book_List_Lane__c.Book_List__c</relatedList>`;
  2. `relatedLists`: `<fields>NAME</fields>`,
     `<relatedList>Book_List_Thread__c.Book_List__c</relatedList>`.
- No `sortField`, `sortOrder` or `excludeButtons`. Nothing else changes.

### 7. Gates and deploy

`scripts/gates/run-lint.sh`, `scripts/gates/run-tests.sh`, then
`sf project deploy start --source-dir force-app --target-org biblioteca` (owner approves).

### 8. UI confirmation by metadata

`sf project retrieve start --metadata "Layout:Book_List_Lane__c-Book List Lane Layout" --metadata "Layout:Book_List_Thread__c-Book List Thread Layout" --metadata "Layout:Book_List__c-Book List Layout" --metadata CustomTab:Book_List_Lane__c --metadata CustomTab:Book_List_Thread__c --target-org biblioteca --target-metadata-dir <scratch>/007-03-ui-check --unzip`
(`<scratch>` = session scratchpad, absolute path). Check step 6 items and order, the Lista
related lists in order Fases, Carriles, Hilos, and both tab motifs. Any difference → STOP.

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] sf-admin assignment delivered exactly; differences listed at Gate B.
- [ ] Given lane (thread) «España» in L, when another «españa» is created in L or one is
      renamed to it (single or later in a 200 batch), then rejected with exactly one error
      «Ya existe un carril con ese nombre en esta lista.» («Ya existe un hilo con ese nombre
      en esta lista.») on `Name`; accents and inner spaces count; other lists free.
- [ ] A phase, a lane and a thread of the same list can share a name.
- [ ] `Unique_Key__c` = list Id|lowercased trimmed name, manual values overwritten.
- [ ] `LocationHandler` unchanged.
- [ ] Permission set, tabs and layout diffs match steps 2, 5 and 6; retrieve check matches.
- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-tests.sh` green (Apex tests in the org, ≥ 90 % per class; Jest if LWC).
- [ ] Deployed to `biblioteca` with no errors.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

**Owner verification (only if the behaviour can only be seen in the org or is configured by clicks):**

- None: the owner accepts the visual part of this branch with the error-free deploy.

## Out of scope for this task

- Books in the list, the «lane with books» delete block (task 04); thread items (task 06).
- Any change to `LocationHandler` or to phases.
- Restore from the recycle bin and `docs/behaviour/` (task 08). Manual test records.
