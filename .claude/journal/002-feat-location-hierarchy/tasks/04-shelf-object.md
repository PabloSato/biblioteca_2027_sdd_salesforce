# Task 04 — Shelf object, unique name per bookcase, Estantería delete block

Branch: feat/location-hierarchy
Depends on: 03 (`Bookcase__c`, `BookcaseTrigger`, `BookcaseTriggerTest`, `LocationHandler`)
Next: 05
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

Deliver `Shelf__c` ("Balda") end to end under `Bookcase__c`: required Restrict lookup,
system-maintained `Unique_Key__c`, name unique inside its estantería (reusing
`LocationHandler`), the block on deleting an Estantería that has baldas, tab, layouts
(with the «Baldas» related list on Estantería) and `LibraryManager` access.

## Context (spec slice)

- Hierarchy Casa → Habitación → Estantería → Balda. `House__c`, `Room__c`, `Bookcase__c`
  and `LocationHandler` exist (tasks 01–03). `LocationHandler` has (do not change their
  behaviour or signatures):
  - `enforceUniqueNameInParent(List<SObject> newRecords, Map<Id, SObject> oldMap, Schema.SObjectField parentField, String duplicateMessage)`
    — trims Name; blank → «El nombre es obligatorio.» on Name; sets `Unique_Key__c` =
    18-char parent Id + `|` + lowercased trimmed name (always overwriting); rejects
    duplicates inside the parent (first wins in a batch) with `duplicateMessage` on Name.
  - `blockDeleteWithChildren(List<SObject> oldRecords, Schema.SObjectType childType, Schema.SObjectField childParentField, String message)`
    — record-level `addError(message)` on every old record with at least one child.
    If either seems to need a change for this object, stop and ask.
- `Shelf__c`: label «Balda», plural «Baldas». Name field label «Nombre». Fields: only Name,
  the parent lookup and `Unique_Key__c`.
- Parent lookup (owner-approved): field `Bookcase__c`, label «Estantería», relationship
  name `Shelves`, relationship label «Baldas». **Required**; delete constraint
  **Restrict**. Editable after creation (a balda can be moved to another estantería).
- `Unique_Key__c`: label «Clave única», Text 100, Unique; parent Id (18 chars) + `|` +
  lowercased trimmed name; always computed by the system, any user value overwritten;
  not on any layout; read-only in `LibraryManager`.
- **Name required and trimmed:** blank → «El nombre es obligatorio.» on Name, no
  uniqueness check; stored name trimmed.
- **Name unique inside the estantería:** same name in different estanterías allowed; in
  the same one rejected with, on Name, «Ya existe una balda con ese nombre en esta
  estantería.». Case and leading/trailing spaces ignored; inner spaces and **accents
  count**. On create, rename and move to another estantería; first wins within a load.
- **Delete constraint:** an Estantería with baldas cannot be deleted (UI and API/data
  loads); the user sees exactly «No se puede borrar esta estantería porque tiene baldas.
  Bórralas o muévelas a otra estantería antes de borrarla.», never the platform's message.
  An Estantería without baldas deletes normally. **Balda has no children in this feature:
  it deletes normally** (no `before delete` on `ShelfTrigger`).
- Apex names (owner decision): trigger `ShelfTrigger`; test `ShelfTriggerTest`;
  `BookcaseTrigger` / `BookcaseTriggerTest` extended. No other classes.
- Org UI: tab icon `Custom13: Box`; Shelf layout shows Name and Estantería; Estantería
  layout gets the related list «Baldas» with the Name column.
- `LibraryManager`: Read, Create, Edit, Delete on `Shelf__c`, no View All / Modify All;
  lookup readable and editable; `Unique_Key__c` readable only.
- Out of this feature: the relationship Copia → Balda.
- Project rules: no `gender`; tests in bulk (200), ≥ 90 % per class; red → green.

## Work order

Metadata creation rule (owner decision, branch 001): `sf` generators where they run
non-interactively (apex class/trigger, tab — `--directory` ending in `/tabs`); object,
fields and layouts hand-written at their standard path and validated by deploy. Check
`force-app/` for an equivalent first; if one exists, stop and ask.

### 1. Object `Shelf__c` and its fields

Copy the pattern of `force-app/main/default/objects/Bookcase__c/` exactly, changing only:

- `Shelf__c.object-meta.xml`: `label` «Balda», `pluralLabel` «Baldas», `startsWith`
  Consonant.
- `fields/Bookcase__c.field-meta.xml`: `referenceTo` `Bookcase__c`, `label` «Estantería»,
  `relationshipName` `Shelves`, `relationshipLabel` «Baldas», `required` true,
  `deleteConstraint` Restrict.
- `fields/Unique_Key__c.field-meta.xml`: identical to `Bookcase__c`'s.

### 2. Trigger `ShelfTrigger` (TDD: test first)

`sf apex generate trigger --name ShelfTrigger --sobject Shelf__c --event "before insert,before update" --output-dir force-app/main/default/triggers`.
Body: one call
`LocationHandler.enforceUniqueNameInParent(Trigger.new, Trigger.oldMap, Shelf__c.Bookcase__c, 'Ya existe una balda con ese nombre en esta estantería.');`.
No `before delete`.

### 3. `BookcaseTrigger`: add `before delete`

Add `before delete` to `BookcaseTrigger`. On delete call
`LocationHandler.blockDeleteWithChildren(Trigger.old, Shelf__c.SObjectType, Shelf__c.Bookcase__c, 'No se puede borrar esta estantería porque tiene baldas. Bórralas o muévelas a otra estantería antes de borrarla.');`;
on insert/update keep the existing call unchanged.

### 4. Tests (written first, red → green)

Conventions of `BookcaseTriggerTest`.

`ShelfTriggerTest` (new, `sf apex generate class`), setup: casa H, habitación R in H,
estanterías B1 and B2 in R:

- `keyHasParentIdAndLowercasedTrimmedName`: « Balda Alta » in B1 → Name «Balda Alta», key
  `String.valueOf(B1.Id) + '|balda alta'`.
- `duplicateInSameBookcaseShowsShelfMessage`: «Balda 1» in B1 → «BALDA 1» in B1 rejected
  with exactly «Ya existe una balda con ese nombre en esta estantería.».
- `accentsCount`: «Balda Única» and «Balda Unica» both save in B1.
- `sameNameInDifferentBookcaseIsAllowed`: «Balda 1» in B1 and in B2 both save.
- `renameToSiblingNameIsRejected`: «Balda 1» and «Balda 2» in B1 → rename «Balda 2» to
  «balda 1» rejected with the Shelf message.
- `moveToBookcaseWithSameNameIsRejected`: «Balda 1» in B1 and B2; move the B2 one to B1 →
  rejected; moving a «Balda 3» from B2 to B1 saves and its key starts with
  `String.valueOf(B1.Id) + '|'`.
- `blankNameIsRejected`: `null` and `'   '` → «El nombre es obligatorio.».
- `bulkDistinctNamesSucceed`: 200 baldas with distinct names in B1 → all saved.
- `bulkRejectsLaterDuplicateOnly`: 200 in B1, index 0 «Balda 0» and index 199 «BALDA 0» →
  index 0 saved, index 199 rejected with the Shelf message, 199 stored.
- `deleteShelfSucceeds`: a balda deletes normally.

`BookcaseTriggerTest` (add; keep existing methods):

- `deleteBookcaseWithShelvesIsBlocked`: estantería with one balda → delete fails with
  exactly one error and exactly the Estantería delete message; both still exist.
- `deleteBookcaseWithoutShelvesSucceeds`.
- `deleteSucceedsAfterMovingShelves`: move the balda to another estantería, then delete →
  succeeds.
- `bulkDeleteBlocksOnlyBookcasesWithShelves`: 200 estanterías in one habitación (distinct
  names), a balda in each even index; delete all with `allOrNone` false → evens fail with
  the Estantería message, odds deleted (100 remain).

**If the delete tests show the platform's Restrict message instead of (or besides) the
Spanish one, STOP and report to the owner. Do not change `deleteConstraint` or work around
it.**

### 5. Layouts

- `layouts/Shelf__c-Shelf Layout.layout-meta.xml`: same as `Bookcase__c-Bookcase Layout`
  without related lists, with `Name` (Required) and `Bookcase__c` (Required). No
  `Unique_Key__c`.
- `layouts/Bookcase__c-Bookcase Layout.layout-meta.xml`: add `relatedLists` with
  `<fields>NAME</fields>` and `<relatedList>Shelf__c.Bookcase__c</relatedList>`.

### 6. Tab

`sf schema generate tab --object Shelf__c --directory force-app/main/default/tabs --icon 13`
(`Custom13: Box`). Check the motif in the file.

### 7. Permission set `LibraryManager`

- `objectPermissions` `Shelf__c`: Read/Create/Edit/Delete `true`; View All / Modify All
  `false`.
- `fieldPermissions` `Shelf__c.Unique_Key__c`: readable `true`, editable `false`.
- No `fieldPermissions` for `Shelf__c.Bookcase__c` (required field: the platform refuses
  field permissions on it; it is always readable and editable with object access). If the
  deploy behaves differently, stop and report.
- `tabSettings` `Shelf__c` → `Visible`.
- Each type contiguous and alphabetical; `fieldPermissions` before `objectPermissions`.

### 8. Deploy

`sf project deploy start --source-dir force-app --target-org biblioteca` (owner approves).

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] Given « Balda Alta » in B1, then Name is trimmed and `Unique_Key__c` =
      `<18-char B1 Id>|balda alta`.
- [ ] Given «Balda 1» in B1, when a case variant is inserted in B1, a sibling is renamed to
      it or a balda «Balda 1» is moved into B1, then it is rejected with exactly «Ya existe
      una balda con ese nombre en esta estantería.» on Name.
- [ ] «Balda Unica» saves next to «Balda Única»; the same name in B2 saves; moving to an
      estantería without that name saves and recomputes the key.
- [ ] Blank name → «El nombre es obligatorio.».
- [ ] Bulk 200: distinct names save; index 0 / 199 matching → first saved, later rejected.
- [ ] Given an estantería with baldas, when deleted (single and bulk 200), then it fails
      with exactly one error, exactly «No se puede borrar esta estantería porque tiene
      baldas. Bórralas o muévelas a otra estantería antes de borrarla.»; those without
      baldas are deleted. A balda deletes normally.
- [ ] All earlier tests still pass; `LocationHandler` and `RecordNameUniqueness` unchanged.
- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-tests.sh` green (Apex tests in the org, ≥ 90 % per class; Jest if LWC).
- [ ] Deployed to `biblioteca` with no errors.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

**Owner verification (only if the behaviour can only be seen in the org or is configured by clicks):**

- [ ] App Launcher shows the «Baldas» tab with the `Custom13: Box` icon.
- [ ] A Balda record page shows «Nombre» and «Estantería» (required), and no «Clave única».
- [ ] An Estantería record page shows the related list «Baldas» with the Name column.
- [ ] A duplicate balda in the same estantería in the UI shows «Ya existe una balda con ese
      nombre en esta estantería.» on Nombre.
- [ ] Deleting an estantería with baldas in the UI shows the Spanish Estantería delete
      message, not the platform's.

<!-- If the owner-verification list is non-empty: after Gate B, set status.md to
     `On review` and STOP. Do NOT tick this task or advance the pointer until the owner
     confirms. "No, more X" reopens THIS task — never a new one. -->

## Out of scope for this task

- Relationship Copia → Balda; any `before delete` on `ShelfTrigger`.
- Changes to `LocationHandler`'s behaviour or signatures, `RecordNameUniqueness`,
  `HouseTrigger`, `RoomTrigger`, or any branch-001 object.
- Text normalization; any other field; any custom app; `docs/behaviour/` (task 05).
