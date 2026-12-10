# Task 02 — Room object, unique name per house, Casa delete block

Branch: feat/location-hierarchy
Depends on: 01 (`House__c`, `HouseTrigger`, `HouseTriggerTest`)
Next: 03
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

Deliver `Room__c` ("Habitación") end to end under `House__c`: required Restrict lookup,
system-maintained `Unique_Key__c`, name unique inside its casa, the shared handler
`LocationHandler`, the block on deleting a Casa that has habitaciones, tab, layouts (with
the «Habitaciones» related list on Casa) and `LibraryManager` access.

## Context (spec slice)

- Hierarchy Casa → Habitación → Estantería → Balda. `House__c` («Casa») exists (task 01)
  with `HouseTrigger` (before insert/update → `RecordNameUniqueness`). Estantería and Balda
  arrive in tasks 03–04 — not now.
- `Room__c`: label «Habitación», plural «Habitaciones». Name field label «Nombre». Fields:
  only the standard Name, the lookup to the parent and `Unique_Key__c`.
- Parent lookup (owner-approved): field `House__c`, label «Casa», relationship name
  `Rooms`, relationship label «Habitaciones». **Required**; delete constraint **Restrict**
  ("no permitir borrado"). Editable after creation (a habitación can be moved to another
  casa).
- `Unique_Key__c` on `Room__c`: label «Clave única», Text length 100, Unique. Value: parent
  Id (the **18-character** Id) + `|` + the name in lowercase with leading/trailing spaces
  removed. Example: `a0B5g00000AbCdEFGH|salón`. Always computed by the system on create
  and recomputed when the name or the parent changes; the user never sets it — any value
  typed or loaded by the user is overwritten. Not on any page layout; readable, not
  editable, in `LibraryManager`. The Unique attribute stays as a safety net.
- **Name required and trimmed:** on create and edit, from the UI or API/data loads, the
  stored `Name` has its leading and trailing spaces removed. If the name is blank (empty or
  only spaces), saving is rejected with «El nombre es obligatorio.» on the Name field. A
  record rejected for blank name gets no uniqueness check.
- **Name unique inside the parent:** two habitaciones with the same name in **different**
  casas: allowed. In the **same** casa: rejected with, on the Name field, «Ya existe una
  habitación con ese nombre en esta casa.» — never the platform's "duplicate value found …"
  message. Same name = case ignored, leading/trailing spaces ignored, inner spaces count as
  typed («Sala de estar» with two spaces ≠ «Sala de estar»), **accents count** («Salón» ≠
  «Salon», both allowed in the same casa). Applies on create, on rename and on move to
  another casa (re-checked against the siblings in the new casa). Within one load: if two
  records share the key, the first is saved and the next is rejected; same name under
  different casas are all saved.
- Known, accepted difference (to be documented in task 05): Casa ignores accents
  (`RecordNameUniqueness`), the children do not.
- **Delete constraint:** a Casa with habitaciones cannot be deleted, from the UI and from
  API/data loads; the user sees, never the platform's technical message: «No se puede
  borrar esta casa porque tiene habitaciones. Bórralas o muévelas a otra casa antes de
  borrarla.» A Casa with no habitaciones deletes normally. Which message wins when both
  Restrict and the custom message act at once is not yet verified on the platform: it is a
  checkable criterion of this task (see Definition of done).
- Apex names (owner decision; no other classes without asking): trigger `RoomTrigger`;
  shared handler `LocationHandler` (computes `Unique_Key__c`, rejects duplicates inside the
  parent, blocks delete of containers with children — one class for all three children
  because future text normalization must live in one place and run before the key is
  computed); tests `LocationHandlerTest`, `RoomTriggerTest`, and `HouseTriggerTest`
  (existing).
- Org UI: tab with icon `Custom33: Desk`; Room layout shows Name and the lookup Casa;
  Casa layout gets the related list «Habitaciones» with the Name column.
- `LibraryManager`: Read, Create, Edit, Delete on `Room__c`; no View All / Modify All;
  parent lookup readable and editable; `Unique_Key__c` readable only.
- Project rules: no `gender` on custom objects (org `en_US`); Apex `inherited sharing` for
  shared utilities, queries with `WHERE`, `WITH USER_MODE` / `AccessLevel.USER_MODE`; tests
  in bulk (200), ≥ 90 % per class; red → green.

## Work order

### Metadata creation rule (owner decision, branch 001)

Use an `sf` generator wherever one runs without interactive prompts
(`sf apex generate class`, `sf apex generate trigger`, `sf schema generate tab`; the tab
`--directory` must end in `/tabs`). Custom object, fields and layouts: write the file by
hand at its standard path and name and validate with a deploy. Edit the existing
`LibraryManager` permission set. Check `force-app/` for an equivalent before creating; if
one exists, stop and ask.

### 1. Object `Room__c` and its fields

- `objects/Room__c/Room__c.object-meta.xml`: same settings as `House__c` except `label`
  «Habitación», `pluralLabel` «Habitaciones», `startsWith` Consonant. No `gender`.
- `objects/Room__c/fields/House__c.field-meta.xml`: `type` Lookup, `referenceTo`
  `House__c`, `label` «Casa», `relationshipName` `Rooms`, `relationshipLabel`
  «Habitaciones», `required` true, `deleteConstraint` Restrict.
- `objects/Room__c/fields/Unique_Key__c.field-meta.xml`: `type` Text, `label` «Clave
  única», `length` 100, `unique` true, `caseSensitive` true (the key is already lowercased
  by Apex, so the index must not fold anything else — e.g. accents), `externalId` false,
  `required` false.

### 2. `LocationHandler` (TDD: `LocationHandlerTest` first)

`sf apex generate class --name LocationHandler --output-dir force-app/main/default/classes`;
`public inherited sharing class LocationHandler` with exactly these two public static
methods (tasks 03 and 04 call them with other objects):

```apex
public static void enforceUniqueNameInParent(
  List<SObject> newRecords,        // Trigger.new (before insert / before update)
  Map<Id, SObject> oldMap,         // Trigger.oldMap (null on insert)
  Schema.SObjectField parentField, // e.g. Room__c.House__c
  String duplicateMessage
)
public static void blockDeleteWithChildren(
  List<SObject> oldRecords,             // Trigger.old (before delete)
  Schema.SObjectType childType,         // e.g. Room__c.SObjectType
  Schema.SObjectField childParentField, // e.g. Room__c.House__c
  String message
)
```

`enforceUniqueNameInParent`, for each record:

1. Trim `Name` (store it trimmed). If blank → `addError` on `Name` with «El nombre es
   obligatorio.» and skip the rest for that record.
2. If the parent field is empty → skip the rest (the platform's required-field check
   rejects the record; no custom message for this case).
3. Set `Unique_Key__c` = `String.valueOf(parentId)` (18 chars) + `|` +
   `name.toLowerCase()` — always, overwriting whatever the user sent.
4. The record is checked for duplicates if it is an insert or its new key differs from the
   old record's `Unique_Key__c`.

Then, among the checked records: within the batch, the first record with a key wins and
each later one gets `addError` on `Name` with `duplicateMessage`; against the database,
**one** query on the same object for `Unique_Key__c IN :keys AND Id NOT IN :<Ids of the
checked records>` with user-mode access, and each match gets `addError` on `Name` with
`duplicateMessage`. No query when nothing is checked. No query or DML inside loops.

`blockDeleteWithChildren`: **one** user-mode query on `childType` where
`childParentField IN :<Ids of oldRecords>`; every old record that has at least one child
gets `addError(message)` (record-level, no field). Records without children are untouched.

### 3. Trigger `RoomTrigger`

`sf apex generate trigger --name RoomTrigger --sobject Room__c --event "before insert,before update" --output-dir force-app/main/default/triggers`.
Body: one call
`LocationHandler.enforceUniqueNameInParent(Trigger.new, Trigger.oldMap, Room__c.House__c, 'Ya existe una habitación con ese nombre en esta casa.');`.
(`before delete` is added in task 03, not now.)

### 4. `HouseTrigger`: add `before delete`

Add the `before delete` event to `force-app/main/default/triggers/HouseTrigger.trigger`.
On delete call
`LocationHandler.blockDeleteWithChildren(Trigger.old, Room__c.SObjectType, Room__c.House__c, 'No se puede borrar esta casa porque tiene habitaciones. Bórralas o muévelas a otra casa antes de borrarla.');`;
on insert/update keep the existing `RecordNameUniqueness.enforce(...)` call unchanged.

### 5. Tests (written first, red → green)

All `@IsTest private with sharing`, conventions of `UniverseTriggerTest`
(`Database.SaveResult` / `Database.DeleteResult`; on rejection assert exactly one error and
the exact message; for save errors also that the error fields contain `Name`; `COUNT()`
with `LIMIT 1000`). Create test classes with `sf apex generate class`.

`LocationHandlerTest` (generic handler behaviour, exercised with `Room__c` under
`House__c`):

- `keyHasParentIdAndLowercasedTrimmedName`: room « Salón » in casa H → stored `Name`
  «Salón», `Unique_Key__c` = `String.valueOf(H.Id) + '|salón'`, and the part before `|`
  has 18 characters.
- `userValueIsOverwrittenOnInsert`: insert with `Unique_Key__c = 'basura'` → stored value
  is the computed key.
- `userValueIsOverwrittenOnUpdate`: update only `Unique_Key__c = 'basura'` → stored value
  is still the computed key.
- `caseAndOuterSpacesAreIgnored`: «Salón» in H → «SALÓN» and « salón » in H rejected with
  the Room duplicate message.
- `accentsCount`: «Salón» and «Salon» both save in H.
- `innerSpacesCount`: «Sala de estar» in H → «Sala de estar» (two spaces) saves in H.
- `sameNameInDifferentParentIsAllowed`: «Salón» in H1 and «Salón» in H2 both save.
- `renameToSiblingNameIsRejected`: «Salón» and «Cocina» in H → renaming «Cocina» to
  «salón» rejected.
- `renameChangingOnlyCaseOfItselfIsAllowed`: «Salón» in H renamed to «SALÓN» saves; key
  unchanged.
- `renameRecomputesKey`: «Salón» renamed «Despacho» → key ends in `|despacho`.
- `moveToParentWithSameNameIsRejected`: «Salón» in H1 and «Salón» in H2; change the H2
  room's `House__c` to H1 → rejected; it stays in H2.
- `moveToParentWithoutSameNameSucceeds`: «Salón» in H1 moved to empty H2 → saves, key
  starts with `String.valueOf(H2.Id) + '|'`.
- `blankNameGetsOnlyRequiredError`: `'   '` in H → exactly one error, «El nombre es
  obligatorio.».
- `missingParentIsRejected`: room «Salón» without `House__c` → not saved (no assertion on
  the message).
- `bulkSameNameUnderDifferentParentsAllSave`: 200 casas, one room «Salón» in each, one
  insert → 200 saved.

`RoomTriggerTest` (Room wiring):

- `duplicateInSameHouseShowsRoomMessage`: «Salón» in H → second «Salón» in H rejected with
  exactly «Ya existe una habitación con ese nombre en esta casa.» on `Name`.
- `blankNameIsRejected`: `null` and `'   '` → «El nombre es obligatorio.».
- `bulkDistinctNamesSucceed`: 200 rooms with distinct names in one casa → all saved.
- `bulkRejectsLaterDuplicateOnly`: 200 rooms in one casa where index 0 and index 199
  match («Habitación 0» / «HABITACIÓN 0») → index 0 saved, index 199 rejected with the
  Room message, 199 stored.

`HouseTriggerTest` (add; keep existing methods):

- `deleteHouseWithRoomsIsBlocked`: casa with one room → delete fails with exactly one
  error and exactly the Casa delete message; casa and room still exist.
- `deleteHouseWithoutRoomsSucceeds`.
- `deleteSucceedsAfterRemovingRooms`: delete the room, then the casa → succeeds.
- `deleteSucceedsAfterMovingRooms`: move the room to another casa, then delete the first
  casa → succeeds.
- `bulkDeleteBlocksOnlyHousesWithRooms`: 200 casas, a room in each even index; one delete
  with `allOrNone` false → every even index fails with the Casa message, every odd index
  is deleted (100 remain).

**If the delete tests show the platform's Restrict message instead of (or besides) the
Spanish one, STOP and report it to the owner. Do not change `deleteConstraint` or work
around it.**

### 6. Layouts

- `layouts/Room__c-Room Layout.layout-meta.xml`: same structure as
  `House__c-House Layout.layout-meta.xml`; section «Información» with `Name` (Required)
  and `House__c` (Required). No `Unique_Key__c`. No related lists.
- `layouts/House__c-House Layout.layout-meta.xml`: add `relatedLists` with
  `<fields>NAME</fields>` and `<relatedList>Room__c.House__c</relatedList>`.

### 7. Tab

`sf schema generate tab --object Room__c --directory force-app/main/default/tabs --icon 33`
(`Custom33: Desk`). Check the file has `<motif>Custom33: Desk</motif>`.

### 8. Permission set `LibraryManager`

- `objectPermissions` `Room__c`: allowRead, allowCreate, allowEdit, allowDelete `true`;
  viewAllRecords, modifyAllRecords `false`.
- `fieldPermissions` `Room__c.Unique_Key__c`: readable `true`, editable `false`.
- **No** `fieldPermissions` entry for `Room__c.House__c`: it is a required field, and the
  platform refuses field permissions on required fields (they are always readable and
  editable for anyone with access to the object — which satisfies "readable and
  editable"). If the deploy behaves differently, stop and report.
- `tabSettings` `Room__c` → `Visible`.
- `fieldPermissions` go before `objectPermissions`; each type contiguous and in
  alphabetical order. Do not touch existing entries.

### 9. Deploy

`sf project deploy start --source-dir force-app --target-org biblioteca` (owner approves).

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] Given a room « Salón » in casa H, then `Name` = «Salón» and `Unique_Key__c` =
      `<18-char H Id>|salón`; a user-sent value is overwritten on insert and on update.
- [ ] Given «Salón» in H, when «SALÓN» / « salón » is inserted in H or a sibling is renamed
      to it or a room «Salón» is moved into H, then it is rejected with exactly «Ya existe
      una habitación con ese nombre en esta casa.» on `Name`.
- [ ] «Salon» and «Sala de estar» (two spaces) save next to «Salón» / «Sala de estar»;
      the same name in another casa saves; moving to a casa without that name saves and
      recomputes the key.
- [ ] Blank name → only «El nombre es obligatorio.»; missing casa → not saved.
- [ ] Bulk: 200 distinct names save; index 0 / 199 matching → first saved, later rejected;
      200 «Salón» under 200 casas all save.
- [ ] Given a casa with habitaciones, when it is deleted (single and bulk 200), then it
      fails with exactly one error whose message is exactly «No se puede borrar esta casa
      porque tiene habitaciones. Bórralas o muévelas a otra casa antes de borrarla.»;
      casas without habitaciones are deleted. (This is the check that the Spanish text,
      not the Restrict message, reaches the user via API.)
- [ ] `HouseTriggerTest` methods from task 01 still pass; `RecordNameUniqueness` unchanged.
- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-tests.sh` green (Apex tests in the org, ≥ 90 % per class; Jest if LWC).
- [ ] Deployed to `biblioteca` with no errors.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

**Owner verification (only if the behaviour can only be seen in the org or is configured by clicks):**

- [ ] App Launcher shows the «Habitaciones» tab with the `Custom33: Desk` icon.
- [ ] A Habitación record page shows «Nombre» and «Casa» (required), and no «Clave única».
- [ ] A Casa record page shows the related list «Habitaciones» with the Name column.
- [ ] Creating a second habitación with the same name in the same casa in the UI shows «Ya
      existe una habitación con ese nombre en esta casa.» on Nombre; in another casa it
      saves.
- [ ] Deleting a casa that has habitaciones in the UI shows the Spanish Casa delete
      message, not the platform's message.

<!-- If the owner-verification list is non-empty: after Gate B, set status.md to
     `On review` and STOP. Do NOT tick this task or advance the pointer until the owner
     confirms. "No, more X" reopens THIS task — never a new one. -->

## Out of scope for this task

- `Bookcase__c`, `Shelf__c`, their triggers/tests, and the Habitación delete block
  (`RoomTrigger` gets `before delete` in task 03).
- Text normalization of names; custom message for a missing parent.
- Any change to `RecordNameUniqueness`, `Saga__c`, `Universe__c`, `Collection__c`.
- Any other field on `Room__c`; any custom app; `docs/behaviour/` (task 05).
