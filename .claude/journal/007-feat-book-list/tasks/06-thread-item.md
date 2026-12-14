# Task 06 — Libro del hilo (`Book_List_Thread_Item__c`): thread–item junction, same list, once per thread, optional order, title

Branch: feat/book-list
Depends on: 03 (`Book_List_Thread__c` and its layout), 04 (`Book_List_Item__c` and its layout), 02 (`BookListNumbering`)
Next: 07
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

Deliver `Book_List_Thread_Item__c` («Libro del hilo») end to end: N:M junction between
thread and item, read-only title of the book, system-maintained `Unique_Key__c` and
`Order_Key__c`, rules «same list», «once per thread», «order integer > 0 unique in the
thread if filled» (`BookListThreadItemTrigger` → `BookListNumbering` + new
`BookListThreadItemHandler`, tests first); tab, layout, related lists «Libros» on Hilo and
«Hilos» on Libro de la lista, and `LibraryManager` access.

## Context (spec slice)

- Feature goal: book lists with optional layers. A thread (`Book_List_Thread__c`, «Hilo»,
  master-detail `Book_List__c`) is a theme crossing phases; a list item
  (`Book_List_Item__c`, «Libro de la lista», `Name` auto number `LI-00001`, master-detail
  `Book_List__c`, lookup `Book__c` required) is a book inside a list. A thread item puts an
  item in a thread.
- `BookListNumbering.enforceUniquePositiveInteger(newRecords, oldMap, parentField,
numberField, keyField, invalidMessage, duplicateMessage)` (task 02): rejects 0 /
  negatives / decimals with `invalidMessage` on the number; fills key parent Id|integer;
  rejects repeats (batch: first wins; DB) with `duplicateMessage`; invalid numbers not
  checked as repeated; **null number → empty key, no error** (so many items without order
  can live in one thread).
- `Book_List_Thread_Item__c`: label «Libro del hilo», plural «Libros del hilo» (= tab).
  Searchable, reportable; no activities, no history; sharing controlled by parent.

| Field (label)     | API name        | Type / rules                                                                                                                                                                                                                        |
| ----------------- | --------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Número            | `Name`          | Auto number `LH-{00000}`, «Número», starting number 1 set explicitly (first: `LH-00001`). Tests accept `LH-` + 5 or more digits.                                                                                                    |
| Hilo              | `Thread__c`     | Master-detail to `Book_List_Thread__c` (primary: relationship order 0), not reparentable. Relationship `Thread_Items`, related list «Libros» on the thread.                                                                         |
| Libro de la lista | `Item__c`       | Master-detail to `Book_List_Item__c` (relationship order 1), not reparentable. Relationship `Thread_Items`, related list «Hilos» on the item.                                                                                       |
| Orden             | `Order__c`      | Number(6,0), **optional**; if filled, integer > 0, unique in the thread.                                                                                                                                                            |
| Título            | `Book_Title__c` | Read-only text formula: the title (`Name`) of the book of its `Item__c`. Always current (book renamed or the item's book changed → shown changed without editing). Empty if the lookup is empty. Not editable, not loadable by API. |
| Clave única       | `Unique_Key__c` | Text(100), Unique, case-sensitive: thread Id `                                                                                                                                                                                      | ` item Id.                             |
| Clave de orden    | `Order_Key__c`  | Text(100), Unique, case-sensitive: thread Id `                                                                                                                                                                                      | ` order as integer; empty if no order. |

### Rules on save (UI and API / data loads), owner decision

| When                                 | Field      | Message                                               |
| ------------------------------------ | ---------- | ----------------------------------------------------- |
| item of another list than the thread | `Item__c`  | El libro tiene que ser de la misma lista que el hilo. |
| item repeated in the thread          | `Item__c`  | Este libro ya está en este hilo.                      |
| order 0, negative or decimal         | `Order__c` | El orden debe ser un número entero mayor que 0.       |
| order repeated in the thread         | `Order__c` | Ya hay un libro con ese orden en este hilo.           |

- One error per field: on `Item__c`, «another list» before «repeated» (an item of another
  list is not checked as repeated); on `Order__c`, «invalid» before «repeated». Errors on
  different fields are shown together.
- Same item in two threads → allowed. Empty orders do not count: many items without order
  in one thread. In one load, two repeated (item or order) in the same thread → the first
  is saved, the next rejected. Not rounded: 3.5 is rejected.
- Neither the thread nor the item can be changed after creation (delete and recreate);
  only the order can change (checked again).
- Keys: filled on every save; manual/API values overwritten; Unique flag only a safety net;
  18-char Ids; missing part or invalid number → empty key.
- Delete: deleting an item deletes its thread items (master-detail); deleting a thread
  deletes its thread items, items unchanged. Deleting the list deletes everything.

### Layouts, tab, permissions (owner decision)

- Layout «Libro del hilo», section «Información», in order: Número (read-only), Hilo,
  Libro de la lista, Título (read-only), Orden. No keys.
- Related lists (platform row order): on «Hilo» → «Libros» with Número, Orden, Título; on
  «Libro de la lista» → «Hilos» with Número, Hilo, Orden.
- Tab «Libros del hilo», icon `Custom7: Square`, `Visible` in `LibraryManager`.
- `LibraryManager`: create, read, edit, delete on `Book_List_Thread_Item__c`, no view all /
  modify all. `Order__c` read and edit; `Book_Title__c`, `Unique_Key__c`, `Order_Key__c`
  read-only; master-details no field permission.

### Project rules that apply

- Apex names approved: trigger `BookListThreadItemTrigger`, class
  `BookListThreadItemHandler`, tests in `BookListThreadItemTriggerTest`.
  `BookListNumbering` reused **unchanged**. No other classes.
- API names English, labels Spanish; no `gender`. Apex `with sharing`, `WITH USER_MODE`,
  no SOQL/DML in loops, `equals()` for key strings. Bulk tests (200), ≥ 90 % per class,
  red → green. Only `test-writer` writes tests.
- `sf-admin verdict (task 01): yes` in `.claude/status.md` → sf-admin writes object and
  fields. Tabs: `sf schema generate tab`, `--directory` ending in `/tabs`; `tabSettings`
  with its tab. Retrieve-to-verify with `--target-metadata-dir <scratchpad>/<dir> --unzip`.
- Field permissions before the tests. Updates in tests: see
  `.claude/agents/test-writer.md` § Known platform traps (records with `Thread__c` /
  `Item__c` are updated as `new X(Id = …, <changed field>)`).
- `guard-bash.py` blocks shell commands mentioning a test class name. Gates exactly as
  `.claude/instructions/gates.md`.

## Work order

### Resume state (re-plan 2026-12-14) — read first

A first run of this task stopped at step 8 because of a wrong column in step 7 (fixed
below). Its work is **in the working tree, uncommitted**, and is this task's own work, not
an «equivalent» — do NOT stop on finding it and do NOT recreate it:

- Steps 1–6 done locally: object + six fields, `LibraryManager` entries, the test class
  (written by `test-writer`; red already taken and matching the expected-red table: 15 red
  on assertion, 13 expected to pass — do not re-run the red), handler, trigger, tab.
- In the org: object + six fields **already deployed** (deploy `0Affj00000dmqFZCAY`, no
  trigger, no permissions). The owner also added the «Hilos» related list to the
  `Book_List_Item__c` layout **by clicks** (diagnosis only); step 8's deploy overwrites it
  with the same content.

Executor: check the existing files against steps 1–6 (any difference → STOP), apply the
step 7 fix in `Book_List_Item__c-Book List Item Layout.layout-meta.xml`, then continue at
step 8. Nothing else of this task exists outside these files; any other equivalent → STOP.

### 1. Object and fields — sf-admin

Read `sf-admin verdict (task 01): …` in `.claude/status.md`. `yes` → invoke the Agent tool
with `subagent_type: sf-admin` and exactly the assignment below (verbatim). Other value or
missing → STOP and ask. Compare element by element; list differences at Gate B; wrong or
missing → STOP and report.

> Create the custom object `Book_List_Thread_Item__c` and its six custom fields in
> `force-app/main/default/objects/Book_List_Thread_Item__c/`. Nothing else: no validation
> rules, no other objects, layouts, tabs or permission sets.
>
> 1. `Book_List_Thread_Item__c.object-meta.xml`: same elements and values as
>    `force-app/main/default/objects/Book_List_Item__c/Book_List_Item__c.object-meta.xml`,
>    except `label` «Libro del hilo», `pluralLabel` «Libros del hilo», `nameField`
>    `displayFormat` `LH-{00000}`. Do NOT add `gender`.
> 2. `fields/Thread__c.field-meta.xml`: same shape as
>    `objects/Book_List_Item__c/fields/Book_List__c.field-meta.xml` (MasterDetail,
>    `reparentableMasterDetail` false, `writeRequiresMasterRead` false), with `fullName`
>    `Thread__c`, `label` «Hilo», `referenceTo` `Book_List_Thread__c`,
>    `relationshipLabel` «Libros», `relationshipName` `Thread_Items`,
>    `relationshipOrder` 0.
> 3. `fields/Item__c.field-meta.xml`: same shape, `fullName` `Item__c`, `label` «Libro de
>    la lista», `referenceTo` `Book_List_Item__c`, `relationshipLabel` «Hilos»,
>    `relationshipName` `Thread_Items`, `relationshipOrder` 1.
> 4. `fields/Order__c.field-meta.xml`: same as
>    `objects/Book_List_Phase__c/fields/Order__c.field-meta.xml` but `required` false.
> 5. `fields/Book_Title__c.field-meta.xml`: `fullName` `Book_Title__c`, `externalId`
>    false, `formula` `Item__r.Book__r.Name`, `formulaTreatBlanksAs` BlankAsBlank, `label`
>    «Título», `required` false, `trackTrending` false, `type` Text, `unique` false (same
>    element order as `objects/Book__c/fields/Effective_Universe__c.field-meta.xml`).
> 6. `fields/Unique_Key__c.field-meta.xml`: identical to
>    `objects/Book_List_Item__c/fields/Unique_Key__c.field-meta.xml`.
> 7. `fields/Order_Key__c.field-meta.xml`: identical to
>    `objects/Book_List_Phase__c/fields/Order_Key__c.field-meta.xml`.
>
> Use the XML element order of the existing files. Report the files you created.

If the deploy rejects the junction (two master-details where `Book_List_Item__c` is itself
a detail of `Book_List__c`), STOP and report the exact error.

### 2. Permission set `LibraryManager` (before the tests)

ASCII order (`Book_List_Thread_Item__c` sorts before `Book_List_Thread__c`); do not touch
existing entries; same element order as existing entries.

- `fieldPermissions`, after `Book_List_Phase__c.Unique_Key__c` and before
  `Book_List_Thread__c.Description__c`, in this order:
  `Book_List_Thread_Item__c.Book_Title__c` (editable `false`, readable `true`),
  `Book_List_Thread_Item__c.Order_Key__c` (editable `false`, readable `true`),
  `Book_List_Thread_Item__c.Order__c` (editable `true`, readable `true`),
  `Book_List_Thread_Item__c.Unique_Key__c` (editable `false`, readable `true`).
- `objectPermissions` `Book_List_Thread_Item__c` (create, delete, edit, read `true`; modify
  all, view all `false`): after `Book_List_Phase__c`, before `Book_List_Thread__c`.
- No `tabSettings` yet (step 6).

### 3. Tests first — `test-writer`

No stub needed (DML only). Invoke `@agent-test-writer` (Agent tool,
`subagent_type: test-writer`) with this task file path. It creates
`BookListThreadItemTriggerTest` (+ `-meta.xml`) and returns the red. STOP and report (do
not fix, do not ask for changes, do not change permissions) if: it stops; red missing; any
failure not an assertion failure (e.g. `fields being inaccessible`, in particular in
`manualKeysAreOverwritten`); a test does not match the expected-red table; or any test of
another class fails.

Contract (conventions of the existing `BookEditionTriggerTest`: `Database.SaveResult` with
`allOrNone` false; on a single rejection exactly one error,
`FIELD_CUSTOM_VALIDATION_EXCEPTION`, fields contain the named field, exact message;
re-query stored values). A list needs `Name`; a thread `Name`, `Book_List__c`; a book
`Name`; an item `Book_List__c`, `Book__c`, `Position__c`. A thread item needs `Thread__c`,
`Item__c`.

- `nameIsAutoNumber`: `Name` matches `LH-\d{5,}`.
- `titleShowsBookName`: item of book «Rebeca» → `Book_Title__c` = «Rebeca».
- `titleFollowsBookRename`: rename the book to «Rebecca» → re-queried title «Rebecca».
- `titleFollowsItemBookChange`: change the item's `Book__c` to book «Jane Eyre» → title
  «Jane Eyre».
- `itemFromOtherListIsRejected`: thread T of L1, item I of L2 → «El libro tiene que ser de
  la misma lista que el hilo.» on `Item__c`.
- `sameItemTwiceInThreadIsRejected`: I in T; I in T again → «Este libro ya está en este
  hilo.» on `Item__c` (not `DUPLICATE_VALUE`).
- `sameItemInTwoThreadsIsAllowed`: I in T1 and T2 (same list) → both saved.
- `otherListIsNotCheckedAsRepeated`: one load with two thread items, both T (L1) and I
  (L2) → both rejected with the «another list» message (neither with «repeated»).
- `uniqueKeyIsThreadPipeItem`: key = T's 18-char Id + `|` + I's 18-char Id.
- `manualKeysAreOverwritten`: insert with order 2 and both keys `'manual'` → computed;
  update only both keys to `'otro'` → still computed.
- `manyWithoutOrderAreAllowed`: three items of L in T without order → all saved;
  `Order_Key__c` empty on the three.
- `manualOrderKeyWithoutOrderIsCleared`: insert without order and `Order_Key__c =
'manual'` → stored `Order_Key__c` empty.
- `zeroOrderIsRejected`, `negativeOrderIsRejected`, `decimalOrderIsRejected`: 0, −4, 1.5 →
  each «El orden debe ser un número entero mayor que 0.» on `Order__c`.
- `duplicateOrderInThreadIsRejected`: order 1 in T; another item at order 1 in T → «Ya hay
  un libro con ese orden en este hilo.» on `Order__c`.
- `sameOrderInOtherThreadIsAllowed`: order 1 in T1 and in T2 → both saved.
- `changeOrderToExistingIsRejected`: orders 1, 2 in T; update 2 → 1 → rejected; still 2.
- `clearingOrderSucceeds`: order 3 → update to null → saved; `Order_Key__c` empty.
- `orderKeyIsThreadPipeInteger`: order 5 → `Order_Key__c` = T's Id + `|5`.
- `otherListAndInvalidOrderShowTogether`: T of L1, I of L2, order 0 → exactly two errors:
  «another list» on `Item__c`, invalid-order on `Order__c`.
- `threadAndItemCannotBeChanged`: thread item in T1 with I1; update `Thread__c` to T2 → not
  saved; update `Item__c` to I2 → not saved; still T1 and I1. (Assigning a
  non-reparentable master-detail on a record with Id may throw `SObjectException` «Field
  is not writeable» before any DML; either outcome counts as «not saved».)
- `deletingItemDeletesItsThreadItems`: I in T; delete I → 0 thread items; T exists.
- `deletingThreadDeletesThreadItemsNotItems`: I in T; delete T → 0 thread items; I exists.
- `bulkDistinctSave`: 200 items of L in T, orders 1…200 → 200 saved.
- `bulkRejectsLaterDuplicatesOnly`: 200 thread items in T, distinct except index 198
  repeats index 0's item (other order) and index 199 repeats index 0's order (other item)
  → indexes 0–197 saved; index 198 gets the item message; index 199 gets the order message
  (the first is saved, the later duplicates are rejected); 198 stored.
- `bulkOtherList`: 200 thread items in T (L1), even ones with items of L2, odd ones with
  items of L1 → 100 saved, 100 rejected with the «another list» message.

**Expected red** (without `BookListThreadItemTrigger` and `BookListThreadItemHandler`):

| Test                                                                       | At red           | Why                                                |
| -------------------------------------------------------------------------- | ---------------- | -------------------------------------------------- |
| `nameIsAutoNumber`                                                         | expected to pass | auto number from metadata                          |
| `titleShowsBookName`                                                       | expected to pass | formula from metadata                              |
| `titleFollowsBookRename`                                                   | expected to pass | formula, evaluated on read                         |
| `titleFollowsItemBookChange`                                               | expected to pass | same                                               |
| `itemFromOtherListIsRejected`                                              | red on assertion | the platform does not compare lists                |
| `sameItemTwiceInThreadIsRejected`                                          | red on assertion | no uniqueness in the platform                      |
| `sameItemInTwoThreadsIsAllowed`                                            | expected to pass | no uniqueness at all                               |
| `otherListIsNotCheckedAsRepeated`                                          | red on assertion | the platform saves both                            |
| `uniqueKeyIsThreadPipeItem`                                                | red on assertion | nothing fills the key                              |
| `manualKeysAreOverwritten`                                                 | red on assertion | manual values stored as typed                      |
| `manyWithoutOrderAreAllowed`                                               | expected to pass | optional field, keys empty when nothing fills them |
| `manualOrderKeyWithoutOrderIsCleared`                                      | red on assertion | the manual value is stored                         |
| `zeroOrderIsRejected`, `negativeOrderIsRejected`, `decimalOrderIsRejected` | red on assertion | the platform accepts them via Apex DML             |
| `duplicateOrderInThreadIsRejected`                                         | red on assertion | no uniqueness                                      |
| `sameOrderInOtherThreadIsAllowed`                                          | expected to pass | no uniqueness at all                               |
| `changeOrderToExistingIsRejected`                                          | red on assertion | no uniqueness                                      |
| `clearingOrderSucceeds`                                                    | expected to pass | nothing ever filled the key, so it is empty        |
| `orderKeyIsThreadPipeInteger`                                              | red on assertion | nothing fills the key                              |
| `otherListAndInvalidOrderShowTogether`                                     | red on assertion | the platform saves it                              |
| `threadAndItemCannotBeChanged`                                             | expected to pass | master-details not reparentable                    |
| `deletingItemDeletesItsThreadItems`                                        | expected to pass | master-detail cascade                              |
| `deletingThreadDeletesThreadItemsNotItems`                                 | expected to pass | master-detail cascade                              |
| `bulkDistinctSave`                                                         | expected to pass | plain insert                                       |
| `bulkRejectsLaterDuplicatesOnly`                                           | red on assertion | no uniqueness                                      |
| `bulkOtherList`                                                            | red on assertion | the platform does not compare lists                |

### 4. `BookListThreadItemHandler`

`sf apex generate class --name BookListThreadItemHandler --output-dir force-app/main/default/classes`:
`public with sharing class BookListThreadItemHandler` with exactly one public static method:

```apex
public static void enforceRules(
  List<Book_List_Thread_Item__c> newRecords,   // Trigger.new (before insert / before update)
  Map<Id, Book_List_Thread_Item__c> oldMap     // Trigger.oldMap (null on insert)
)
```

1. For **every** record: `Unique_Key__c` = `String.valueOf(Thread__c) + '|' +
String.valueOf(Item__c)` if both non-null, else `null`. Always overwrite.
2. Same list: collect the non-null `Thread__c` and `Item__c` Ids; one query each:
   `SELECT Id, Book_List__c FROM Book_List_Thread__c WHERE Id IN :threadIds WITH USER_MODE`,
   `SELECT Id, Book_List__c FROM Book_List_Item__c WHERE Id IN :itemIds WITH USER_MODE`.
   If both are found and their `Book_List__c` differ →
   `Item__c.addError('El libro tiene que ser de la misma lista que el hilo.')`; such a
   record is not checked as repeated.
3. Once per thread (same pattern as `BookEditionHandler`): a record is checked if its key
   is non-null, it did not get the «another list» error, and it is an insert or its key
   differs (`equals`) from the old one. Batch: first wins; later ones get
   `Item__c.addError('Este libro ya está en este hilo.')`. Database: one query
   `SELECT Unique_Key__c FROM Book_List_Thread_Item__c WHERE Unique_Key__c IN :keys AND Id NOT IN :checkedIds WITH USER_MODE`;
   each winner whose key is returned gets the same error. No query when nothing is checked.

### 5. `BookListThreadItemTrigger`

`sf apex generate trigger --name BookListThreadItemTrigger --sobject Book_List_Thread_Item__c --event "before insert,before update" --output-dir force-app/main/default/triggers`.
Body, two calls in this order:

```apex
BookListNumbering.enforceUniquePositiveInteger(
  Trigger.new,
  Trigger.oldMap,
  Book_List_Thread_Item__c.Thread__c,
  Book_List_Thread_Item__c.Order__c,
  Book_List_Thread_Item__c.Order_Key__c,
  'El orden debe ser un número entero mayor que 0.',
  'Ya hay un libro con ese orden en este hilo.'
);
BookListThreadItemHandler.enforceRules(Trigger.new, Trigger.oldMap);
```

No `before delete`.

### 6. Tab and `tabSettings`

- `sf schema generate tab --object Book_List_Thread_Item__c --icon 7 --directory force-app/main/default/tabs`
  → `customObject` true, `motif` `Custom7: Square`; other shape than `Copy__c.tab-meta.xml`
  → STOP.
- `LibraryManager` `tabSettings` `Book_List_Thread_Item__c` `Visible`: after
  `Book_List_Phase__c`, before `Book_List_Thread__c`.

### 7. Layouts

- New `force-app/main/default/layouts/Book_List_Thread_Item__c-Book List Thread Item Layout.layout-meta.xml`:
  same structure as `Book_List_Item__c-Book List Item Layout.layout-meta.xml`,
  `layoutItems` in order: `Name` Readonly, `Thread__c` Required, `Item__c` Required,
  `Book_Title__c` Readonly, `Order__c` Edit. No related lists.
- `Book_List_Thread__c-Book List Thread Layout.layout-meta.xml`: add after
  `layoutSections` one `relatedLists` with `<fields>` in this order: `NAME`, `Order__c`,
  `Book_Title__c`, then `<relatedList>Book_List_Thread_Item__c.Thread__c</relatedList>`.
- `Book_List_Item__c-Book List Item Layout.layout-meta.xml`: add after `layoutSections` one
  `relatedLists` with `<fields>` in this order: `NAME`, `Book_List_Thread__c.NAME`,
  `Order__c`, then `<relatedList>Book_List_Thread_Item__c.Item__c</relatedList>`.
  The «Hilo» column is written `Book_List_Thread__c.NAME` (the thread's name, «Hilo:
  Nombre» in the editor), **not** `Thread__c`: on the related list of a junction's
  secondary master the platform rejects the primary master-detail field
  (`Invalid field:Thread__c in related list…`) and offers the primary master's fields
  instead. Confirmed by retrieving the layout after the owner set it by clicks
  (re-plan 2026-12-14).
- No `sortField`, `sortOrder` or `excludeButtons`. Nothing else changes.

### 8. Gates and deploy

`scripts/gates/run-lint.sh`, `scripts/gates/run-tests.sh`, then
`sf project deploy start --source-dir force-app --target-org biblioteca` (owner approves).

### 9. UI confirmation by metadata

`sf project retrieve start --metadata "Layout:Book_List_Thread_Item__c-Book List Thread Item Layout" --metadata "Layout:Book_List_Thread__c-Book List Thread Layout" --metadata "Layout:Book_List_Item__c-Book List Item Layout" --metadata CustomTab:Book_List_Thread_Item__c --target-org biblioteca --target-metadata-dir <scratch>/007-06-ui-check --unzip`
(`<scratch>` = session scratchpad, absolute path). Check step 7 (the «Hilos» list must read
`NAME`, `Book_List_Thread__c.NAME`, `Order__c`) and the tab motif. Any difference → STOP.

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] sf-admin assignment delivered exactly; differences listed at Gate B.
- [ ] Given thread T of L1 and item I of L2, then a thread item T–I is rejected with «El
      libro tiene que ser de la misma lista que el hilo.» on `Item__c` (never checked as
      repeated).
- [ ] Given I in T, when I is added to T again (single or later in a 200 batch), then «Este
      libro ya está en este hilo.» on `Item__c`; I in another thread is saved.
- [ ] Order: empty allowed many times; 0 / −4 / 1.5 → invalid message; repeated in T →
      «Ya hay un libro con ese orden en este hilo.»; keys computed, manual values
      overwritten, order key empty without order.
- [ ] `Book_Title__c` shows the current book title.
- [ ] `BookListNumbering` unchanged.
- [ ] Permission set, tab and layout diffs match steps 2, 6 and 7; retrieve check matches.
- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-tests.sh` green (Apex tests in the org, ≥ 90 % per class; Jest if LWC).
- [ ] Deployed to `biblioteca` with no errors.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

**Owner verification (only if the behaviour can only be seen in the org or is configured by clicks):**

- None: the owner accepts the visual part of this branch with the error-free deploy.

## Out of scope for this task

- Links «dialoga con» and the «item with links» block (task 07).
- Any change to `BookListNumbering`, threads, items or their triggers.
- Restore from the recycle bin and `docs/behaviour/` (task 08). Manual test records.
