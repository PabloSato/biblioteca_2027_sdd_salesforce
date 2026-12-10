# Task 03 — Universe object with unique name, tab, layout and permissions

Branch: feat/catalog-base-objects
Depends on: 02 (reuses `RecordNameUniqueness` and extends `LibraryManager`)
Next: 04
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

Deliver `Universe__c` ("Universo") end to end: object with a required, unique name using
the existing `RecordNameUniqueness` class, its tab, its page layout, and its access in the
existing `LibraryManager` permission set.

## Context (spec slice)

- Labels: singular "Universo", plural "Universos", gender masculine; Name field label
  "Nombre".
- No custom fields: Universe has only its name. (Sagas will link to it in task 04 — not
  now.)
- The name is the standard record name: free text, up to 80 characters (not auto-number).
- A record cannot be saved without a name.
- A record cannot be saved with a name already used by another **Universe**. Uniqueness is
  per object: a Universe may share a name with a Collection.
- Comparison ignores upper/lower case, accents (with `ñ` NOT folded and `ç` folded to
  `c` — exactly as implemented in `RecordNameUniqueness` in task 02) and leading/trailing
  spaces; inner spaces count. The stored name has leading/trailing spaces removed and is
  otherwise as typed.
- Checked on create and on rename, from UI and data loads/API. In one load with two
  matching names, the first is saved and the later one rejected.
- Error message on the Name field: **"Ya existe un universo con ese nombre."**
- Tab "Universos" reachable from the App Launcher; no custom app. Tab icon: a
  planet/globe icon from Salesforce's standard custom-tab icon set (owner-verified).
- Page layout: standard single layout; shows "Nombre". (The "Sagas" related list is added
  in task 04.)
- Permission set `LibraryManager` ("Gestor de Biblioteca", already deployed and assigned
  in task 02) must also grant read, create, edit and delete on `Universe__c` and
  visibility of its tab.

## Work order

### Metadata creation rule (owner decision, Phase 2)

Use an `sf` generator wherever one runs without interactive prompts
(`sf apex generate class`, `sf apex generate trigger`, `sf schema generate tab`). For
metadata with no non-interactive generator (custom object, layout), write the file by hand
at its standard path and name, and validate it with a deploy. Edit the existing
`LibraryManager.permissionset-meta.xml`; do not create a new permission set. Check
`force-app/` for an equivalent before creating; if one exists, stop and ask.

### 1. Object `Universe__c`

`force-app/main/default/objects/Universe__c/Universe__c.object-meta.xml`:

- `label` "Universo", `pluralLabel` "Universos", `gender` Masculine, `startsWith` Vowel.
- `nameField`: `type` Text, `label` "Nombre".
- Same remaining settings as `Collection__c` in force-app (deploymentStatus Deployed,
  sharingModel ReadWrite, visibility Public, enableSearch true, enableReports true,
  enableActivities false, enableHistory false, enableFeeds false, enableBulkApi true,
  enableSharing true, enableStreamingApi true). No custom fields, no validation rules.

### 2. Trigger `UniverseTrigger` (TDD: test first)

`sf apex generate trigger --name UniverseTrigger --sobject Universe__c --event "before insert,before update" --output-dir force-app/main/default/triggers`.
Body: one line calling
`RecordNameUniqueness.enforce(Trigger.new, Trigger.oldMap, 'Ya existe un universo con ese nombre.');`.
Do NOT change `RecordNameUniqueness` (if it seems to need a change, stop and ask).

Test class `UniverseTriggerTest` (generated with `sf apex generate class`), asserting with
`Database.SaveResult` (exact message, error field contains `Name`):

- Insert without name fails.
- "Universo Marvel" exists → "universo marvel" and " UNIVERSO MÁRVEL " fail with exactly
  "Ya existe un universo con ese nombre."; "Universo Marvel" (two inner spaces) succeeds.
- Stored name of " Tierra Media " is "Tierra Media".
- Renaming a Universe to an existing Universe name fails with the message.
- Cross-object: a `Collection__c` named "Mundodisco" exists → inserting a Universe
  "Mundodisco" succeeds.
- Bulk: 200 Universes with distinct names all save; a 200-record list where index 0 and
  index 199 match → index 0 saved, index 199 rejected, others saved.
- Coverage ≥ 90 % for `UniverseTrigger`; `RecordNameUniqueness` stays ≥ 90 %.

### 3. Layout

`force-app/main/default/layouts/Universe__c-Universe Layout.layout-meta.xml`: one section
"Información" with only `Name` (Required). No related lists in this task.

### 4. Tab

`sf schema generate tab --object Universe__c --directory force-app/main/default/tabs --icon <N>`.
At Gate A, propose `<N>` (a planet/globe `CustomN` motif) and say how you identified it;
the owner confirms visually.

### 5. Permission set

In `LibraryManager.permissionset-meta.xml` add `objectPermissions` for `Universe__c`
(allowRead, allowCreate, allowEdit, allowDelete true; viewAllRecords, modifyAllRecords
false) and `tabSettings` `Universe__c` → `Visible`. Keep the Collection entries untouched.

### 6. Deploy

`sf project deploy start --source-dir force-app --target-org biblioteca` (owner approves).
The permission set is already assigned; no reassignment needed.

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] Given no name, when a Universe is inserted, then it fails.
- [ ] Given "Universo Marvel" exists, when a case/accent/outer-space variant is inserted or
      another Universe is renamed to it, then it fails with exactly "Ya existe un universo
      con ese nombre." on `Name`; an inner-space variant saves.
- [ ] Given a Collection "Mundodisco", when a Universe "Mundodisco" is inserted, then it saves.
- [ ] Given a 200-record load with two matching names, then the first saves and the later
      is rejected.
- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-tests.sh` green (Apex tests in the org, ≥ 90 % per class; Jest if LWC).
- [ ] Deployed to `biblioteca` with no errors.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

**Owner verification (only if the behaviour can only be seen in the org or is configured by clicks):**

- [ ] App Launcher shows the "Universos" tab with a planet/globe icon.
- [ ] A Universe record page shows the label "Universo" and the "Nombre" field.
- [ ] Creating a duplicate Universe in the UI shows "Ya existe un universo con ese nombre."
      on the Nombre field.

<!-- If the owner-verification list is non-empty: after Gate B, set status.md to
     `On review` and STOP. Do NOT tick this task or advance the pointer until the owner
     confirms. "No, more X" reopens THIS task — never a new one. -->

## Out of scope for this task

- `Saga__c`, the `Universe__c` lookup on Saga, the "Sagas" related list and the delete
  block (task 04).
- Changes to `RecordNameUniqueness`, `CollectionTrigger` or Collection metadata.
- Any custom field on Universe, any custom app.
