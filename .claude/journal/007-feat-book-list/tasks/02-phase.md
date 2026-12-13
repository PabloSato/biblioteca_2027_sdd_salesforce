# Task 02 — Fase (`Book_List_Phase__c`): name unique in the list, order integer > 0 unique in the list

Branch: feat/book-list
Depends on: 01 (`Book_List__c`, its layout `Book_List__c-Book List Layout`, `LibraryManager` entries)
Next: 03
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

Deliver `Book_List_Phase__c` («Fase») end to end: object and fields, system-maintained
`Unique_Key__c` and `Order_Key__c`, required and trimmed name unique in its list (via
`LocationHandler`, unchanged), order integer > 0 unique in its list (new shared class
`BookListNumbering`), all through `BookListPhaseTrigger` (tests first); tab «Fases»,
layout, related list «Fases» on the Lista and `LibraryManager` access.

## Context (spec slice)

- Feature goal: book lists (`Book_List__c`, «Lista», task 01: text `Name` unique in the
  app, `Description__c`, `Version__c`) are ordered sequences of books. A phase is an
  ordered block of a list; it groups books (task 04) but does not order them. No layer is
  mandatory: a list may have no phases.
- `Book_List_Phase__c`: label «Fase», plural «Fases» (= tab). Searchable and reportable; no
  activities, no history. Sharing controlled by parent.

| Field (label)  | API name         | Type / rules                                                                                                    |
| -------------- | ---------------- | --------------------------------------------------------------------------------------------------------------- |
| Nombre         | `Name`           | Text name field, label «Nombre». Required, unique inside the list (see below).                                  |
| Lista          | `Book_List__c`   | Master-detail to `Book_List__c`, **not reparentable**. Relationship `Phases`, related list «Fases» on the list. |
| Orden          | `Order__c`       | Number(6,0), required (platform), integer > 0, unique inside the list (see below).                              |
| Descripción    | `Description__c` | Long text area, optional. Length 32768, 10 visible lines.                                                       |
| Clave única    | `Unique_Key__c`  | Text(100), Unique, case-sensitive. List Id `                                                                    | ` name lowercased and trimmed.                |
| Clave de orden | `Order_Key__c`   | Text(100), Unique, case-sensitive. List Id `                                                                    | `order as an integer without decimals (e.g.`… | 3`). |

### Name (owner decision: like the locations — room, bookcase, shelf)

- Leading/trailing spaces removed; blank → not saved, «El nombre es obligatorio.» on
  `Name`.
- Another phase of the **same list** with the same name → not saved, «Ya existe una fase
  con ese nombre en esta lista.» on `Name`. Comparison ignores case and leading/trailing
  spaces; **accents and inner spaces count** («Iniciación» and «Iniciacion» can coexist in
  the same list). In different lists the name can repeat. A phase, a lane and a thread of
  the same list can share a name (different objects; lanes and threads come in task 03).
- If one load brings two equal names in the same list, the first is saved and the next
  rejected. Checked again on edit.

### Order (owner decision)

- Integers from 1 to 999 999 only. A 0, a negative or a number with decimals → not saved,
  «El orden debe ser un número entero mayor que 0.» on `Order__c`, also by API. Not rounded:
  3.5 by API is rejected, not turned into 4. (A value with zero decimals such as 3.0 is the
  integer 3 and is valid.)
- Another phase of the same list with the same order → not saved, «Ya existe una fase con
  ese orden en esta lista.» on `Order__c`. In different lists the order can repeat. If one
  load brings two equal orders in the same list, the first is saved and the next rejected.
- One error per field (Salesforce keeps only one): an invalid order is NOT checked as
  repeated. Errors on different fields (e.g. repeated name and invalid order) are shown
  together.
- Missing order → the platform's generic required-field error (no own message).
- To insert a phase between two others the owner renumbers by hand; no automatic
  renumbering.

### Keys (owner decision: project pattern)

- `Unique_Key__c` and `Order_Key__c`: text fields marked Unique (case-sensitive), filled by
  the system on every save; any value typed by hand or loaded by API is overwritten. The
  Unique flag is only a safety net: rejections are made by the app with the messages above.
  Ids are 18 characters.
- If a part of the key is missing, or the number is not valid, the key is left empty.

### What can change after creation (owner decision)

- The list cannot be changed (master-detail not reparentable: to correct it, delete and
  create again). Name, order and description can change and are checked again on save.

### Layout, tab, permissions (owner decision)

- Layout «Fase»: section «Información» with, in order: Nombre, Lista, Orden, Descripción.
  No layout shows the keys.
- Lista layout: related list «Fases» with columns Nombre, Orden (row order: platform's, no
  custom sort).
- Tab «Fases», icon `Custom26: Flag`, `Visible` in `LibraryManager`.
- `LibraryManager`: create, read, edit, delete on `Book_List_Phase__c`, no view all /
  modify all. `Description__c` read and edit; `Unique_Key__c`, `Order_Key__c` read-only;
  `Name`, `Book_List__c`, `Order__c` (required / master-detail) carry no field permission.

### Project rules that apply

- Apex names approved by the owner for this task: trigger `BookListPhaseTrigger`, class
  `BookListNumbering`, tests in `BookListPhaseTriggerTest`. `LocationHandler` is reused
  **unchanged**. No other classes.
- API names in English, labels in Spanish. No `gender` (org `en_US`).
- Messages custom, Spanish. Apex `with sharing` / `inherited sharing`, queries with `WHERE`
  and `WITH USER_MODE` / `AccessLevel.USER_MODE`, no SOQL/DML in loops. Bulk tests (200),
  ≥ 90 % per class, red → green. Only `test-writer` writes tests.
- Salesforce keeps only ONE error per field: never design two errors on the same field.
- Apex DML does NOT round Number fields to their scale (branch 004): a 3.5 reaches the
  trigger as 3.5.
- Apex `!=` / `==` on Strings ignore case: use `equals()` when comparing keys.
- `sf-admin verdict (task 01): yes` in `.claude/status.md` → sf-admin writes object and
  fields. Tabs: `sf schema generate tab`, `--directory` ending in `/tabs`; `tabSettings`
  goes with its tab. Deploy warnings `<Name>__gvs ... not found` are harmless.
  Retrieve-to-verify with `--target-metadata-dir <scratchpad>/<dir> --unzip`.
- «fields being inaccessible» on new optional fields is fixed by having the field
  permissions in `LibraryManager` before the tests (branch 005) — that is why step 2 comes
  before step 3. Updates in tests: see `.claude/agents/test-writer.md` § Known platform
  traps.
- `guard-bash.py` blocks shell commands mentioning a test class name. Run the gates exactly
  as `.claude/instructions/gates.md` says.

## Work order

`BookListNumbering` does not exist in `force-app/` today; if you find an equivalent, STOP
and ask. **Re-plan 2026-12-13:** steps 1 and 2 are already on disk (uncommitted):
`force-app/main/default/objects/Book_List_Phase__c/` and the `LibraryManager` entries of
step 2. Do not redo them: check them against steps 1 and 2 (list differences at Gate B)
and continue at step 3.

### 1. Object and fields — sf-admin

Read the line `sf-admin verdict (task 01): …` in `.claude/status.md`. `yes` → invoke the
Agent tool with `subagent_type: sf-admin` and exactly the assignment below (verbatim). Any
other value or missing → STOP and ask. Compare every file with the assignment element by
element and list differences at Gate B; if wrong or missing, STOP and report.

> Create the custom object `Book_List_Phase__c` and its five custom fields in
> `force-app/main/default/objects/Book_List_Phase__c/`. Nothing else: no validation rules,
> no other objects, layouts, tabs or permission sets.
>
> 1. `Book_List_Phase__c.object-meta.xml`: same elements and values as
>    `force-app/main/default/objects/Book_List__c/Book_List__c.object-meta.xml`, except
>    `label` «Fase», `pluralLabel` «Fases» and `sharingModel` ControlledByParent
>    (`nameField` label «Nombre», type Text; `startsWith` Consonant). Do NOT add `gender`.
> 2. `fields/Book_List__c.field-meta.xml`: `fullName` `Book_List__c`, `label` «Lista»,
>    `referenceTo` `Book_List__c`, `relationshipLabel` «Fases», `relationshipName`
>    `Phases`, `relationshipOrder` 0, `reparentableMasterDetail` false, `trackTrending`
>    false, `type` MasterDetail, `writeRequiresMasterRead` false (same shape as
>    `force-app/main/default/objects/Book_Edition__c/fields/Edition__c.field-meta.xml`).
> 3. `fields/Order__c.field-meta.xml`: `fullName` `Order__c`, `externalId` false, `label`
>    «Orden», `precision` 6, `required` true, `scale` 0, `trackTrending` false, `type`
>    Number, `unique` false (same shape as
>    `force-app/main/default/objects/Edition__c/fields/Pages__c.field-meta.xml`).
> 4. `fields/Description__c.field-meta.xml`: identical to
>    `force-app/main/default/objects/Book_List__c/fields/Description__c.field-meta.xml`
>    (label «Descripción», LongTextArea, length 32768, visibleLines 10).
> 5. `fields/Unique_Key__c.field-meta.xml`: identical to
>    `force-app/main/default/objects/Room__c/fields/Unique_Key__c.field-meta.xml` (label
>    «Clave única», Text, length 100, unique true, caseSensitive true, externalId false,
>    required false, trackTrending false).
> 6. `fields/Order_Key__c.field-meta.xml`: same as item 5 with `fullName` `Order_Key__c`
>    and `label` «Clave de orden».
>
> Use the XML element order of the existing files. Report the files you created.

### 2. Permission set `LibraryManager` — object and field entries (before the tests)

`force-app/main/default/permissionsets/LibraryManager.permissionset-meta.xml` (ASCII order,
as the file already is; do not touch existing entries; same element order as existing
entries). `Book_List_Phase__c` sorts **before** `Book_List__c` (`P` < `_`).

- `fieldPermissions`, placed after `Book_Edition__c.Unique_Key__c` and before
  `Book_List__c.Description__c`, in this order:
  `Book_List_Phase__c.Description__c` (editable `true`, readable `true`),
  `Book_List_Phase__c.Order_Key__c` (editable `false`, readable `true`),
  `Book_List_Phase__c.Unique_Key__c` (editable `false`, readable `true`).
- `objectPermissions` `Book_List_Phase__c`: allowCreate, allowDelete, allowEdit, allowRead
  `true`; modifyAllRecords, viewAllRecords `false` — after `Book_Edition__c`, before
  `Book_List__c`.
- No `tabSettings` yet (step 6).

### 3. Tests first — `test-writer`

No stub needed (DML only). Invoke `@agent-test-writer` (Agent tool,
`subagent_type: test-writer`) with this task file path. It creates
`BookListPhaseTriggerTest` (+ `-meta.xml`) and returns the red.

**Already done (re-plan 2026-12-13):** steps 1 and 2 are on disk and `BookListPhaseTriggerTest`
already exists with the 26 methods below. Its first red failed in four tests
(`renameToExistingNameIsRejected`, `changeOrderToExistingIsRejected`,
`changeOrderToFreeValueSucceeds`, `updateWithoutChangesSucceeds`) with
`CANNOT_INSERT_UPDATE_ACTIVATE_ENTITY` «fields being inaccessible… Book_List__c», because
they update the instance returned by the insert helper. The owner authorises test-writer to
fix **only the construction** of those updates: each updated record is built as
`new Book_List_Phase__c(Id = …, <changed field>)`, per test-writer § Known platform traps.
Assertions, inputs and method names do not change; no other method changes. Then re-run
the red. Before running the gate, the main agent reads the test file against the traps
list (CLAUDE.md step 2). STOP and report (do not
fix, do not ask `test-writer` to change the tests, do not change permissions) if: it stops;
the red is missing; any failure is not an assertion failure (for example `fields being
inaccessible`, in particular in `manualKeysAreOverwritten`, which writes the read-only
keys); a test does not match the expected-red table; or any test of another class fails.

Contract (conventions of the existing `RoomTriggerTest`: `Database.SaveResult` with
`allOrNone` false; on a single rejection exactly one error,
`FIELD_CUSTOM_VALIDATION_EXCEPTION`, fields contain the named field, exact message;
re-query stored values). A list needs only `Name`. A phase needs `Name`, `Book_List__c`,
`Order__c`.

Name:

- `nameIsTrimmed`: « Iniciación » → stored «Iniciación».
- `blankNameIsRejected`: `Name` null, `''`, `'   '` → each rejected with «El nombre es
  obligatorio.» on `Name`.
- `duplicateNameInListIsRejected`: list L has phase «Iniciación» (order 1); insert
  «INICIACIÓN» (order 2) in L → rejected with «Ya existe una fase con ese nombre en esta
  lista.» on `Name` (not `DUPLICATE_VALUE`).
- `accentsCount`: L has «Iniciación»; insert «Iniciacion» in L → saved.
- `innerSpacesCount`: L has «Fase uno»; insert «Fase uno» in L → saved.
- `sameNameInOtherListIsAllowed`: «Iniciación» in L1 and in L2 → both saved.
- `renameToExistingNameIsRejected`: L has «Uno» and «Dos»; update «Dos» to «uno» →
  rejected with the name message; still «Dos».
- `uniqueKeyIsListPipeLowerName`: phase « Gran Final » in L → `Unique_Key__c` = L's
  18-char Id + `|` + `gran final`.

Order:

- `zeroOrderIsRejected`, `negativeOrderIsRejected`, `decimalOrderIsRejected`: order 0, −2,
  3.5 → each rejected with «El orden debe ser un número entero mayor que 0.» on
  `Order__c`; nothing stored.
- `wholeDecimalOrderIsValid`: order 3.0 → saved; `Order_Key__c` = L's Id + `|3`.
- `duplicateOrderInListIsRejected`: L has a phase with order 1; insert another (different
  name) with order 1 → rejected with «Ya existe una fase con ese orden en esta lista.» on
  `Order__c`.
- `sameOrderInOtherListIsAllowed`: order 1 in L1 and in L2 → both saved.
- `changeOrderToExistingIsRejected`: L has orders 1 and 2; update the 2 to 1 → rejected
  with the order message; still 2.
- `changeOrderToFreeValueSucceeds`: order 1 → update to 10 → saved; `Order_Key__c` ends
  in `|10`.
- `updateWithoutChangesSucceeds`: update only `Description__c` → saved (its own order and
  name are not duplicates of themselves).
- `orderKeyIsListPipeInteger`: order 7 → `Order_Key__c` = L's Id + `|7`.
- `missingOrderIsRejected`: `Order__c` null → not saved (no message assertion).
- `invalidOrderAndDuplicateNameShowTogether`: L has «Uno» (order 1); insert «uno» with
  order 0 → rejected with exactly two errors: the name message on `Name` and the
  invalid-order message on `Order__c`.

Keys, list, bulk:

- `manualKeysAreOverwritten`: insert with `Unique_Key__c = 'manual'`, `Order_Key__c =
'manual'` → stored keys are the computed ones; then update only both keys to `'otro'` →
  still the computed ones.
- `listCannotBeChanged`: phase in L1; update `Book_List__c` to L2 → not saved (no message
  assertion); still L1. (Known: assigning a non-reparentable master-detail on a record with
  Id may throw `SObjectException` «Field is not writeable» before any DML; either that
  exception or a failed save counts as «not saved».)
- `deletingListDeletesPhases`: L with 2 phases; delete L → 0 phases left.
- `bulkDistinctSave`: 200 phases in one list, names «Fase 1»…«Fase 200», orders 1…200 → 200
  saved.
- `bulkRejectsLaterDuplicatesOnly`: 200 phases in one list, distinct except index 198
  repeats index 0's name (other order) and index 199 repeats index 0's order (other name) →
  index 0 saved; 198 rejected with the name message; 199 rejected with the order message;
  198 stored.
- `bulkInvalidOrdersAreNotDuplicates`: two phases in the same load, same list, both with
  order 0 (different names) → both rejected with the invalid-order message (neither with
  the repeated-order message).

**Expected red** (without `BookListPhaseTrigger`, what the platform already does):

| Test                                       | At red           | Why                                           |
| ------------------------------------------ | ---------------- | --------------------------------------------- |
| `nameIsTrimmed`                            | expected to pass | the platform trims `Name` on DML (known case) |
| `blankNameIsRejected`                      | red on assertion | the platform saves a blank `Name` via API     |
| `duplicateNameInListIsRejected`            | red on assertion | no uniqueness in the platform                 |
| `accentsCount`                             | expected to pass | different names are saved                     |
| `innerSpacesCount`                         | expected to pass | different names are saved                     |
| `sameNameInOtherListIsAllowed`             | expected to pass | no uniqueness at all                          |
| `renameToExistingNameIsRejected`           | red on assertion | no uniqueness                                 |
| `uniqueKeyIsListPipeLowerName`             | red on assertion | nothing fills the key                         |
| `zeroOrderIsRejected`                      | red on assertion | the platform accepts 0                        |
| `negativeOrderIsRejected`                  | red on assertion | the platform accepts negatives                |
| `decimalOrderIsRejected`                   | red on assertion | Apex DML does not reject (nor round) decimals |
| `wholeDecimalOrderIsValid`                 | red on assertion | saves, but nothing fills `Order_Key__c`       |
| `duplicateOrderInListIsRejected`           | red on assertion | no uniqueness                                 |
| `sameOrderInOtherListIsAllowed`            | expected to pass | no uniqueness at all                          |
| `changeOrderToExistingIsRejected`          | red on assertion | no uniqueness                                 |
| `changeOrderToFreeValueSucceeds`           | red on assertion | saves, but nothing fills `Order_Key__c`       |
| `updateWithoutChangesSucceeds`             | expected to pass | plain update                                  |
| `orderKeyIsListPipeInteger`                | red on assertion | nothing fills the key                         |
| `missingOrderIsRejected`                   | expected to pass | `Order__c` is required in the platform        |
| `invalidOrderAndDuplicateNameShowTogether` | red on assertion | the platform saves it                         |
| `manualKeysAreOverwritten`                 | red on assertion | the manual values are stored as typed         |
| `listCannotBeChanged`                      | expected to pass | master-detail not reparentable                |
| `deletingListDeletesPhases`                | expected to pass | master-detail cascade                         |
| `bulkDistinctSave`                         | expected to pass | plain insert                                  |
| `bulkRejectsLaterDuplicatesOnly`           | red on assertion | no uniqueness                                 |
| `bulkInvalidOrdersAreNotDuplicates`        | red on assertion | the platform saves 0                          |

### 4. `BookListNumbering` (shared class, used again in tasks 04 and 06)

`sf apex generate class --name BookListNumbering --output-dir force-app/main/default/classes`:
`public inherited sharing class BookListNumbering` with exactly one public static method:

```apex
/**
 * @param newRecords      Trigger.new (before insert / before update)
 * @param oldMap          Trigger.oldMap (null on insert)
 * @param parentField     field that scopes the uniqueness, e.g. Book_List_Phase__c.Book_List__c
 * @param numberField     the number, e.g. Book_List_Phase__c.Order__c
 * @param keyField        the key it maintains, e.g. Book_List_Phase__c.Order_Key__c
 * @param invalidMessage  error on numberField when the number is 0, negative or has decimals
 * @param duplicateMessage error on numberField when another record of the same parent has it
 */
public static void enforceUniquePositiveInteger(
  List<SObject> newRecords,
  Map<Id, SObject> oldMap,
  Schema.SObjectField parentField,
  Schema.SObjectField numberField,
  Schema.SObjectField keyField,
  String invalidMessage,
  String duplicateMessage
)
```

Behaviour, for **every** record (always overwrite the key):

1. `n` = the number (Decimal). If `n != null` and (`n <= 0` or `n` has a fractional part,
   i.e. `n != n.round(System.RoundingMode.FLOOR)`) → `addError(numberField,
invalidMessage)` and key = `null`.
2. Else if `n == null` or the parent is `null` → key = `null`, no error (required-ness is
   the platform's or the field is optional).
3. Else key = `String.valueOf(parentId) + '|' + String.valueOf(n.longValue())`.
4. A record is **checked** if its key is non-null and it is an insert (`oldMap == null`) or
   its key differs (`equals`) from the old record's key field.
5. Batch: the first checked record with a key wins; each later one with the same key gets
   `addError(numberField, duplicateMessage)`.
6. Database: one query, dynamic, via `Database.queryWithBinds(..., AccessLevel.USER_MODE)`:
   `SELECT <keyField> FROM <object> WHERE <keyField> IN :keys AND Id NOT IN :checkedIds`
   (`checkedIds` = Ids of the winners that have one; names escaped with
   `String.escapeSingleQuotes`, as in `LocationHandler`). Each winner whose key is returned
   gets `addError(numberField, duplicateMessage)`. No query when nothing is checked.

Empty or null `newRecords` → return.

### 5. `BookListPhaseTrigger`

`sf apex generate trigger --name BookListPhaseTrigger --sobject Book_List_Phase__c --event "before insert,before update" --output-dir force-app/main/default/triggers`.
Body, two calls in this order:

```apex
LocationHandler.enforceUniqueNameInParent(
  Trigger.new,
  Trigger.oldMap,
  Book_List_Phase__c.Book_List__c,
  'Ya existe una fase con ese nombre en esta lista.'
);
BookListNumbering.enforceUniquePositiveInteger(
  Trigger.new,
  Trigger.oldMap,
  Book_List_Phase__c.Book_List__c,
  Book_List_Phase__c.Order__c,
  Book_List_Phase__c.Order_Key__c,
  'El orden debe ser un número entero mayor que 0.',
  'Ya existe una fase con ese orden en esta lista.'
);
```

No `before delete` in this task (the «phase with books» block comes with the books, task
04).

### 6. Tab and its `tabSettings`

- `sf schema generate tab --object Book_List_Phase__c --icon 26 --directory force-app/main/default/tabs`
  (`26` → `Custom26: Flag`). Must give `customObject` true and `motif` `Custom26: Flag`;
  other shape than `Copy__c.tab-meta.xml` → STOP and report.
- `LibraryManager`: `tabSettings` `<tab>Book_List_Phase__c</tab>`
  `<visibility>Visible</visibility>`, after `Author__c`, before `Book_List__c`.

### 7. Layouts

- New `force-app/main/default/layouts/Book_List_Phase__c-Book List Phase Layout.layout-meta.xml`:
  same structure as `Book_List__c-Book List Layout.layout-meta.xml` (section «Información»,
  `OneColumn`, same `show…` flags), `layoutItems` in order: `Name` Required,
  `Book_List__c` Required, `Order__c` Required, `Description__c` Edit. No related lists.
- `Book_List__c-Book List Layout.layout-meta.xml`: add, after `layoutSections`, one
  `relatedLists` with, in this element order: `<fields>NAME</fields>`,
  `<fields>Order__c</fields>`, `<relatedList>Book_List_Phase__c.Book_List__c</relatedList>`.
- No `sortField`, `sortOrder` or `excludeButtons`. Nothing else changes.

### 8. Gates and deploy

`scripts/gates/run-lint.sh`, then `scripts/gates/run-tests.sh`, then
`sf project deploy start --source-dir force-app --target-org biblioteca` (owner approves).

### 9. UI confirmation by metadata

`sf project retrieve start --metadata "Layout:Book_List_Phase__c-Book List Phase Layout" --metadata "Layout:Book_List__c-Book List Layout" --metadata CustomTab:Book_List_Phase__c --target-org biblioteca --target-metadata-dir <scratch>/007-02-ui-check --unzip`
(`<scratch>` = session scratchpad, absolute path). Check the layout items and order of step
7, the related list `Book_List_Phase__c.Book_List__c` with `NAME`, `Order__c`, and the tab
`motif` `Custom26: Flag`. Any difference → STOP and report.

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] sf-admin assignment delivered exactly; differences listed at Gate B.
- [ ] Given phase «Iniciación» in list L, when another phase «iniciación» is created in L or
      one is renamed to it (single or later in a 200 batch), then it is rejected with
      exactly one error «Ya existe una fase con ese nombre en esta lista.» on `Name`;
      «Iniciacion» and the same name in another list are saved.
- [ ] Given an order 0, −2 or 3.5, then rejected with «El orden debe ser un número entero
      mayor que 0.» on `Order__c` and never checked as repeated; given order 1 in L, a
      second order 1 in L is rejected with «Ya existe una fase con ese orden en esta
      lista.»; order 1 in another list is saved.
- [ ] `Unique_Key__c` = list Id|lowercased trimmed name and `Order_Key__c` = list Id|integer
      on every save; manual values overwritten.
- [ ] Repeated name + invalid order on one record → both errors together.
- [ ] `LocationHandler` unchanged (`git diff` shows no change).
- [ ] Permission set, tab and layout diffs match steps 2, 6 and 7; retrieve check matches.
- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-tests.sh` green (Apex tests in the org, ≥ 90 % per class; Jest if LWC).
- [ ] Deployed to `biblioteca` with no errors.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

**Owner verification (only if the behaviour can only be seen in the org or is configured by clicks):**

- None: the owner accepts the visual part of this branch with the error-free deploy.

## Out of scope for this task

- Lanes, threads (task 03), books in the list and the «phase with books» delete block
  (task 04).
- Any change to `LocationHandler`, `RecordNameUniqueness`, `Book_List__c` fields.
- Automatic renumbering, custom row order in related lists.
- Restore from the recycle bin (documented in task 08); `docs/behaviour/` (task 08).
- Manual test records in the org.
