# Task 04 — Saga object linked to Universe, with delete protection

Branch: feat/catalog-base-objects
Depends on: 02, 03 (reuses `RecordNameUniqueness`, `Universe__c`, `UniverseTrigger`, `LibraryManager`)
Next: none
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

Deliver `Saga__c` ("Saga") end to end: object with a required, unique name, an optional
lookup `Universe__c` to Universe, the "Sagas" related list on Universe, the block on
deleting a Universe that still has Sagas (custom Spanish message), the Saga tab and
layout, and Saga access in `LibraryManager`.

## Context (spec slice)

- Labels: singular "Saga", plural "Sagas" (no `gender`: org is `en_US`, owner decision task 02); Name field label "Nombre".
- Saga has its name plus the field `Universe__c` — no other custom fields.
- Name: standard record name, free text up to 80 characters; required; unique among
  **Sagas** only (a Saga may share a name with a Collection or a Universe). Comparison
  ignores case, accents (`ñ` NOT folded, `ç` folded to `c` — exactly as implemented in
  `RecordNameUniqueness`) and leading/trailing spaces; inner spaces count. Stored trimmed,
  otherwise as typed. Checked on create and rename, UI and data loads/API; in one load
  with two matching names the first is saved, the later rejected.
- Error message on the Name field: **"Ya existe una saga con ese nombre."**
- `Saga__c.Universe__c`: label "Universo", lookup to `Universe__c`, **optional** (a Saga
  may have no Universe).
- On a Universe record, its Sagas appear in a related list labelled "Sagas"
  (relationship name `Sagas`).
- Deleting a Universe that has at least one Saga is blocked, from the UI and from data
  loads/API, with this exact custom message (NOT Salesforce's standard technical message,
  no count of sagas):
  **"No se puede borrar este universo porque tiene sagas asociadas. Quítale las sagas o asígnalas a otro universo antes de borrarlo."**
- Deleting a Universe with no Sagas is allowed.
- Tab "Sagas" reachable from the App Launcher; no custom app. Tab icon: a chain-links icon
  from Salesforce's standard custom-tab icon set (owner-verified).
- Layouts: Saga shows "Nombre" and "Universo"; Universe shows the "Sagas" related list.
- `LibraryManager` ("Gestor de Biblioteca", already assigned to the owner) must also grant
  read, create, edit and delete on `Saga__c`, read/edit on `Saga__c.Universe__c`, and
  visibility of the Saga tab.

## Work order

### Metadata creation rule (owner decision, Phase 2)

Use an `sf` generator wherever one runs without interactive prompts
(`sf apex generate class`, `sf apex generate trigger`, `sf schema generate tab`). For
metadata with no non-interactive generator (custom object, custom field, layout), write
the file by hand at its standard path and name, and validate it with a deploy. Edit
existing files (`UniverseTrigger`, Universe layout, `LibraryManager`) rather than creating
new ones. Check `force-app/` for an equivalent before creating; if one exists, stop and ask.

### 1. Object `Saga__c`

`force-app/main/default/objects/Saga__c/Saga__c.object-meta.xml`: `label` "Saga",
`pluralLabel` "Sagas", NO `gender` (deploy fails in `en_US`; owner decision), `startsWith` Consonant, `nameField` Text
labelled "Nombre"; all other settings identical to `Collection__c` in force-app
(deploymentStatus Deployed, sharingModel ReadWrite, visibility Public, enableSearch true,
enableReports true, enableActivities false, enableHistory false, enableFeeds false,
enableBulkApi true, enableSharing true, enableStreamingApi true).

### 2. Field `Saga__c.Universe__c`

`force-app/main/default/objects/Saga__c/fields/Universe__c.field-meta.xml`: `type`
Lookup, `label` "Universo", `referenceTo` Universe__c, `relationshipName` Sagas,
`relationshipLabel` "Sagas", `required` false, `deleteConstraint` **SetNull** (so the
platform's own restrict message never appears; the block is done by the trigger below),
no description, no lookup filter.

### 3. Trigger `SagaTrigger` (TDD: test first)

`sf apex generate trigger --name SagaTrigger --sobject Saga__c --event "before insert,before update" --output-dir force-app/main/default/triggers`.
Body: one line calling
`RecordNameUniqueness.enforce(Trigger.new, Trigger.oldMap, 'Ya existe una saga con ese nombre.');`.
Do NOT change `RecordNameUniqueness` (if it seems to need a change, stop and ask).

### 4. Delete block in `UniverseTrigger` (TDD: test first)

Add the `before delete` event to the existing `UniverseTrigger` (keep before insert/update
and their call unchanged). In the `before delete` context:

- Query `SELECT Universe__c FROM Saga__c WHERE Universe__c IN :Trigger.oldMap.keySet() WITH USER_MODE`.
- For every Universe in `Trigger.old` whose Id appears in the results, call
  `addError('No se puede borrar este universo porque tiene sagas asociadas. Quítale las sagas o asígnalas a otro universo antes de borrarlo.')`
  (record-level error). Universes without Sagas are not touched.
- One query per trigger execution (bulk-safe). Logic stays in the trigger (owner-approved
  Apex names are only `RecordNameUniqueness`, the three triggers and their tests; do not
  create new classes).

### 5. Tests

`SagaTriggerTest` (generated with `sf apex generate class`), asserting with
`Database.SaveResult`/`DeleteResult` (exact message text):

- Saga insert without name fails.
- "La Rueda del Tiempo" exists → "la rueda del tiempo" and " LA RUEDA DEL TIEMPO " fail
  with exactly "Ya existe una saga con ese nombre." on `Name`; two-inner-space variant
  succeeds. Renaming a Saga to an existing Saga name fails.
- Stored name of " Dune " is "Dune".
- Cross-object: a Universe "Mundodisco" and a Collection "Mundodisco" exist → Saga
  "Mundodisco" succeeds.
- A Saga saves with `Universe__c` null and with a Universe set.
- Bulk names: 200 distinct Sagas save; a 200-record list where index 5 and index 100 match
  → index 5 saved, index 100 rejected, others saved.

Add to `UniverseTriggerTest`:

- Delete a Universe with one Saga → `DeleteResult` fails with exactly the delete message;
  Universe and Saga still exist.
- Delete a Universe with no Sagas → succeeds.
- After moving its Saga to another Universe (or clearing `Universe__c`), the first
  Universe deletes successfully.
- Bulk: 200 Universes, 100 with one Saga each → `Database.delete(list, false)`: exactly the
  100 with Sagas fail with the message, the other 100 are deleted.
- Coverage ≥ 90 % for `SagaTrigger`, `UniverseTrigger`, `RecordNameUniqueness`.

### 6. Layouts

- `force-app/main/default/layouts/Saga__c-Saga Layout.layout-meta.xml`: one section
  "Información" with `Name` (Required) and `Universe__c` (Edit). No related lists.
- Existing `Universe__c-Universe Layout.layout-meta.xml`: add one related list
  `Saga__c.Universe__c` showing the column `NAME`. Leave the rest unchanged.

### 7. Tab

`sf schema generate tab --object Saga__c --directory force-app/main/default/tabs --icon <N>`.
At Gate A, propose `<N>` (a chain-links `CustomN` motif) and say how you identified it;
the owner confirms visually.

### 8. Permission set

In `LibraryManager.permissionset-meta.xml` add `objectPermissions` for `Saga__c`
(allowRead, allowCreate, allowEdit, allowDelete true; viewAllRecords, modifyAllRecords
false), `fieldPermissions` `Saga__c.Universe__c` (readable true, editable true), and
`tabSettings` `Saga__c` → `Visible`. Keep existing entries untouched.

### 9. Deploy

`sf project deploy start --source-dir force-app --target-org biblioteca` (owner approves).

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] Given no name, when a Saga is inserted, then it fails.
- [ ] Given "La Rueda del Tiempo" exists, when a case/accent/outer-space variant is
      inserted or another Saga is renamed to it, then it fails with exactly "Ya existe una
      saga con ese nombre." on `Name`; same name in Collection/Universe does not block.
- [ ] Given a Saga with and without Universe, then both save.
- [ ] Given a Universe with ≥ 1 Saga, when it is deleted, then it fails with exactly the
      delete message and nothing is deleted; without Sagas it is deleted.
- [ ] Given 200 Universes of which 100 have Sagas, when deleted with partial success, then
      exactly those 100 fail.
- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-tests.sh` green (Apex tests in the org, ≥ 90 % per class; Jest if LWC).
- [ ] Deployed to `biblioteca` with no errors.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

**Owner verification (only if the behaviour can only be seen in the org or is configured by clicks):**

- [ ] App Launcher shows the "Sagas" tab with a chain-links icon.
- [ ] A Saga record page shows "Nombre" and "Universo"; a Saga can be saved with the
      Universo empty.
- [ ] A Universe record page shows the "Sagas" related list with its Sagas.
- [ ] Deleting a Universe that has Sagas from the UI shows exactly "No se puede borrar
      este universo porque tiene sagas asociadas. Quítale las sagas o asígnalas a otro
      universo antes de borrarlo."; deleting one without Sagas works.
- [ ] The owner (with "Gestor de Biblioteca") can create, edit and delete Collections,
      Sagas and Universes.

<!-- If the owner-verification list is non-empty: after Gate B, set status.md to
     `On review` and STOP. Do NOT tick this task or advance the pointer until the owner
     confirms. "No, more X" reopens THIS task — never a new one. -->

## Out of scope for this task

- Changes to `RecordNameUniqueness`, `CollectionTrigger`, Collection metadata or Global
  Value Sets.
- Any other field on Saga or Universe; any custom app; `Book__c` / `Edition__c`.
- Any automatic cleanup ("autolimpieza") of Sagas or Universes.
