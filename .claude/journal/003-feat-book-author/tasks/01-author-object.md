# Task 01 — Author object (by sf-admin) with unique name, tab, layout and permissions

Branch: feat/book-author
Depends on: none (reuses `RecordNameUniqueness` and `LibraryManager` from branches 001–002)
Next: 02
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

Deliver `Author__c` («Autor») end to end — object and fields created by the **sf-admin**
subagent, then name required/trimmed/unique via `AuthorTrigger` + the existing
`RecordNameUniqueness`, tab, layout and `LibraryManager` access — and get the owner's
verdict on sf-admin's work.

## Context (spec slice)

- Feature: model books as works (Libro), the people who take part in them (Autor) and who
  took part in each book and how (Libro-Autor). This task delivers only Autor. Libro arrives
  in task 03, Libro-Autor (with the «Libros» related list on Autor and the Autor delete
  block) in task 04 — not now.
- **sf-admin constraint (owner decision):** sf-admin (`.claude/agents/sf-admin.md`) creates
  the declarative metadata in two steps. Step 1 = this task: sf-admin creates **only**
  `Author__c` with its fields. The owner reviews the result before continuing. If it went
  well, sf-admin also creates the rest of the declarative objects and fields (tasks 03–04);
  if not, the main agent creates them.
- `Author__c`: label «Autor», plural «Autores». A person who takes part in books.
- Object settings: same as the existing objects (`House__c`, `Saga__c`, …): reports, search
  and Bulk API enabled; activities, field history and feeds disabled; sharing public
  read/write.

| Field (label) | API name       | Type                                                | Required | Other                                   |
| ------------- | -------------- | --------------------------------------------------- | -------- | --------------------------------------- |
| Nombre        | `Name`         | Standard Name field, Text                           | Yes      | Two authors cannot share the same name. |
| Alias         | `Alias__c`     | Text, length 255                                    | No       |                                         |
| Biografía     | `Biography__c` | Long Text Area, 32,768 characters, 10 visible lines | No       |                                         |

- `Name` length 80 (platform maximum for the standard Name; nothing to configure).
- **Name required, trimmed and unique** — same behaviour as `Saga__c`, `Universe__c`,
  `Collection__c` and `House__c` today:
  - On create and edit, from the UI or API/data loads, the stored Name has its leading and
    trailing spaces removed. If the name is blank (empty or only spaces), saving is
    rejected with «El nombre es obligatorio.» on the Nombre field. A record rejected for
    blank name gets no uniqueness check.
  - Two authors cannot share a name. The comparison ignores case, accents (`ñ` is NOT
    folded to `n`; `ç` IS folded to `c`) and leading/trailing spaces; inner spaces count.
    Examples: «Tolkien», «tolkien» and «Tolkién» are the same name; «J.R.R. Tolkien» and
    «J. R. R. Tolkien» are different.
  - Duplicate message, on the Nombre field: «Ya existe un autor con ese nombre.»
  - Only compares with other authors (a book, saga, etc. may share the name).
  - Applies on create and on rename. Within one load, the first record is saved and the
    next one with the same name is rejected.
- Tab «Autores» with icon `Custom83: Pencil`. Autor page fields: Nombre, Alias, Biografía.
- `LibraryManager`: Read, Create, Edit, Delete on `Author__c`; no View All / Modify All; tab
  visible; `Alias__c` and `Biography__c` readable and editable.
- Project rules: API names English, labels Spanish; org language `en_US` → custom objects
  carry **no `gender`**; user-facing messages custom, Spanish; everything as metadata in git.
- Apex names approved by the owner in Phase 2: trigger `AuthorTrigger`, test class
  `AuthorTriggerTest`. No other classes without asking. `RecordNameUniqueness` must not
  change.

## Work order

### Metadata creation rule (owner decision, branch 001)

Use an `sf` generator wherever one runs without interactive prompts
(`sf apex generate class`, `sf apex generate trigger`, `sf schema generate tab`; the tab
`--directory` must end in `/tabs`). Layouts are written by hand at their standard path and
validated by deploy. Edit the existing `LibraryManager` permission set; do not create a new
one. `Author__c` does not exist in `force-app/` today; if you find an equivalent, stop and
ask.

### 1. Object and fields — delegated to sf-admin

Invoke the Agent tool with `subagent_type: sf-admin` and **exactly** this assignment (copy
it verbatim):

> Create the custom object `Author__c` and its two custom fields in
> `force-app/main/default/objects/Author__c/`. Nothing else: no validation rules, no other
> objects, no layouts, tabs or permission sets.
>
> 1. `objects/Author__c/Author__c.object-meta.xml`: same elements and values as
>    `force-app/main/default/objects/House__c/House__c.object-meta.xml`, except `label`
>    «Autor», `pluralLabel` «Autores», `startsWith` Vowel. `nameField`: `type` Text,
>    `label` «Nombre». Do NOT add `gender` (org language is en_US; deploy fails with it).
> 2. `objects/Author__c/fields/Alias__c.field-meta.xml`: `fullName` `Alias__c`, `label`
>    «Alias», `type` Text, `length` 255, `required` false, `unique` false, `externalId`
>    false, `trackTrending` false.
> 3. `objects/Author__c/fields/Biography__c.field-meta.xml`: `fullName` `Biography__c`,
>    `label` «Biografía», `type` LongTextArea, `length` 32768, `visibleLines` 10,
>    `trackTrending` false.
>
> Use the XML element order of the existing files in `force-app/main/default/objects/`.
> Report the files you created.

When sf-admin returns: read every file it created and compare with the assignment, element
by element. Do **not** fix anything sf-admin did wrong or left out: record each difference
for Gate B and the owner's review. If the files cannot deploy as they are, STOP and report to
the owner (the owner decides whether the main agent fixes them).

### 2. Trigger `AuthorTrigger` (TDD: test first)

`sf apex generate trigger --name AuthorTrigger --sobject Author__c --event "before insert,before update" --output-dir force-app/main/default/triggers`.
Body: one call
`RecordNameUniqueness.enforce(Trigger.new, Trigger.oldMap, 'Ya existe un autor con ese nombre.');`.
(`before delete` is added in task 04, not now.) Do NOT change `RecordNameUniqueness`.

### 3. Test class `AuthorTriggerTest` (written first, red → green)

`sf apex generate class --name AuthorTriggerTest --output-dir force-app/main/default/classes`;
`@IsTest private with sharing`, same conventions as `HouseTriggerTest` (assert with
`Database.SaveResult`: success/failure, exactly one error, exact message, error fields
contain `Name`; `COUNT()` queries carry `LIMIT 1000`). Methods:

- `insertWithoutNameFails`: `null` and `'   '` → both rejected with «El nombre es
  obligatorio.»; no `Author__c` stored.
- `caseAccentAndOuterSpaceVariantsAreDuplicates`: «Tolkien» exists → «tolkien» and
  « TOLKIÉN » rejected with «Ya existe un autor con ese nombre.».
- `innerSpacesCount`: «J.R.R. Tolkien» exists → «J. R. R. Tolkien» saves.
- `nameIsStoredTrimmed`: « Ursula K. Le Guin » is stored as «Ursula K. Le Guin».
- `renameToExistingNameFails`: «Tolkien» and «Pratchett» exist → renaming «Pratchett» to
  «tolkien» is rejected with the duplicate message.
- `sameNameAsOtherObjectIsAllowed`: a `Collection__c` «Mundodisco» exists → an `Author__c`
  «Mundodisco» saves.
- `optionalFieldsAreStored`: an author with `Alias__c` «JRRT» and a `Biography__c` of 32,768
  characters saves and both values are read back unchanged.
- `bulkInsertOfDistinctNamesSucceeds`: 200 authors with distinct names all save.
- `bulkInsertRejectsLaterDuplicateOnly`: 200 authors where index 0 and index 199 match
  («Autor 0» / «AUTOR 0») → index 0 saved, index 199 rejected with the duplicate message,
  199 stored.

### 4. Layout

`force-app/main/default/layouts/Author__c-Author Layout.layout-meta.xml`: same structure as
`House__c-House Layout.layout-meta.xml` (one section «Información», OneColumn, same `show…`
flags) with, in this order: `Name` (`Required`), `Alias__c` (`Edit`), `Biography__c`
(`Edit`). **No** `relatedLists` (the «Libros» list comes in task 04).

### 5. Tab

`sf schema generate tab --object Author__c --directory force-app/main/default/tabs --icon 83`.
Check the file has `<motif>Custom83: Pencil</motif>`.

### 6. Permission set `LibraryManager`

In `force-app/main/default/permissionsets/LibraryManager.permissionset-meta.xml` add:

- `fieldPermissions` `Author__c.Alias__c` and `Author__c.Biography__c`: readable `true`,
  editable `true`.
- `objectPermissions` `Author__c`: allowRead, allowCreate, allowEdit, allowDelete `true`;
  viewAllRecords, modifyAllRecords `false`.
- `tabSettings` `Author__c` → `Visible`.

Each type contiguous, alphabetical inside its group (`Author__c…` goes first). Do not touch
existing entries.

### 7. Deploy

`sf project deploy start --source-dir force-app --target-org biblioteca` (owner approves).

### 8. Owner review of sf-admin (at `On review`)

When asking the owner to verify, ask explicitly for the **sf-admin verdict**: «¿sf-admin
crea también el resto de objetos y campos (tareas 03–04): sí / no?». When closing the task,
record the answer in `003-decisions.md` **and** as a Key decision line in `status.md`,
exactly `sf-admin verdict (task 01): yes` or `sf-admin verdict (task 01): no` — tasks 03 and
04 read that line to decide who creates the metadata. If the owner reports defects in the
`Author__c` metadata, the task reopens and the main agent fixes them.

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] `Author__c`, `Alias__c` and `Biography__c` were created by sf-admin (its report quoted
      at Gate B), and every difference from the assignment is listed at Gate B.
- [ ] Given no name or only spaces, when an Autor is inserted, then it is rejected with «El
      nombre es obligatorio.» on `Name`.
- [ ] Given «Tolkien» exists, when a case/accent/outer-space variant is inserted or another
      Autor is renamed to it, then it is rejected with exactly «Ya existe un autor con ese
      nombre.» on `Name`; «J. R. R. Tolkien» saves next to «J.R.R. Tolkien».
- [ ] Given « Ursula K. Le Guin », then the stored name is «Ursula K. Le Guin».
- [ ] Given a Collection «Mundodisco», when an Autor «Mundodisco» is inserted, then it saves.
- [ ] Given a 200-record load with two matching names, then the first saves and the later
      one is rejected; 200 distinct names all save.
- [ ] `RecordNameUniqueness` unchanged (`git diff` empty for it) and still ≥ 90 % coverage.
- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-tests.sh` green (Apex tests in the org, ≥ 90 % per class; Jest if LWC).
- [ ] Deployed to `biblioteca` with no errors.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

**Owner verification (only if the behaviour can only be seen in the org or is configured by clicks):**

- [ ] The owner has reviewed sf-admin's files and given the sf-admin verdict (yes / no).
- [ ] App Launcher shows the «Autores» tab with the `Custom83: Pencil` icon.
- [ ] An Autor record page shows «Nombre», «Alias» and «Biografía», in that order.
- [ ] Creating a duplicate Autor in the UI shows «Ya existe un autor con ese nombre.» on
      Nombre.

<!-- If the owner-verification list is non-empty: after Gate B, set status.md to
     `On review` and STOP. Do NOT tick this task or advance the pointer until the owner
     confirms. "No, more X" reopens THIS task — never a new one. -->

## Out of scope for this task

- `Book__c`, `Book_Author__c`, the Autor delete block and the «Libros» related list (tasks
  03–04); the «VV.AA.» seed record (task 02).
- Any change to `RecordNameUniqueness`, `LocationHandler` or existing objects/triggers.
- Fixing sf-admin's output on your own initiative; `docs/behaviour/` (task 05).
