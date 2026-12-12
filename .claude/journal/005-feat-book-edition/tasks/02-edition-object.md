# Task 02 — Edición (`Edition__c`): object, fields, rules, unique ISBN, tab, layout, access

Branch: feat/book-edition
Depends on: none (uses the existing `Collection__c` and global value sets `EditionType`,
`Language`)
Next: 03
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

Deliver `Edition__c` («Edición») end to end: object and fields, the four validation rules,
trimmed and required Name and a unique ISBN with its own message (`EditionTrigger` +
`EditionHandler`, tests first), the «Ediciones» tab, its layout and `LibraryManager` access.

## Context (spec slice)

- Goal of the feature: the library records Editions — concrete publications of one or
  several books (`Book__c`), linked N:M through Libro-Edición (`Book_Edition__c`, task 04).
  Data stays consistent: well-formed and unique ISBN, positive pages, collection number
  only with a collection.
- Existing: `Collection__c` («Colección», Name «Nombre», unique, `CollectionTrigger`), its
  layout `Collection__c-Collection Layout`; global value sets **unchanged**: `EditionType`
  (`Hardcover` «Tapa Dura», `Cartone` «Cartoné», `Pocket` «Bolsillo», `DeluxeEdition`
  «Edición de Lujo», `Ebook` «Digital»; none default) and `Language` (`Spanish` «Español»
  **default**, `English`, `French`, `Latin`, `Portuguese`).
- `Edition__c`: label «Edición», plural «Ediciones».

| Field (label)      | API name               | Type / rules                                                                                                                                                                                                                                                                              |
| ------------------ | ---------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Nombre             | `Name`                 | Standard Name, Text, required, **NOT unique** (two editions may share a name). On create/edit (UI or API) leading/trailing spaces are removed; if blank → not saved, «El nombre es obligatorio.» on Nombre (the platform does not reject a blank `Name` via API: it would save the Id).   |
| ISBN               | `ISBN__c`              | Text(13), Unique, optional (many editions may have none). Digits only, no hyphens or spaces. Valid: 10 chars (9 digits + a digit or uppercase `X`) or 13 digits. Anything else → format error. No check digit. Lowercase `x` → format error, not converted. The system never modifies it. |
| Páginas            | `Pages__c`             | Number(5,0), required (also via API). 0, negatives and decimals (only via API, which does not round) → «Las páginas deben ser un número entero mayor que 0.» on Páginas. The system rounds nothing.                                                                                       |
| URL de portada     | `Cover_URL__c`         | URL, optional, no default.                                                                                                                                                                                                                                                                |
| Tipo de edición    | `Edition_Type__c`      | Picklist bound to global value set `EditionType`. Required, no default.                                                                                                                                                                                                                   |
| Idiomas            | `Languages__c`         | Multi-select picklist bound to global value set `Language`. Optional. Default: the set's own default (`Spanish`). 5 visible lines.                                                                                                                                                        |
| Colección          | `Collection__c`        | Lookup to `Collection__c`, optional, delete constraint Restrict. Relationship `Editions`, related list label «Ediciones».                                                                                                                                                                 |
| Nº en la colección | `Collection_Number__c` | Number(6,0). Not unique, gaps allowed (1, 2, 7). Optional with a collection. Two validation rules (never both at once): without collection it must be empty; with collection, if filled, an integer > 0.                                                                                  |

### Unique ISBN with own message (owner decision)

- On creating an edition or changing its ISBN (UI or API), `EditionHandler` checks whether
  another edition (in the org or in the same batch) has the same ISBN; if so, not saved and
  «Ya existe una edición con ese ISBN.» on ISBN. In one load with two editions with the
  same ISBN, the first is saved and the next rejected. An edition without ISBN is compared
  with nothing. Editing other fields does not re-check.
- Only a **well-formed** ISBN is checked for repetition: a malformed one gets only the
  format error (Salesforce keeps one error per field).
- The Unique flag of `ISBN__c` stays as a safety net (`DUPLICATE_VALUE`).

### Errors: exact texts and expected `StatusCode`

| Case                                                                                 | Field                  | Message                                                                                                            | `StatusCode`                        |
| ------------------------------------------------------------------------------------ | ---------------------- | ------------------------------------------------------------------------------------------------------------------ | ----------------------------------- |
| ISBN malformed (rule `ISBN_Format`)                                                  | `ISBN__c`              | «El ISBN debe tener 10 caracteres (9 dígitos y un dígito o una X al final) o 13 dígitos, sin guiones ni espacios.» | `FIELD_CUSTOM_VALIDATION_EXCEPTION` |
| ISBN repeated (`EditionHandler`)                                                     | `ISBN__c`              | «Ya existe una edición con ese ISBN.»                                                                              | `FIELD_CUSTOM_VALIDATION_EXCEPTION` |
| Pages 0, negative or decimal (`Pages_Positive_Integer`)                              | `Pages__c`             | «Las páginas deben ser un número entero mayor que 0.»                                                              | `FIELD_CUSTOM_VALIDATION_EXCEPTION` |
| Pages empty / Edition type empty (platform required)                                 | that field             | standard required message                                                                                          | `REQUIRED_FIELD_MISSING`            |
| Number without collection (`Collection_Number_Requires_Collection`)                  | `Collection_Number__c` | «El nº en la colección solo se puede indicar si la edición pertenece a una colección.»                             | `FIELD_CUSTOM_VALIDATION_EXCEPTION` |
| Number 0, negative or decimal with collection (`Collection_Number_Positive_Integer`) | `Collection_Number__c` | «El nº en la colección debe ser un número entero mayor que 0.»                                                     | `FIELD_CUSTOM_VALIDATION_EXCEPTION` |
| Blank name (`EditionHandler`)                                                        | `Name`                 | «El nombre es obligatorio.»                                                                                        | `FIELD_CUSTOM_VALIDATION_EXCEPTION` |
| Unique flag hit without going through the check                                      | —                      | platform message                                                                                                   | `DUPLICATE_VALUE`                   |

### Tab, layout, permissions (owner decision)

- Tab «Ediciones» for `Edition__c`, icon `Custom46: Stamp`.
- Edition layout: section «Información» with, in this order, Nombre (required), ISBN,
  Páginas (required), Tipo de edición (required), Idiomas, URL de portada, Colección, Nº en
  la colección. (The related list «Libros» is added in task 04, when `Book_Edition__c`
  exists.)
- `LibraryManager`: create, read, edit, delete on `Edition__c`; read and edit on the
  optional new fields (ISBN, URL de portada, Idiomas, Colección, Nº en la colección); tab
  Ediciones visible. Required fields (`Pages__c`, `Edition_Type__c`) carry no field
  permission (as in the rest of the project).

### Project rules that apply

- Apex names approved by the owner: trigger `EditionTrigger`, class `EditionHandler`, tests
  in `EditionTriggerTest`. No other classes without asking.
- No `gender` on objects (org `en_US`). Messages custom, Spanish, non-technical.
- Apex: `with sharing`; queries with `WHERE` and `WITH USER_MODE`; no SOQL/DML in loops.
  Tests in bulk (200), ≥ 90 % per class, red → green. Only `test-writer` writes tests.
- Salesforce keeps only ONE error per field: never two errors on the same field.
- Metadata: `sf` generators when they run non-interactively (apex class/trigger, tab);
  otherwise hand-written XML at the standard path, validated by deploy.
- `sf-admin verdict (task 01): yes` in `status.md` → sf-admin writes objects, fields and
  validation rules (assignments below, verbatim).

## Work order

`Edition__c` is not committed in `force-app/` today. A first attempt at this task (stopped at
the red) left uncommitted on disk `force-app/main/default/objects/Edition__c/` (object +
seven fields, from sf-admin assignment A) and `EditionTriggerTest` (+ `-meta.xml`). Those
are this task's own files, not an equivalent: in step 1, do NOT invoke sf-admin again;
compare the existing files with assignment A element by element instead (differences at
Gate B; wrong or missing → STOP). Any other `Edition__c` file or equivalent object → STOP
and ask.

### 1. Object and fields — sf-admin (assignment A)

Read the line `sf-admin verdict (task 01): …` in `.claude/status.md`. `yes` → invoke the
Agent tool with `subagent_type: sf-admin` and exactly assignment A below (verbatim). Any
other value or line missing → STOP and ask the owner. When it returns, read every file and
compare it with the assignment element by element; list every difference at Gate B. If
something is wrong or missing, STOP and report — do not fix it yourself.

> **Assignment A.** Create the custom object `Edition__c` and its seven custom fields in
> `force-app/main/default/objects/Edition__c/`. Nothing else: no validation rules, no
> global value sets, no other objects, layouts, tabs or permission sets.
>
> 1. `Edition__c.object-meta.xml`: same elements and values as
>    `force-app/main/default/objects/Collection__c/Collection__c.object-meta.xml`, except
>    `label` «Edición», `pluralLabel` «Ediciones», `startsWith` Vowel. `nameField`: `label`
>    «Nombre», `type` Text. Do NOT add `gender`.
> 2. `fields/ISBN__c.field-meta.xml`: `label` «ISBN», `type` Text, `length` 13, `unique`
>    true, `caseSensitive` false, `externalId` false, `required` false, `trackTrending`
>    false.
> 3. `fields/Pages__c.field-meta.xml`: `label` «Páginas», `type` Number, `precision` 5,
>    `scale` 0, `required` true, `unique` false, `externalId` false, `trackTrending` false.
> 4. `fields/Cover_URL__c.field-meta.xml`: `label` «URL de portada», `type` Url,
>    `required` false, `externalId` false, `trackTrending` false. No default value.
> 5. `fields/Edition_Type__c.field-meta.xml`: `label` «Tipo de edición», `type` Picklist,
>    `required` true, `trackTrending` false, `valueSet` with `valueSetName` `EditionType`
>    (same shape as `objects/Book__c/fields/Reading_Status__c.field-meta.xml`). No default.
> 6. `fields/Languages__c.field-meta.xml`: `label` «Idiomas», `type` MultiselectPicklist,
>    `required` false, `trackTrending` false, `valueSet` with `valueSetName` `Language`,
>    `visibleLines` 5 (same shape as `objects/Book__c/fields/Tags__c.field-meta.xml`).
> 7. `fields/Collection__c.field-meta.xml`: `label` «Colección», `type` Lookup,
>    `referenceTo` `Collection__c`, `relationshipName` `Editions`, `relationshipLabel`
>    «Ediciones», `required` false, `deleteConstraint` Restrict, `trackTrending` false
>    (same shape as `objects/Book__c/fields/Saga__c.field-meta.xml`).
> 8. `fields/Collection_Number__c.field-meta.xml`: `label` «Nº en la colección», `type`
>    Number, `precision` 6, `scale` 0, `required` false, `unique` false, `externalId`
>    false, `trackTrending` false (same shape as
>    `objects/Book__c/fields/Saga_Number__c.field-meta.xml`).
>
> Use the XML element order of the existing files in `force-app/main/default/objects/`.
> Report the files you created.

### 2. Permission set `LibraryManager`: object and field access (before the tests)

Why here (re-planning, 2026-12-12): with only the step-1 metadata, the tests could not
insert `Edition__c`: 17 of 19 failed with `CANNOT_INSERT_UPDATE_ACTIVATE_ENTITY` «fields
being inaccessible on Sobject Edition__c» (`ISBN__c`, `Collection__c`,
`Collection_Number__c`: only optional fields, never the required `Pages__c` /
`Edition_Type__c`), and `validIsbnsSave` failed with `QueryException: Variable does not
exist: tmpVar1` (SOQL filter on `ISBN__c`). The working hypothesis, NOT yet confirmed, is
that no field permission exists yet for the new optional fields. The field access therefore
goes in before the red.

Edit `force-app/main/default/permissionsets/LibraryManager.permissionset-meta.xml`:

- `objectPermissions` `Edition__c`: allowCreate, allowDelete, allowEdit, allowRead `true`;
  modifyAllRecords, viewAllRecords `false`.
- `fieldPermissions` editable `true`, readable `true` for `Edition__c.Collection_Number__c`,
  `Edition__c.Collection__c`, `Edition__c.Cover_URL__c`, `Edition__c.ISBN__c`,
  `Edition__c.Languages__c`. None for `Pages__c` or `Edition_Type__c` (required fields: the
  platform refuses field permissions on them; they are always readable and editable with
  object access).
- **No** `tabSettings` yet: the tab does not exist until step 6, and a `tabSettings` entry
  pointing to a missing tab fails the deploy. It is added in step 6.
- Alphabetical inside each group; do not touch existing entries.

### 3. Tests first — `test-writer`

**If `force-app/main/default/classes/EditionTriggerTest.cls` (+ `-meta.xml`) already
exists** (written by `test-writer` in the first attempt at this task, never committed): do
NOT invoke `test-writer` again and do NOT edit it. Run `scripts/gates/run-tests.sh` (per
`.claude/instructions/gates.md`) to get the red and judge it with the rules below.

**Otherwise:** no stub is needed (tests act through DML only). Invoke
`@agent-test-writer` (Agent tool, `subagent_type: test-writer`) with this task file path. It
creates `EditionTriggerTest` (+ `-meta.xml`) and returns the red.

In both cases, STOP and report to the owner (do not fix anything, do not ask `test-writer`
to change the tests) if: `test-writer` stops; the red is missing; any `EditionTriggerTest`
failure is not an assertion failure (in particular, `fields being inaccessible` or
`Variable does not exist: tmpVar…` still appearing means the hypothesis of step 2 is wrong);
or any test outside `EditionTriggerTest` fails.

Contract. Conventions of the existing trigger tests: `Database.SaveResult` with
`allOrNone` false; on rejection assert exactly one error, its `StatusCode`, that its fields
contain the field named in the errors table, and the exact message where the table gives
one; check stored values by re-querying. A valid edition needs `Name`, `Pages__c` and
`Edition_Type__c` (e.g. `Pocket`). A collection needs a unique `Name`.

- `nameIsTrimmed`: Name `'  Cien años de soledad  '` → stored `'Cien años de soledad'`.
- `blankNameIsRejected`: Name `'   '` → rejected on `Name` with «El nombre es obligatorio.».
- `sameNameIsAllowed`: two editions named «Cien años de soledad» → both saved.
- `validIsbnsSave`: `'8437604947'`, `'843760494X'`, `'9788437604947'` → saved, stored
  exactly as written.
- `malformedIsbnIsRejected`: each of `'843760494x'`, `'84-376-0494-7'` (13 characters: it must fit in the field),
  `'97884376049'` (11 digits), `'978843760494 '` (trailing space), `'84376049X7'` (X not
  last) → rejected on `ISBN__c` with exactly the format message.
- `editionsWithoutIsbnAreAllowed`: two editions with no ISBN → both saved.
- `duplicateIsbnIsRejected`: E1 `'9788497592208'` saved; E2 same ISBN → rejected on
  `ISBN__c` with «Ya existe una edición con ese ISBN.» (not `DUPLICATE_VALUE`).
- `changingIsbnToTakenOneIsRejected`: E1 `'9788497592208'`, E2 `'9788437604947'`; update
  E2's ISBN to E1's → rejected with the duplicate message; E2 keeps its ISBN.
- `editingOtherFieldsSaves`: edition with ISBN; update only `Pages__c` → saved.
- `malformedDuplicateIsbnShowsOnlyFormatError`: one batch of two editions both
  `'843760494x'` → each rejected with exactly one error, the format message.
- `pagesMustBePositiveInteger`: `Pages__c` 0, -5 and 2.5 → each rejected on `Pages__c` with
  «Las páginas deben ser un número entero mayor que 0.».
- `pagesAreRequired`: no `Pages__c` → `REQUIRED_FIELD_MISSING`.
- `editionTypeIsRequired`: no `Edition_Type__c` → `REQUIRED_FIELD_MISSING`.
- `languagesDefaultToSpanish`: inserted without `Languages__c` → stored `'Spanish'`.
- `collectionNumberWithoutCollectionIsRejected`: no collection, number 3 → rejected on
  `Collection_Number__c` with «El nº en la colección solo se puede indicar si la edición
  pertenece a una colección.».
- `collectionNumberMustBePositiveInteger`: with collection, number 0, -1 and 1.5 → each
  rejected on `Collection_Number__c` with «El nº en la colección debe ser un número entero
  mayor que 0.».
- `collectionNumberIsOptionalAndNotUnique`: in one collection, editions with no number, 1,
  2, 7 and 2 again → all saved.
- `bulkDistinctIsbnsSave`: 200 editions with distinct 13-digit ISBNs → 200 saved.
- `bulkRejectsLaterDuplicateIsbnOnly`: 200 editions, distinct ISBNs except index 199
  repeats index 0's → index 0 saved, index 199 rejected with the duplicate message, 199
  stored.

**Expected to pass already at red** (platform behaviour delivered by the metadata of steps
1–2):
`nameIsTrimmed`, `sameNameIsAllowed`, `validIsbnsSave`, `editionsWithoutIsbnAreAllowed`,
`editingOtherFieldsSaves`, `pagesAreRequired`, `editionTypeIsRequired`,
`languagesDefaultToSpanish`, `collectionNumberIsOptionalAndNotUnique`,
`bulkDistinctIsbnsSave`. Every other new test must be red on assertions; if any of them is
green, STOP and report.

Note (owner, 2026-12-12, confirmed at the red): Salesforce already removes leading/trailing
spaces from `Name` on DML, so `nameIsTrimmed` is green before `EditionHandler` exists.
`trimAndRequireName` is still required (blank Name → «El nombre es obligatorio.»).

### 4. Validation rules — sf-admin (assignment B), after the red

Same procedure as step 1, with exactly this assignment:

> **Assignment B.** Create four validation rules on `Edition__c` in
> `force-app/main/default/objects/Edition__c/validationRules/`, one file each,
> `<Name>.validationRule-meta.xml`, all `active` true, no `description`. Formulas and
> messages exactly as written (the messages are Spanish; keep every accent and
> punctuation mark). Nothing else.
>
> 1. `ISBN_Format` — `errorConditionFormula`:
>    `AND(NOT(ISBLANK(ISBN__c)), NOT(REGEX(ISBN__c, "([0-9]{9}[0-9X])|([0-9]{13})")))`;
>    `errorDisplayField` `ISBN__c`; `errorMessage` «El ISBN debe tener 10 caracteres (9
>    dígitos y un dígito o una X al final) o 13 dígitos, sin guiones ni espacios.»
> 2. `Pages_Positive_Integer` — `AND(NOT(ISBLANK(Pages__c)), OR(Pages__c <= 0, Pages__c <> FLOOR(Pages__c)))`;
>    `errorDisplayField` `Pages__c`; `errorMessage` «Las páginas deben ser un número entero
>    mayor que 0.»
> 3. `Collection_Number_Requires_Collection` —
>    `AND(ISBLANK(Collection__c), NOT(ISBLANK(Collection_Number__c)))`;
>    `errorDisplayField` `Collection_Number__c`; `errorMessage` «El nº en la colección solo
>    se puede indicar si la edición pertenece a una colección.»
> 4. `Collection_Number_Positive_Integer` —
>    `AND(NOT(ISBLANK(Collection__c)), NOT(ISBLANK(Collection_Number__c)), OR(Collection_Number__c <= 0, Collection_Number__c <> FLOOR(Collection_Number__c)))`;
>    `errorDisplayField` `Collection_Number__c`; `errorMessage` «El nº en la colección debe
>    ser un número entero mayor que 0.»
>
> Report the files you created.

### 5. `EditionHandler` and `EditionTrigger`

`sf apex generate class --name EditionHandler --output-dir force-app/main/default/classes`:
`public with sharing class EditionHandler` with exactly two public static methods:

```apex
// Trims Name; blank → addError on Edition__c.Name «El nombre es obligatorio.».
public static void trimAndRequireName(List<Edition__c> newRecords)

// Rejects a well-formed ISBN already used by another edition (batch or database).
public static void enforceUniqueIsbn(
  List<Edition__c> newRecords,   // Trigger.new (before insert / before update)
  Map<Id, Edition__c> oldMap     // Trigger.oldMap (null on insert)
)
```

`enforceUniqueIsbn`:

1. A record is **checked** if `ISBN__c` is not blank, it matches exactly
   `([0-9]{9}[0-9X])|([0-9]{13})` (`Pattern.matches`, whole string, case-sensitive — the
   same pattern as rule `ISBN_Format`), and it is an insert (`oldMap == null`) or its
   `ISBN__c` differs from the old record's. Never modify `ISBN__c`.
2. Batch: the first checked record with an ISBN wins; each later one gets `addError` on
   `Edition__c.ISBN__c` «Ya existe una edición con ese ISBN.».
3. Database: one query
   `SELECT ISBN__c FROM Edition__c WHERE ISBN__c IN :isbns AND Id NOT IN :checkedIds WITH USER_MODE`
   (`checkedIds` = Ids of checked records that have one); each winner whose ISBN is
   returned gets the same `addError`. No query when nothing is checked.

`sf apex generate trigger --name EditionTrigger --sobject Edition__c --event "before insert,before update" --output-dir force-app/main/default/triggers`.
Body, in this order:
`EditionHandler.trimAndRequireName(Trigger.new);` then
`EditionHandler.enforceUniqueIsbn(Trigger.new, Trigger.oldMap);`.

### 6. Tab (and its `LibraryManager` tab setting)

`sf schema generate tab --object Edition__c --icon 46 --directory force-app/main/default/tabs`
(announce it). Expected `force-app/main/default/tabs/Edition__c.tab-meta.xml` with the same
elements as `Book__c.tab-meta.xml`: `customObject` true, `motif` `Custom46: Stamp`. If the
motif differs or the generator writes other elements, STOP and report.

Then add to `LibraryManager` `tabSettings` `Edition__c` `Visible`, alphabetical among the
existing `tabSettings`; do not touch existing entries.

### 7. Layout

`force-app/main/default/layouts/Edition__c-Edition Layout.layout-meta.xml`, same structure
as `Collection__c-Collection Layout.layout-meta.xml` (one section «Información»,
`OneColumn`, same `show…` elements), with `layoutItems` in this order: `Name` Required,
`ISBN__c` Edit, `Pages__c` Required, `Edition_Type__c` Required, `Languages__c` Edit,
`Cover_URL__c` Edit, `Collection__c` Edit, `Collection_Number__c` Edit. No related lists.

### 8. Deploy

`sf project deploy start --source-dir force-app --target-org biblioteca` (owner approves).

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] sf-admin assignments A and B delivered exactly; every difference listed at Gate B.
- [ ] Name trimmed; blank Name rejected with «El nombre es obligatorio.» on Name; equal
      names allowed.
- [ ] ISBN: the three valid forms save unchanged; every malformed form (incl. lowercase
      `x`) gets exactly one error, the format message, on `ISBN__c`; no ISBN allowed twice.
- [ ] Given an edition with ISBN I, when another edition is created with I or changed to I
      (single or later in a 200 batch), then it is rejected with «Ya existe una edición con
      ese ISBN.» on `ISBN__c` (`FIELD_CUSTOM_VALIDATION_EXCEPTION`, never
      `DUPLICATE_VALUE`); a malformed duplicate shows only the format error.
- [ ] Pages 0 / negative / decimal rejected with the pages message; Pages and Tipo de
      edición missing → `REQUIRED_FIELD_MISSING`; Idiomas defaults to `Spanish`.
- [ ] Collection number: without collection → requires-collection message; with collection
      0 / negative / decimal → positive-integer message; empty, gaps and repeats allowed.
- [ ] Permission set, tab and layout match steps 2, 6 and 7 (diff reviewed).
- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-tests.sh` green (Apex tests in the org, ≥ 90 % per class; Jest if LWC).
- [ ] Deployed to `biblioteca` with no errors.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

**Owner verification (only if the behaviour can only be seen in the org or is configured by clicks):**

Give the owner this script at Gate B (hard-reload the page first: Cmd + Shift + R). The
agent does not create these records.

- [ ] Tab «Ediciones» exists (stamp icon). New edition form shows section «Información»
      with Nombre, ISBN, Páginas, Tipo de edición, Idiomas, URL de portada, Colección, Nº
      en la colección in that order; Nombre, Páginas and Tipo de edición marked required;
      Idiomas shows 5 lines with «Español» preselected.
- [ ] Create «Cien años de soledad», ISBN `9788497592208`, Páginas 471, Tipo «Bolsillo» →
      saves.
- [ ] Create «Cien años de soledad» again, no ISBN, Páginas 496, Tipo «Cartoné» → saves
      (same name, no ISBN). Create «Rayuela», no ISBN, Páginas 736, Tipo «Tapa Dura» →
      saves (second edition without ISBN).
- [ ] Create «La sombra del viento», ISBN `9788497592208`, Páginas 576, Tipo «Bolsillo» →
      «Ya existe una edición con ese ISBN.» on ISBN.
- [ ] Same form with ISBN `84-376-0494-7` → format message on ISBN; with `843760494x`
      → format message; create «Ficciones», ISBN `843760494X`, Páginas 224, Tipo
      «Bolsillo» → saves.
- [ ] Edit «Rayuela»: Páginas 0 → «Las páginas deben ser un número entero mayor que 0.» on
      Páginas.
- [ ] Edit «Rayuela»: Nº en la colección 12, no Colección → «El nº en la colección solo se
      puede indicar si la edición pertenece a una colección.». Create (or reuse) the
      colección «Austral»; set Colección «Austral», Nº 0 → «El nº en la colección debe ser
      un número entero mayor que 0.»; Nº 12 → saves.
- [ ] The user with `LibraryManager` sees the tab and can create, edit and delete editions.

<!-- If the owner-verification list is non-empty: after Gate B, set status.md to
     `On review` and STOP. Do NOT tick this task or advance the pointer until the owner
     confirms. "No, more X" reopens THIS task — never a new one. -->

## Out of scope for this task

- `Book_Edition__c`, the «Libros» related list on the Edition layout (task 04).
- The «Ediciones» related list on Colección and the collection delete block (task 03): until
  task 03, deleting a collection with editions fails with the platform's Restrict error.
- Any change to `Collection__c`, `CollectionTrigger`, `EditionType`, `Language`.
- Using `Default_Cover`; Lightning record pages; LWC.
- Behaviour on restore from the recycle bin (documented in task 07).
- `docs/behaviour/` (task 07).
