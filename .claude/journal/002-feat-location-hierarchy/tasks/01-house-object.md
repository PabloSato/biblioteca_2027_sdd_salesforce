# Task 01 — House object with unique name, tab, layout and permissions

Branch: feat/location-hierarchy
Depends on: none (reuses `RecordNameUniqueness` and `LibraryManager` from branch 001)
Next: 02
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

Deliver `House__c` ("Casa") end to end: object, required and system-wide unique name using
the existing `RecordNameUniqueness` class, tab, page layout and access in the existing
`LibraryManager` permission set.

## Context (spec slice)

- The feature models where physical copies live as a hierarchy Casa → Habitación →
  Estantería → Balda. This task delivers only the top level, Casa. Habitación arrives in
  task 02 (with the Casa delete block and the "Habitaciones" related list) — not now.
- `House__c`: label «Casa», plural «Casas». Name field label «Nombre» (standard Name, Text).
  No field besides the standard Name.
- **Name required and trimmed:** on create and edit, from the UI or API/data loads, the
  stored `Name` has its leading and trailing spaces removed. If the name is blank (empty or
  only spaces), saving is rejected with «El nombre es obligatorio.» on the Name field. A
  record rejected for blank name gets no uniqueness check.
- **Name unique in the whole system:** same behaviour as `Saga__c` / `Universe__c` /
  `Collection__c` today: two casas cannot share a name, ignoring case, accents (`ñ` is NOT
  folded, `ç` → `c`) and leading/trailing spaces; inner spaces count; within one load the
  first record wins and the next is rejected. Checked on create and rename.
- Duplicate message, on the Name field: «Ya existe una casa con ese nombre.»
- Only compares with other casas (a saga, colección, universo… may share the name).
- Tab visible in `LibraryManager` with icon `Custom24: Building`.
- Page layout: Name only (related lists come in task 02).
- `LibraryManager`: Read, Create, Edit, Delete on `House__c`; no View All / Modify All.
- No custom Lightning app.
- Project rules: org language `en_US` → custom objects carry **no `gender`** (deploy fails
  with it). User-facing messages custom, in Spanish.

## Work order

### Metadata creation rule (owner decision, branch 001)

Use an `sf` generator wherever one runs without interactive prompts
(`sf apex generate class`, `sf apex generate trigger`, `sf schema generate tab`; the tab
`--directory` must end in `/tabs`). For metadata with no non-interactive generator (custom
object, layout), write the file by hand at its standard path and name and validate it with
a deploy. Edit the existing `LibraryManager.permissionset-meta.xml`; do not create a new
permission set. Check `force-app/` for an equivalent before creating; if one exists, stop
and ask.

### 1. Object `House__c`

`force-app/main/default/objects/House__c/House__c.object-meta.xml`, same settings as
`force-app/main/default/objects/Universe__c/Universe__c.object-meta.xml` except:
`label` «Casa», `pluralLabel` «Casas», `startsWith` Consonant. `nameField`: `type` Text,
`label` «Nombre». No `gender`. No custom fields, no validation rules.

### 2. Trigger `HouseTrigger` (TDD: test first)

`sf apex generate trigger --name HouseTrigger --sobject House__c --event "before insert,before update" --output-dir force-app/main/default/triggers`.
Body: one call
`RecordNameUniqueness.enforce(Trigger.new, Trigger.oldMap, 'Ya existe una casa con ese nombre.');`.
Do NOT change `RecordNameUniqueness` (if it seems to need a change, stop and ask).

Test class `HouseTriggerTest` (`sf apex generate class --name HouseTriggerTest --output-dir force-app/main/default/classes`),
`@IsTest private with sharing`, same conventions as `UniverseTriggerTest` (assert with
`Database.SaveResult`: success/failure, exactly one error, exact message, error fields
contain `Name`; `COUNT()` queries carry `LIMIT 1000`). Test methods:

- `insertWithoutNameFails`: `null` and `'   '` → both rejected with «El nombre es
  obligatorio.»; no `House__c` stored.
- `caseAccentAndOuterSpaceVariantsAreDuplicates`: «Casa del Pueblo» exists → «casa del
  pueblo» and « CASA DEL PUÉBLO » rejected with «Ya existe una casa con ese nombre.».
- `innerSpacesCount`: «Casa del Pueblo» exists → «Casa del Pueblo» (two inner spaces) saves.
- `nameIsStoredTrimmed`: « Piso Centro » is stored as «Piso Centro».
- `renameToExistingNameFails`: «Piso Centro» and «Chalet» exist → renaming «Chalet» to
  «piso centro» is rejected with the duplicate message.
- `sameNameAsOtherObjectIsAllowed`: a `Collection__c` «Mundodisco» exists → a `House__c`
  «Mundodisco» saves.
- `bulkInsertOfDistinctNamesSucceeds`: 200 casas with distinct names all save.
- `bulkInsertRejectsLaterDuplicateOnly`: 200 casas where index 0 and index 199 have
  matching names (e.g. «Casa 0» and «CASA 0») → index 0 saved, index 199 rejected with the
  duplicate message, all others saved (199 stored).

### 3. Layout

`force-app/main/default/layouts/House__c-House Layout.layout-meta.xml`: same structure as
`Universe__c-Universe Layout.layout-meta.xml` (one section «Información», OneColumn, only
`Name` with `behavior` Required, same `show…` flags) but **without** `relatedLists`.

### 4. Tab

`sf schema generate tab --object House__c --directory force-app/main/default/tabs --icon 24`
(`Custom24: Building`). Check the generated file has `<motif>Custom24: Building</motif>`.

### 5. Permission set

In `force-app/main/default/permissionsets/LibraryManager.permissionset-meta.xml` add:

- `objectPermissions` for `House__c`: allowRead, allowCreate, allowEdit, allowDelete
  `true`; viewAllRecords, modifyAllRecords `false`.
- `tabSettings` `House__c` → `Visible`.

Keep entries grouped by type (all `objectPermissions` contiguous, all `tabSettings`
contiguous) and in alphabetical order inside each group. Do not touch existing entries.

### 6. Deploy

`sf project deploy start --source-dir force-app --target-org biblioteca` (owner approves).
The permission set is already assigned to the owner; no reassignment needed.

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] Given no name or only spaces, when a Casa is inserted, then it is rejected with «El
      nombre es obligatorio.» on `Name`.
- [ ] Given «Casa del Pueblo» exists, when a case/accent/outer-space variant is inserted or
      another Casa is renamed to an existing name, then it is rejected with exactly «Ya
      existe una casa con ese nombre.» on `Name`; an inner-space variant saves.
- [ ] Given « Piso Centro », then the stored name is «Piso Centro».
- [ ] Given a Collection «Mundodisco», when a Casa «Mundodisco» is inserted, then it saves.
- [ ] Given a 200-record load with two matching names, then the first saves and the later
      one is rejected; 200 distinct names all save.
- [ ] `RecordNameUniqueness` unchanged (`git diff` empty for it) and still ≥ 90 % coverage.
- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-tests.sh` green (Apex tests in the org, ≥ 90 % per class; Jest if LWC).
- [ ] Deployed to `biblioteca` with no errors.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

**Owner verification (only if the behaviour can only be seen in the org or is configured by clicks):**

- [ ] App Launcher shows the «Casas» tab with the `Custom24: Building` icon.
- [ ] A Casa record page shows the label «Casa» and the «Nombre» field.
- [ ] Creating a duplicate Casa in the UI shows «Ya existe una casa con ese nombre.» on the
      Nombre field.

<!-- If the owner-verification list is non-empty: after Gate B, set status.md to
     `On review` and STOP. Do NOT tick this task or advance the pointer until the owner
     confirms. "No, more X" reopens THIS task — never a new one. -->

## Out of scope for this task

- `Room__c`, `Bookcase__c`, `Shelf__c`, `LocationHandler`, the Casa delete block and the
  «Habitaciones» related list (tasks 02–04).
- Any change to `RecordNameUniqueness`, `Saga__c`, `Universe__c`, `Collection__c` or their
  triggers.
- Any field on `House__c` besides Name; any custom app; `docs/behaviour/` (task 05).
