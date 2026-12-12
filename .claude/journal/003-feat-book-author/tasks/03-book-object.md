# Task 03 — Book object with required, trimmed title, tab, layout and permissions

Branch: feat/book-author
Depends on: 01 (the `sf-admin verdict (task 01)` line in `.claude/status.md`)
Next: 04
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

Deliver `Book__c` («Libro») end to end: object and fields, title required and trimmed (no
uniqueness) via `BookTrigger` + `BookHandler`, required «Estado de lectura» with default
«Pendiente», tab, layout and `LibraryManager` access.

## Context (spec slice)

- A Libro is a **work** (e.g. "El Señor de los Anillos"), not a specific publication nor a
  physical copy. `Author__c` exists (task 01). Libro-Autor arrives in task 04 (with the
  «Autores» related list on this layout) — not now.
- `Book__c`: label «Libro», plural «Libros». Object settings same as the existing objects:
  reports, search and Bulk API enabled; activities, field history and feeds disabled;
  sharing public read/write.

| Field (label)     | API name            | Type                                                            | Required | Other                                                   |
| ----------------- | ------------------- | --------------------------------------------------------------- | -------- | ------------------------------------------------------- |
| Título            | `Name`              | Standard Name field, Text (80)                                  | Yes      | Two books may share the same title.                     |
| Subtítulo         | `Subtitle__c`       | Text, length 255                                                | No       |                                                         |
| Sinopsis          | `Synopsis__c`       | Long Text Area, 32,768 characters, 10 visible lines             | No       |                                                         |
| Es cómic          | `Is_Comic__c`       | Checkbox                                                        | —        | Unchecked by default. Checked = comic or graphic novel. |
| Etiquetas         | `Tags__c`           | Multi-Select Picklist, global value set `Tag`, 10 visible lines | No       | `Tag` already exists; reused as-is.                     |
| Estado de lectura | `Reading_Status__c` | Picklist, global value set `ReadingStatus`                      | Yes      | Default «Pendiente» (`Pending`).                        |

- `ReadingStatus` (existing, unchanged) values: `Read` «Leído», `InProgress` «En Progreso»,
  `Pending` «Pendiente» — `Pending` is already marked `default` in the value set.
- **Title required and trimmed:** on create and edit, from the UI or API/data loads, the
  stored Name (Título) has its leading and trailing spaces removed. If the title is blank
  (empty or only spaces), saving is rejected with «El título es obligatorio.» on the Título
  field. **No uniqueness check**: two books with the same title are both saved.
- **Required picklist and default:** Estado de lectura is required. A new record created
  from the UI comes pre-filled with «Pendiente»; a record created via API without the field
  also gets `Pending`. Saving with the value cleared is rejected (platform required-field
  check; no custom message).
- «Es cómic» and the `Tag` values `Comic`, `AmericanComic`, `EuropeanComic`, `GraphicNovel`
  are **independent**: checking one does not set the other and no consistency is validated.
- Tab «Libros» with icon `Custom55: Books`. Libro page fields in this order: Título,
  Subtítulo, Es cómic, Estado de lectura, Etiquetas, Sinopsis.
- `LibraryManager`: Read, Create, Edit, Delete on `Book__c`; no View All / Modify All; tab
  visible; optional fields `Subtitle__c`, `Synopsis__c`, `Is_Comic__c`, `Tags__c` readable
  and editable; required `Reading_Status__c` gets **no** field permission entry (the
  platform refuses one on required fields).
- **sf-admin constraint (owner decision):** if the owner approved sf-admin's work in task
  01, sf-admin creates the declarative objects and fields of this task; if not, the main
  agent creates them.
- Project rules: no `gender` on custom objects (org `en_US`); user-facing messages custom,
  Spanish; Apex `with sharing` / `inherited sharing`, no SOQL/DML in loops; tests in bulk
  (200), ≥ 90 % per class; red → green.
- Apex names approved by the owner in Phase 2: trigger `BookTrigger`, class `BookHandler`,
  test class `BookTriggerTest`. No other classes without asking.

## Work order

### Metadata creation rule (owner decision, branch 001)

`sf` generators where they run non-interactively (apex class/trigger, tab with `--directory`
ending in `/tabs`); layouts by hand at their standard path, validated by deploy. Edit the
existing `LibraryManager`. `Book__c` does not exist in `force-app/` today; if you find an
equivalent, stop and ask.

### 1. Object and fields — who creates them

Read the line `sf-admin verdict (task 01): …` in `.claude/status.md` → Key decisions.

- `yes` → invoke the Agent tool with `subagent_type: sf-admin` and **exactly** the
  assignment below (verbatim). When it returns, read every file and compare it with the
  assignment element by element; list every difference at Gate B. If something is wrong or
  missing, STOP and report to the owner — do not fix it yourself.
- `no` → the main agent writes exactly the same files by hand.
- Line missing or any other value → STOP and ask the owner.

> Create the custom object `Book__c` and its five custom fields in
> `force-app/main/default/objects/Book__c/`. Nothing else: no validation rules, no other
> objects, no layouts, tabs or permission sets; do not modify the global value sets.
>
> 1. `objects/Book__c/Book__c.object-meta.xml`: same elements and values as
>    `force-app/main/default/objects/Author__c/Author__c.object-meta.xml`, except `label`
>    «Libro», `pluralLabel` «Libros», `startsWith` Consonant, and `nameField` `label`
>    «Título» (`type` Text). Do NOT add `gender`.
> 2. `fields/Subtitle__c.field-meta.xml`: `label` «Subtítulo», `type` Text, `length` 255,
>    `required` false, `unique` false, `externalId` false, `trackTrending` false.
> 3. `fields/Synopsis__c.field-meta.xml`: `label` «Sinopsis», `type` LongTextArea, `length`
>    32768, `visibleLines` 10, `trackTrending` false.
> 4. `fields/Is_Comic__c.field-meta.xml`: `label` «Es cómic», `type` Checkbox,
>    `defaultValue` false, `trackTrending` false.
> 5. `fields/Tags__c.field-meta.xml`: `label` «Etiquetas», `type` MultiselectPicklist,
>    `visibleLines` 10, `required` false, `trackTrending` false, `valueSet` with
>    `valueSetName` `Tag` (the existing global value set; no local values).
> 6. `fields/Reading_Status__c.field-meta.xml`: `label` «Estado de lectura», `type`
>    Picklist, `required` true, `trackTrending` false, `valueSet` with `valueSetName`
>    `ReadingStatus` (the existing global value set; no local values; its default `Pending`
>    comes from the value set).
>
> Use the XML element order of the existing files in `force-app/main/default/objects/`.
> Report the files you created.

### 2. `BookHandler` and `BookTrigger` (TDD: `BookTriggerTest` first)

`sf apex generate class --name BookHandler --output-dir force-app/main/default/classes`:
`public with sharing class BookHandler` with exactly one public static method:

```apex
public static void trimAndRequireTitle(List<Book__c> newRecords) // Trigger.new, before insert/update
```

For each record: if `Name` is not null, store it trimmed (`String.trim()`); if the result
is blank (`String.isBlank`), `addError` on `Book__c.Name` with «El título es obligatorio.».
No query, no DML. Nothing else (no uniqueness, no defaulting of other fields).

`sf apex generate trigger --name BookTrigger --sobject Book__c --event "before insert,before update" --output-dir force-app/main/default/triggers`.
Body: one call `BookHandler.trimAndRequireTitle(Trigger.new);`.

### 3. Test class `BookTriggerTest` (written first, red → green)

`sf apex generate class --name BookTriggerTest --output-dir force-app/main/default/classes`;
`@IsTest private with sharing`, conventions of `HouseTriggerTest` (`Database.SaveResult`;
on rejection assert exactly one error and the exact message, and that the error fields
contain `Name`; `COUNT()` with `LIMIT 1000`). Methods:

- `insertWithoutTitleFails`: `null`, `''` and `'   '` → each rejected with exactly «El
  título es obligatorio.» on `Name`; no `Book__c` stored.
- `updateToBlankTitleFails`: a stored book updated to `'   '` → rejected with the same
  message; stored title unchanged.
- `titleIsStoredTrimmed`: « El Hobbit » is stored as «El Hobbit»; updating it to
  « El Silmarillion » stores «El Silmarillion».
- `innerSpacesAreKept`: «El Hobbit» (two spaces) is stored with both spaces.
- `sameTitleTwiceIsAllowed`: two books «Dune» and a third «dune» all save.
- `readingStatusDefaultsToPending`: a book inserted without `Reading_Status__c` is stored
  with `Pending`. **If it is stored empty, STOP and report to the owner** (do not add Apex
  defaulting).
- `clearingReadingStatusFails`: a stored book updated with `Reading_Status__c = null` →
  not saved (no assertion on the message); stored value still `Pending`.
- `isComicDefaultsToFalseAndIsIndependentOfTags`: a book without `Is_Comic__c` is stored
  `false`; a book with `Tags__c = 'Comic'` and `Is_Comic__c` false saves with both as sent;
  a book with `Is_Comic__c` true and no tags saves with both as sent.
- `bulkSameTitleAllSave`: 200 books titled «Libro» → 200 saved.
- `bulkRejectsOnlyBlankTitles`: 200 books, every even index with title `'  '` and every odd
  index « Libro N » → 100 rejected with the message, 100 saved with titles trimmed.

### 4. Layout

`force-app/main/default/layouts/Book__c-Book Layout.layout-meta.xml`: same structure as
`Author__c-Author Layout.layout-meta.xml` (section «Información», OneColumn, same `show…`
flags) with, in this order: `Name` (`Required`), `Subtitle__c` (`Edit`), `Is_Comic__c`
(`Edit`), `Reading_Status__c` (`Required`), `Tags__c` (`Edit`), `Synopsis__c` (`Edit`). No
`relatedLists` (the «Autores» list comes in task 04).

### 5. Tab

`sf schema generate tab --object Book__c --directory force-app/main/default/tabs --icon 55`.
Check the file has `<motif>Custom55: Books</motif>`.

### 6. Permission set `LibraryManager`

- `fieldPermissions` `Book__c.Is_Comic__c`, `Book__c.Subtitle__c`, `Book__c.Synopsis__c`,
  `Book__c.Tags__c`: readable `true`, editable `true`.
- **No** `fieldPermissions` for `Book__c.Reading_Status__c` (required field). If the deploy
  behaves differently, stop and report.
- `objectPermissions` `Book__c`: allowRead, allowCreate, allowEdit, allowDelete `true`;
  viewAllRecords, modifyAllRecords `false`.
- `tabSettings` `Book__c` → `Visible`.
- Each type contiguous, alphabetical inside its group. Do not touch existing entries.

### 7. Deploy

`sf project deploy start --source-dir force-app --target-org biblioteca` (owner approves).

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] Metadata created by sf-admin or by the main agent exactly as the `sf-admin verdict`
      line says; sf-admin's report (if used) and every difference listed at Gate B.
- [ ] Given a blank title (null, empty, spaces) on insert or update, then it is rejected
      with exactly one error «El título es obligatorio.» on `Name`.
- [ ] Given « El Hobbit », then the stored title is «El Hobbit»; inner spaces are kept.
- [ ] Given two books with the same title (any case), then both are saved.
- [ ] Given a book inserted via API without Estado de lectura, then it is stored as
      `Pending`; clearing it on update is rejected.
- [ ] «Es cómic» defaults to false and is independent of `Tags__c`.
- [ ] Bulk: 200 equal titles save; 200 mixed → only the 100 blank ones rejected.
- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-tests.sh` green (Apex tests in the org, ≥ 90 % per class; Jest if LWC).
- [ ] Deployed to `biblioteca` with no errors.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

**Owner verification (only if the behaviour can only be seen in the org or is configured by clicks):**

- [ ] App Launcher shows the «Libros» tab with the `Custom55: Books` icon.
- [ ] A new Libro form shows Título, Subtítulo, Es cómic, Estado de lectura, Etiquetas,
      Sinopsis in that order, with Estado de lectura pre-filled «Pendiente» and Es cómic
      unchecked; Etiquetas shows 10 lines.
- [ ] Saving a Libro with a blank Título shows «El título es obligatorio.».
- [ ] Two Libros with the same Título can both be saved.

<!-- If the owner-verification list is non-empty: after Gate B, set status.md to
     `On review` and STOP. Do NOT tick this task or advance the pointer until the owner
     confirms. "No, more X" reopens THIS task — never a new one. -->

## Out of scope for this task

- `Book_Author__c`, the «Autores» related list, the Autor delete block (task 04).
- Any change to the global value sets `Tag` / `ReadingStatus`, to `Author__c` or to existing
  objects and classes.
- Uniqueness of titles; linking «Es cómic» with tags; editions or copies.
- `docs/behaviour/` (task 05).
