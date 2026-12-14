# Task 01 — Lista (`Book_List__c`): object, name unique in the whole app, tab, layout, access

Branch: feat/book-list
Depends on: none
Next: 02
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

Deliver `Book_List__c` («Lista») end to end: object and its two fields, required and
trimmed `Name` unique in the whole app (via `BookListTrigger` →
`RecordNameUniqueness`, tests first), tab «Listas», layout and `LibraryManager` access.

## Context (spec slice)

- Feature goal: the library records book lists — ordered sequences of books (`Book__c`),
  such as «orden de lectura» or «lista de deseos». The list name says what it is for; there
  is no type field. Later tasks add optional layers (phases, lanes, threads, «dialoga
  con»); none is part of this task.
- `Book_List__c`: label «Lista», plural «Listas» (= tab). Searchable and reportable; no
  activities, no history (like `Copy__c`). Sharing `ReadWrite` (like `Collection__c`).

| Field (label) | API name         | Type / rules                                                                                                                   |
| ------------- | ---------------- | ------------------------------------------------------------------------------------------------------------------------------ |
| Nombre        | `Name`           | Text name field, label «Nombre». Required and unique in the whole app (see below).                                             |
| Descripción   | `Description__c` | Long text area, optional (the list's thesis or central question). Length 32768, 10 visible lines (like `Book__c.Synopsis__c`). |
| Versión       | `Version__c`     | Text(20), optional (to tell revisions apart, e.g. «v2» or «2026-12»).                                                          |

### How the name is compared (owner decision)

Same as the unique name of `Collection__c`, `Saga__c` and `Universe__c`:

- Leading/trailing spaces are removed before saving; blank (null, empty or only spaces) →
  not saved, «El nombre es obligatorio.» on `Name`.
- Another list with the same name → not saved, «Ya existe una lista con ese nombre.» on
  `Name`. Comparison ignores case, accents (`ñ` is NOT the same as `n`; `ç` IS the same as
  `c`) and leading/trailing spaces; inner spaces count.
- If one load brings two equal names, the first is saved and the next one rejected.
- Only lists are compared: a list can have the same name as a collection, saga or universe.
- On edit, the name is checked again (an unchanged name of the same record is not a
  duplicate of itself).
- `Book_List__c` has no `Unique_Key__c` (its unique name works like `Collection__c`'s).
- Messages apply from the UI and by API / data loads.

### Layout, tab, permissions (owner decision)

- Layout «Lista»: one section «Información» with, in order: Nombre, Versión, Descripción.
  Related lists come in later tasks.
- Tab «Listas», icon `Custom18: Form`, `Visible` in `LibraryManager`.
- `LibraryManager`: create, read, edit, delete on `Book_List__c`, no view all / modify all.
  `Description__c` and `Version__c`: read and edit.

### Project rules that apply

- API names in English, labels in Spanish. No `gender` (org `en_US`: deploy fails).
- Apex names approved by the owner for this task: trigger `BookListTrigger`, tests in
  `BookListTriggerTest`. `RecordNameUniqueness` is reused **unchanged**. No other classes.
- Messages custom, in Spanish, non-technical. Apex `with sharing` / `inherited sharing`,
  queries with `WHERE` and `WITH USER_MODE`, no SOQL/DML in loops. Triggers tested in bulk
  (200), ≥ 90 % coverage per class, red → green. Only `test-writer` writes tests; never ask
  it to change a test so the code passes.
- `sf-admin verdict (task 01): yes` in `.claude/status.md` → sf-admin writes the object and
  fields (sobject/field generators are interactive: hand-written XML at the standard path,
  validated by deploy — owner decision).
- Tabs: `sf schema generate tab`; `--directory` must end in `/tabs`. A `tabSettings` entry
  goes with its tab, never before it.
- Deploy warnings `<Name>__gvs ... not found in the local project` are harmless.
- Retrieve-to-verify: use `--target-metadata-dir <scratchpad>/<dir> --unzip` (never
  `--output-dir`), and never copy retrieved files into the project.
- `guard-bash.py` blocks shell commands whose text mentions a test class name: write
  journal text that names tests with Edit/Write.
- Run the gates exactly as `.claude/instructions/gates.md` says.

## Work order

`Book_List__c` does not exist in `force-app/` today. If you find an equivalent, STOP and
ask.

### 1. Object and fields — sf-admin

Read the line `sf-admin verdict (task 01): …` in `.claude/status.md`. `yes` → invoke the
Agent tool with `subagent_type: sf-admin` and exactly the assignment below (verbatim). Any
other value or missing → STOP and ask. Compare every file with the assignment element by
element and list differences at Gate B; if wrong or missing, STOP and report.

> Create the custom object `Book_List__c` and its two custom fields in
> `force-app/main/default/objects/Book_List__c/`. Nothing else: no validation rules, no
> other objects, layouts, tabs or permission sets.
>
> 1. `Book_List__c.object-meta.xml`: same elements and values as
>    `force-app/main/default/objects/Collection__c/Collection__c.object-meta.xml`, except
>    `label` «Lista» and `pluralLabel` «Listas» (`nameField` label «Nombre», type Text;
>    `sharingModel` ReadWrite; `startsWith` Consonant). Do NOT add `gender`.
> 2. `fields/Description__c.field-meta.xml`: `fullName` `Description__c`, `label`
>    «Descripción», `length` 32768, `trackTrending` false, `type` LongTextArea,
>    `visibleLines` 10 (same shape as
>    `force-app/main/default/objects/Book__c/fields/Synopsis__c.field-meta.xml`).
> 3. `fields/Version__c.field-meta.xml`: `fullName` `Version__c`, `externalId` false,
>    `label` «Versión», `length` 20, `required` false, `trackTrending` false, `type` Text,
>    `unique` false (same shape as
>    `force-app/main/default/objects/Book__c/fields/Subtitle__c.field-meta.xml`).
>
> Use the XML element order of the existing files. Report the files you created.

### 2. Permission set `LibraryManager` — object and field entries (before the tests)

`force-app/main/default/permissionsets/LibraryManager.permissionset-meta.xml` (entries in
ASCII order, as the file already is — e.g. `Book_Edition__c` before `Book__c`; do not touch
existing entries; same element order as the existing entries):

- `fieldPermissions` `Book_List__c.Description__c` and `Book_List__c.Version__c`:
  editable `true`, readable `true` — after `Book_Edition__c.Unique_Key__c`, before
  `Book__c.Effective_Universe__c`.
- `objectPermissions` `Book_List__c`: allowCreate, allowDelete, allowEdit, allowRead
  `true`; modifyAllRecords, viewAllRecords `false` — after `Book_Edition__c`, before
  `Book__c`.
- No `tabSettings` yet (step 5).

### 3. Tests first — `test-writer`

No stub needed (DML only). Invoke `@agent-test-writer` (Agent tool,
`subagent_type: test-writer`) with this task file path. It creates `BookListTriggerTest`
(+ `-meta.xml`) and returns the red. STOP and report (do not fix, do not ask `test-writer`
to change the tests, do not change permissions) if: it stops; the red is missing; any
failure is not an assertion failure (for example `fields being inaccessible`); a test does
not match the expected-red table below; or any test of another class fails.

Contract (conventions of the existing `CollectionTriggerTest`: `Database.SaveResult` with
`allOrNone` false; on rejection exactly one error, `FIELD_CUSTOM_VALIDATION_EXCEPTION`,
fields contain `Name`, exact message; re-query stored values):

- `nameIsTrimmed`: insert « Lecturas de invierno » → stored «Lecturas de invierno».
- `blankNameIsRejected`: insert with `Name` null, with `''` and with `'   '` (three
  records) → each rejected with «El nombre es obligatorio.» on `Name`.
- `duplicateNameIsRejected`: «Orden de lectura» exists; insert «Orden de lectura» →
  rejected with «Ya existe una lista con ese nombre.» on `Name` (not `DUPLICATE_VALUE`).
- `duplicateIgnoresCaseAndAccents`: «Lista de deseos» exists; insert «LISTA DE DÉSEOS» →
  rejected with the duplicate message.
- `cedillaEqualsC`: «Caza» exists; insert «Çaza» → rejected with the duplicate message.
- `enyeIsNotN`: «Año» exists; insert «Ano» → saved.
- `innerSpacesCount`: «Ciencia ficción» exists; insert «Ciencia ficción» (two inner
  spaces) → saved.
- `renameToExistingNameIsRejected`: lists L1 «Primera» and L2 «Segunda»; update L2 to
  «primera» → rejected with the duplicate message; L2 still «Segunda».
- `updateKeepingOwnNameSucceeds`: list «Primera»; update only `Version__c` to «v2» →
  saved.
- `sameNameAsCollectionIsAllowed`: a `Collection__c` «Clásicos» exists; insert list
  «Clásicos» → saved.
- `descriptionAndVersionAreStored`: insert with `Description__c` «¿Qué es una novela?» and
  `Version__c` «2026-12» → both stored.
- `versionLongerThan20IsRejected`: insert with `Version__c` of 21 characters → not saved
  (no message assertion).
- `bulkDistinctNamesSave`: 200 lists with distinct names → 200 saved.
- `bulkRejectsLaterDuplicateOnly`: 200 lists, distinct names except index 199 equals index
  0's name in upper case → index 0 saved, index 199 rejected with the duplicate message,
  199 stored.

**Expected red** (without `BookListTrigger`, what the platform already does):

| Test                             | At red           | Why                                                       |
| -------------------------------- | ---------------- | --------------------------------------------------------- |
| `nameIsTrimmed`                  | expected to pass | the platform trims `Name` on DML (known case)             |
| `blankNameIsRejected`            | red on assertion | the platform saves a blank `Name` via API (stores the Id) |
| `duplicateNameIsRejected`        | red on assertion | no uniqueness on `Name` in the platform                   |
| `duplicateIgnoresCaseAndAccents` | red on assertion | same                                                      |
| `cedillaEqualsC`                 | red on assertion | same                                                      |
| `enyeIsNotN`                     | expected to pass | different names are saved                                 |
| `innerSpacesCount`               | expected to pass | different names are saved                                 |
| `renameToExistingNameIsRejected` | red on assertion | no uniqueness                                             |
| `updateKeepingOwnNameSucceeds`   | expected to pass | plain update                                              |
| `sameNameAsCollectionIsAllowed`  | expected to pass | no uniqueness at all                                      |
| `descriptionAndVersionAreStored` | expected to pass | plain fields                                              |
| `versionLongerThan20IsRejected`  | expected to pass | the platform rejects values over the field length         |
| `bulkDistinctNamesSave`          | expected to pass | plain insert                                              |
| `bulkRejectsLaterDuplicateOnly`  | red on assertion | no uniqueness                                             |

### 4. `BookListTrigger`

`sf apex generate trigger --name BookListTrigger --sobject Book_List__c --event "before insert,before update" --output-dir force-app/main/default/triggers`.
Body: one call, exactly like `CollectionTrigger`'s non-delete branch:

```apex
RecordNameUniqueness.enforce(
  Trigger.new,
  Trigger.oldMap,
  'Ya existe una lista con ese nombre.'
);
```

No `before delete` (nothing blocks deleting a list).

### 5. Tab and its `tabSettings`

- `sf schema generate tab --object Book_List__c --icon 18 --directory force-app/main/default/tabs`
  (`18` → `Custom18: Form`). The resulting `Book_List__c.tab-meta.xml` must have
  `customObject` true and `motif` `Custom18: Form`; if the generator writes another shape
  than `Copy__c.tab-meta.xml`, STOP and report.
- `LibraryManager`: add `tabSettings` `<tab>Book_List__c</tab>`
  `<visibility>Visible</visibility>`, after `Author__c`, before `Book__c` (ASCII order:
  `Book_List__c` sorts before `Book__c`).

### 6. Layout

New `force-app/main/default/layouts/Book_List__c-Book List Layout.layout-meta.xml`: same
structure as `Collection__c-Collection Layout.layout-meta.xml` (section «Información»,
`OneColumn`, same `show…` flags), with `layoutItems` in order: `Name` Required,
`Version__c` Edit, `Description__c` Edit. Do NOT copy the Collection layout's
`relatedLists` (editions): this layout has no related lists in this task.

### 7. Gates and deploy

Run `scripts/gates/run-lint.sh`, then `scripts/gates/run-tests.sh`. Then
`sf project deploy start --source-dir force-app --target-org biblioteca` (owner approves).

### 8. UI confirmation by metadata (no owner verification in this branch)

`<scratch>` = the session's scratchpad directory (absolute path, outside the project).
`sf project retrieve start --metadata "Layout:Book_List__c-Book List Layout" --metadata CustomTab:Book_List__c --target-org biblioteca --target-metadata-dir <scratch>/007-01-ui-check --unzip`.
Read the retrieved files and check: section «Información» with `Name` Required,
`Version__c` Edit, `Description__c` Edit in that order; tab `motif` `Custom18: Form`. Any
difference → STOP and report.

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] sf-admin assignment delivered exactly; differences listed at Gate B.
- [ ] Given a list «Orden de lectura», when another list «orden de lectura» / «ÓRDEN DE
      LECTURA» is created or a list is renamed to it (single or later in a 200 batch), then
      it is rejected with exactly one error «Ya existe una lista con ese nombre.» on `Name`.
- [ ] Blank names are rejected with «El nombre es obligatorio.»; names are trimmed; `ñ`
      ≠ `n`, `ç` = `c`; inner spaces count; a collection's name does not collide.
- [ ] `RecordNameUniqueness` unchanged (`git diff` shows no change to it).
- [ ] Permission set, tab and layout diffs match steps 2, 5 and 6; retrieve check (step 8)
      matches.
- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-tests.sh` green (Apex tests in the org, ≥ 90 % per class; Jest if LWC).
- [ ] Deployed to `biblioteca` with no errors.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

**Owner verification (only if the behaviour can only be seen in the org or is configured by clicks):**

- None: the owner decided that the visual part of this branch is accepted with the
  error-free deploy (no `On review`).

## Out of scope for this task

- Phases, lanes, items, threads, links and every related list on the Lista layout (tasks
  02–07).
- Any change to `RecordNameUniqueness`, `Collection__c`, `Book__c`.
- Behaviour on restore from the recycle bin (documented in task 08).
- `docs/behaviour/` (task 08).
- Manual test records in the org (owner decision: Apex tests cover the behaviour).
