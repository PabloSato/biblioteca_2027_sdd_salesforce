# Task 03 — Bookcase object, unique name per room, Habitación delete block

Branch: feat/location-hierarchy
Depends on: 02 (`Room__c`, `RoomTrigger`, `RoomTriggerTest`, `LocationHandler`)
Next: 04
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

Deliver `Bookcase__c` ("Estantería") end to end under `Room__c`: required Restrict lookup,
system-maintained `Unique_Key__c`, name unique inside its habitación (reusing
`LocationHandler`), the block on deleting a Habitación that has estanterías, tab, layouts
(with the «Estanterías» related list on Habitación) and `LibraryManager` access.

## Context (spec slice)

- Hierarchy Casa → Habitación → Estantería → Balda. `House__c`, `Room__c` and
  `LocationHandler` exist (tasks 01–02). `LocationHandler` has (do not change their
  behaviour or signatures):
  - `enforceUniqueNameInParent(List<SObject> newRecords, Map<Id, SObject> oldMap, Schema.SObjectField parentField, String duplicateMessage)`
    — trims Name; blank → «El nombre es obligatorio.» on Name; sets `Unique_Key__c` =
    18-char parent Id + `|` + lowercased trimmed name (always overwriting); rejects
    duplicates inside the parent (first wins in a batch) with `duplicateMessage` on Name.
  - `blockDeleteWithChildren(List<SObject> oldRecords, Schema.SObjectType childType, Schema.SObjectField childParentField, String message)`
    — record-level `addError(message)` on every old record with at least one child.
    If either seems to need a change for this object, stop and ask.
- `Bookcase__c`: label «Estantería», plural «Estanterías». Name field label «Nombre».
  Fields: only Name, the parent lookup and `Unique_Key__c`.
- Parent lookup (owner-approved): field `Room__c`, label «Habitación», relationship name
  `Bookcases`, relationship label «Estanterías». **Required**; delete constraint
  **Restrict**. Editable after creation (an estantería can be moved to another habitación).
- `Unique_Key__c`: label «Clave única», Text 100, Unique; parent Id (18 chars) + `|` +
  lowercased trimmed name; always computed by the system, any user value overwritten;
  not on any layout; read-only in `LibraryManager`.
- **Name required and trimmed** as on every location object: blank → «El nombre es
  obligatorio.» on Name, no uniqueness check; stored name trimmed.
- **Name unique inside the habitación:** same name in different habitaciones allowed; in
  the same one rejected with, on Name, «Ya existe una estantería con ese nombre en esta
  habitación.». Case and leading/trailing spaces ignored; inner spaces and **accents
  count**. On create, rename and move to another habitación; first wins within a load.
- **Delete constraint:** a Habitación with estanterías cannot be deleted (UI and
  API/data loads); the user sees exactly «No se puede borrar esta habitación porque tiene
  estanterías. Bórralas o muévelas a otra habitación antes de borrarla.», never the
  platform's message. A Habitación without estanterías deletes normally.
- Apex names (owner decision): trigger `BookcaseTrigger`; test `BookcaseTriggerTest`;
  `RoomTrigger` / `RoomTriggerTest` extended. No other classes.
- Org UI: tab icon `Custom57: Building Block`; Bookcase layout shows Name and Habitación;
  Habitación layout gets the related list «Estanterías» with the Name column.
- `LibraryManager`: Read, Create, Edit, Delete on `Bookcase__c`, no View All / Modify All;
  lookup readable and editable; `Unique_Key__c` readable only.
- Project rules: no `gender`; tests in bulk (200), ≥ 90 % per class; red → green.

## Work order

Metadata creation rule (owner decision, branch 001): `sf` generators where they run
non-interactively (apex class/trigger, tab — `--directory` ending in `/tabs`); object,
fields and layouts hand-written at their standard path and validated by deploy. Check
`force-app/` for an equivalent first; if one exists, stop and ask.

### 1. Object `Bookcase__c` and its fields

Copy the pattern of `force-app/main/default/objects/Room__c/` exactly, changing only:

- `Bookcase__c.object-meta.xml`: `label` «Estantería», `pluralLabel` «Estanterías»,
  `startsWith` Vowel.
- `fields/Room__c.field-meta.xml`: `referenceTo` `Room__c`, `label` «Habitación»,
  `relationshipName` `Bookcases`, `relationshipLabel` «Estanterías», `required` true,
  `deleteConstraint` Restrict.
- `fields/Unique_Key__c.field-meta.xml`: identical to `Room__c`'s (label «Clave única»,
  Text 100, unique, caseSensitive true, not required).

### 2. Trigger `BookcaseTrigger` (TDD: test first)

`sf apex generate trigger --name BookcaseTrigger --sobject Bookcase__c --event "before insert,before update" --output-dir force-app/main/default/triggers`.
Body: one call
`LocationHandler.enforceUniqueNameInParent(Trigger.new, Trigger.oldMap, Bookcase__c.Room__c, 'Ya existe una estantería con ese nombre en esta habitación.');`.
(`before delete` is added in task 04, not now.)

### 3. `RoomTrigger`: add `before delete`

Add `before delete` to `RoomTrigger`. On delete call
`LocationHandler.blockDeleteWithChildren(Trigger.old, Bookcase__c.SObjectType, Bookcase__c.Room__c, 'No se puede borrar esta habitación porque tiene estanterías. Bórralas o muévelas a otra habitación antes de borrarla.');`;
on insert/update keep the existing call unchanged.

### 4. Tests (written first, red → green)

Conventions of `RoomTriggerTest` (`@IsTest private with sharing`; exactly one error, exact
message, Name in error fields for save errors; `COUNT()` with `LIMIT 1000`).

`BookcaseTriggerTest` (new, `sf apex generate class`), setup: casa H, habitaciones R1 and
R2 in H:

- `keyHasParentIdAndLowercasedTrimmedName`: « Librería Grande » in R1 → Name «Librería
  Grande», key `String.valueOf(R1.Id) + '|librería grande'`.
- `duplicateInSameRoomShowsBookcaseMessage`: «Librería» in R1 → «LIBRERÍA» in R1 rejected
  with exactly «Ya existe una estantería con ese nombre en esta habitación.».
- `accentsCount`: «Librería» and «Libreria» both save in R1.
- `sameNameInDifferentRoomIsAllowed`: «Librería» in R1 and in R2 both save.
- `renameToSiblingNameIsRejected`: «Librería» and «Vitrina» in R1 → rename «Vitrina» to
  «librería» rejected with the Bookcase message.
- `moveToRoomWithSameNameIsRejected`: «Librería» in R1 and R2; move the R2 one to R1 →
  rejected; moving a «Vitrina» from R2 to R1 (no «Vitrina» there) saves and its key
  starts with `String.valueOf(R1.Id) + '|'`.
- `blankNameIsRejected`: `null` and `'   '` → «El nombre es obligatorio.».
- `bulkDistinctNamesSucceed`: 200 estanterías with distinct names in R1 → all saved.
- `bulkRejectsLaterDuplicateOnly`: 200 in R1, index 0 «Estantería 0» and index 199
  «ESTANTERÍA 0» → index 0 saved, index 199 rejected with the Bookcase message, 199 stored.

`RoomTriggerTest` (add; keep existing methods):

- `deleteRoomWithBookcasesIsBlocked`: habitación with one estantería → delete fails with
  exactly one error and exactly the Habitación delete message; both still exist.
- `deleteRoomWithoutBookcasesSucceeds`.
- `deleteSucceedsAfterMovingBookcases`: move the estantería to another habitación, then
  delete → succeeds.
- `bulkDeleteBlocksOnlyRoomsWithBookcases`: 200 habitaciones in one casa (distinct names),
  an estantería in each even index; delete all with `allOrNone` false → evens fail with the
  Habitación message, odds deleted (100 remain).

**If the delete tests show the platform's Restrict message instead of (or besides) the
Spanish one, STOP and report to the owner. Do not change `deleteConstraint` or work around
it.**

### 5. Layouts

- `layouts/Bookcase__c-Bookcase Layout.layout-meta.xml`: same as `Room__c-Room Layout`
  with `Name` (Required) and `Room__c` (Required). No `Unique_Key__c`, no related lists.
- `layouts/Room__c-Room Layout.layout-meta.xml`: add `relatedLists` with
  `<fields>NAME</fields>` and `<relatedList>Bookcase__c.Room__c</relatedList>`.

### 6. Tab

`sf schema generate tab --object Bookcase__c --directory force-app/main/default/tabs --icon 57`
(`Custom57: Building Block`). Check the motif in the file.

### 7. Permission set `LibraryManager`

- `objectPermissions` `Bookcase__c`: Read/Create/Edit/Delete `true`; View All / Modify All
  `false`.
- `fieldPermissions` `Bookcase__c.Unique_Key__c`: readable `true`, editable `false`.
- No `fieldPermissions` for `Bookcase__c.Room__c` (required field: the platform refuses
  field permissions on it; it is always readable and editable with object access). If the
  deploy behaves differently, stop and report.
- `tabSettings` `Bookcase__c` → `Visible`.
- Each type contiguous and alphabetical; `fieldPermissions` before `objectPermissions`.

### 8. Deploy

`sf project deploy start --source-dir force-app --target-org biblioteca` (owner approves).

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] Given « Librería Grande » in R1, then Name is trimmed and `Unique_Key__c` =
      `<18-char R1 Id>|librería grande`.
- [ ] Given «Librería» in R1, when a case variant is inserted in R1, a sibling is renamed
      to it or an estantería «Librería» is moved into R1, then it is rejected with exactly
      «Ya existe una estantería con ese nombre en esta habitación.» on Name.
- [ ] «Libreria» (no accent) saves next to «Librería»; the same name in R2 saves; moving
      to a habitación without that name saves and recomputes the key.
- [ ] Blank name → «El nombre es obligatorio.».
- [ ] Bulk 200: distinct names save; index 0 / 199 matching → first saved, later rejected.
- [ ] Given a habitación with estanterías, when deleted (single and bulk 200), then it
      fails with exactly one error, exactly «No se puede borrar esta habitación porque
      tiene estanterías. Bórralas o muévelas a otra habitación antes de borrarla.»; those
      without estanterías are deleted.
- [ ] All earlier tests (`HouseTriggerTest`, `RoomTriggerTest`, `LocationHandlerTest`)
      still pass; `LocationHandler` and `RecordNameUniqueness` unchanged.
- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-tests.sh` green (Apex tests in the org, ≥ 90 % per class; Jest if LWC).
- [ ] Deployed to `biblioteca` with no errors.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

**Owner verification (only if the behaviour can only be seen in the org or is configured by clicks):**

- [ ] App Launcher shows the «Estanterías» tab with the `Custom57: Building Block` icon.
- [ ] An Estantería record page shows «Nombre» and «Habitación» (required), and no «Clave
      única».
- [ ] A Habitación record page shows the related list «Estanterías» with the Name column.
- [ ] A duplicate estantería in the same habitación in the UI shows «Ya existe una
      estantería con ese nombre en esta habitación.» on Nombre.
- [ ] Deleting a habitación with estanterías in the UI shows the Spanish Habitación delete
      message, not the platform's.

<!-- If the owner-verification list is non-empty: after Gate B, set status.md to
     `On review` and STOP. Do NOT tick this task or advance the pointer until the owner
     confirms. "No, more X" reopens THIS task — never a new one. -->

## Out of scope for this task

- `Shelf__c` and the Estantería delete block (`BookcaseTrigger` gets `before delete` in
  task 04).
- Changes to `LocationHandler`'s behaviour or signatures, `RecordNameUniqueness`,
  `HouseTrigger`, or any branch-001 object.
- Text normalization; any other field; any custom app; `docs/behaviour/` (task 05).
