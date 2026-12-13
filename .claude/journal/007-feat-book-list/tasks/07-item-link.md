# Task 07 — Diálogo (`Book_List_Item_Link__c`): two items that dialogue, symmetric pair, titles, item delete block, whole-list cascade

Branch: feat/book-list
Depends on: 04 (`Book_List_Item__c`, `BookListItemTrigger`, `BookListItemHandler`), 05 (`hasErrors()` on `Trigger.old` proven), 06 (Libro de la lista layout with related list «Hilos»), 01 (`BookListTriggerTest`)
Next: 08
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

Deliver `Book_List_Item_Link__c` («Diálogo», «dialoga con») end to end: object and fields,
read-only titles A and B, system-maintained symmetric `Unique_Key__c`, rules «A and B
required», «of this list», «not the same item», «pair not repeated in any order»
(`BookListItemLinkTrigger` → new `BookListItemLinkHandler`); the «item with links» delete
block (`BookListItemTrigger` → new `BookListItemHandler.blockDeleteWithLinks`); a test that
deleting a whole list deletes everything inside; tests first; tab, layout, related lists
«Diálogos» on Lista and «Dialoga con (A)» / «Dialoga con (B)» on Libro de la lista, and
`LibraryManager` access.

## Context (spec slice)

- Feature goal: book lists with optional layers; two books of a list can «dialogue» with
  each other. A book of the list may dialogue with none.
- Existing: `Book_List__c` («Lista»); `Book_List_Phase__c`, `Book_List_Lane__c`,
  `Book_List_Thread__c` (master-detail `Book_List__c`); `Book_List_Item__c` («Libro de la
  lista», `Name` auto number `LI-…`, master-detail `Book_List__c`, lookup `Book__c`
  required, `Position__c` required integer > 0 unique in list, optional `Phase__c` /
  `Lane__c` SetNull); `Book_List_Thread_Item__c` (master-details `Thread__c`, `Item__c`).
  `BookListItemTrigger` (before insert, before update) calls
  `BookListNumbering.enforceUniquePositiveInteger(...)` and
  `BookListItemHandler.enforceRules(Trigger.new, Trigger.oldMap)`. `BookTrigger` already
  uses `hasErrors()` on `Trigger.old` to show one record-level error (task 05).
  `LocationHandler.blockDeleteWithChildren(oldRecords, childType, childParentField,
message)` adds `message` as record-level error to each record with at least one child.
- `Book_List_Item_Link__c`: label «Diálogo», plural «Diálogos» (= tab). Searchable,
  reportable; no activities, no history; sharing controlled by parent.

| Field (label) | API name          | Type / rules                                                                                                                                                                        |
| ------------- | ----------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Número        | `Name`            | Auto number `LD-{00000}`, «Número», starting number 1 set explicitly (first: `LD-00001`). Tests accept `LD-` + 5 or more digits.                                                    |
| Lista         | `Book_List__c`    | Master-detail to `Book_List__c`, not reparentable (owner: so it is deleted with the list and inherits its permissions). Relationship `Item_Links`, related list «Diálogos».         |
| Libro A       | `Item_A__c`       | Lookup to `Book_List_Item__c`, **optional in the platform**, delete constraint SetNull. Relationship `Links_As_A`, related list «Dialoga con (A)» on the item. Required by the app. |
| Libro B       | `Item_B__c`       | Same, relationship `Links_As_B`, related list «Dialoga con (B)».                                                                                                                    |
| Nota          | `Note__c`         | Long text area, optional. 32768, 10 lines.                                                                                                                                          |
| Título A      | `Book_A_Title__c` | Read-only text formula: title of the book of `Item_A__c`. Always current; empty if the lookup is empty; not editable or loadable.                                                   |
| Título B      | `Book_B_Title__c` | Same for `Item_B__c`.                                                                                                                                                               |
| Clave única   | `Unique_Key__c`   | Text(100), Unique, case-sensitive: the smaller `                                                                                                                                    | ` the larger of the two items' 18-char Ids, so A | B and B | A coincide (owner). Empty if one is missing. |

- Why the lookups are optional with SetNull (accepted analysis): a required lookup in the
  platform only allows Restrict, which would block deleting items and therefore the whole
  list. So required-ness is enforced by the app with its own message, also by API.
- Symmetric: «A dialoga con B» = «B dialoga con A». An item shows two related lists, one per
  side of the pair (accepted consequence).
- What can change after creation: not the list. Libro A and Libro B (required, of the
  link's list, different, pair not repeated in any order) and the note can change and are
  checked again.

### Rules on save (UI and API / data loads), owner decision

| When                                | Field       | Message                                     |
| ----------------------------------- | ----------- | ------------------------------------------- |
| Libro A empty                       | `Item_A__c` | Indica el libro A.                          |
| Libro B empty                       | `Item_B__c` | Indica el libro B.                          |
| Libro A of another list             | `Item_A__c` | El libro A tiene que ser de esta lista.     |
| Libro B of another list             | `Item_B__c` | El libro B tiene que ser de esta lista.     |
| A and B are the same item           | `Item_B__c` | Un libro no puede dialogar consigo mismo.   |
| pair already recorded, in any order | `Item_B__c` | Estos dos libros ya dialogan en esta lista. |

- One error per field. On `Item_B__c` only the first of: empty → another list → the same
  → repeated pair. On `Item_A__c`: empty → another list. Errors on different fields are
  shown together. In one load with the same pair twice (any order), the first is saved,
  the next rejected.

### Delete (owner decision)

- An item that is in at least one link (either side) cannot be deleted directly:
  «No se puede borrar este libro de la lista porque dialoga con otros. Borra antes sus
  diálogos.», record-level error, shown once even if the item is in several links.
- An item without links is deleted normally (with its thread items). Deleting a link does
  not change the items.
- Deleting a list deletes its phases, lanes, items, threads, thread items and links; nothing
  inside blocks it (Salesforce does not run the before-delete triggers of records deleted
  by a master-detail cascade). This is the feature acceptance test
  `deletingListDeletesEverythingInside`.

### Layouts, tab, permissions (owner decision)

- Layout «Diálogo», section «Información», in order: Número (read-only), Lista, Libro A,
  Título A (read-only), Libro B, Título B (read-only), Nota. No key.
- Related lists (platform row order):

  | On layout of      | Related list    | Columns                    |
  | ----------------- | --------------- | -------------------------- |
  | Lista             | Diálogos        | Número, Título A, Título B |
  | Libro de la lista | Dialoga con (A) | Número, Título B, Nota     |
  | Libro de la lista | Dialoga con (B) | Número, Título A, Nota     |

  Lista final order: Fases, Carriles, Libros, Hilos, **Diálogos**. Libro de la lista final
  order: Hilos, Dialoga con (A), Dialoga con (B).

- Tab «Diálogos», icon `Custom14: Hands`, `Visible` in `LibraryManager`.
- `LibraryManager`: create, read, edit, delete on `Book_List_Item_Link__c`, no view all /
  modify all. `Item_A__c`, `Item_B__c`, `Note__c` read and edit; `Unique_Key__c`,
  `Book_A_Title__c`, `Book_B_Title__c` read-only; `Book_List__c` no field permission.

### Project rules that apply

- Apex names approved: trigger `BookListItemLinkTrigger`, class `BookListItemLinkHandler`,
  tests in `BookListItemLinkTriggerTest`; `BookListItemHandler` gains one method; the item
  delete-block tests go into the existing `BookListItemTriggerTest`, the cascade test into
  the existing `BookListTriggerTest`. `LocationHandler` reused **unchanged**. No other
  classes.
- API names English, labels Spanish; no `gender`. Apex `with sharing`, `WITH USER_MODE`,
  no SOQL/DML in loops; compare Id strings with `compareTo` / `equals` (Apex `<`, `==` on
  Strings ignore case). Bulk tests (200), ≥ 90 % per class, red → green. Only
  `test-writer` writes tests.
- `sf-admin verdict (task 01): yes` in `.claude/status.md` → sf-admin writes object and
  fields. Tabs: `sf schema generate tab`, `--directory` ending in `/tabs`; `tabSettings`
  with its tab. Retrieve-to-verify with `--target-metadata-dir <scratchpad>/<dir> --unzip`.
- Field permissions before the tests. Updates in tests: see
  `.claude/agents/test-writer.md` § Known platform traps (records with `Book_List__c` are
  updated as `new X(Id = …, <changed field>)`).
- `guard-bash.py` blocks shell commands mentioning a test class name. Gates exactly as
  `.claude/instructions/gates.md`.

## Work order

`Book_List_Item_Link__c` and `BookListItemLinkHandler` do not exist today. If you find an
equivalent, STOP and ask.

### 1. Object and fields — sf-admin

Read `sf-admin verdict (task 01): …` in `.claude/status.md`. `yes` → invoke the Agent tool
with `subagent_type: sf-admin` and exactly the assignment below (verbatim). Other value or
missing → STOP and ask. Compare element by element; list differences at Gate B; wrong or
missing → STOP and report.

> Create the custom object `Book_List_Item_Link__c` and its seven custom fields in
> `force-app/main/default/objects/Book_List_Item_Link__c/`. Nothing else: no validation
> rules, no other objects, layouts, tabs or permission sets.
>
> 1. `Book_List_Item_Link__c.object-meta.xml`: same elements and values as
>    `force-app/main/default/objects/Book_List_Item__c/Book_List_Item__c.object-meta.xml`,
>    except `label` «Diálogo», `pluralLabel` «Diálogos», `nameField` `displayFormat`
>    `LD-{00000}`. Do NOT add `gender`.
> 2. `fields/Book_List__c.field-meta.xml`: same as
>    `objects/Book_List_Item__c/fields/Book_List__c.field-meta.xml`, except
>    `relationshipLabel` «Diálogos», `relationshipName` `Item_Links`.
> 3. `fields/Item_A__c.field-meta.xml`: same shape as
>    `objects/Book_List_Item__c/fields/Phase__c.field-meta.xml` (Lookup, `deleteConstraint`
>    SetNull, `required` false), with `fullName` `Item_A__c`, `label` «Libro A»,
>    `referenceTo` `Book_List_Item__c`, `relationshipLabel` «Dialoga con (A)»,
>    `relationshipName` `Links_As_A`.
> 4. `fields/Item_B__c.field-meta.xml`: same, `fullName` `Item_B__c`, `label` «Libro B»,
>    `relationshipLabel` «Dialoga con (B)», `relationshipName` `Links_As_B`.
> 5. `fields/Note__c.field-meta.xml`: same as
>    `objects/Book_List_Item__c/fields/Notes__c.field-meta.xml`, `fullName` `Note__c`,
>    `label` «Nota».
> 6. `fields/Book_A_Title__c.field-meta.xml`: same as
>    `objects/Book_List_Thread_Item__c/fields/Book_Title__c.field-meta.xml`, with
>    `fullName` `Book_A_Title__c`, `formula` `Item_A__r.Book__r.Name`, `label` «Título A».
> 7. `fields/Book_B_Title__c.field-meta.xml`: same, `fullName` `Book_B_Title__c`,
>    `formula` `Item_B__r.Book__r.Name`, `label` «Título B».
> 8. `fields/Unique_Key__c.field-meta.xml`: identical to
>    `objects/Book_List_Item__c/fields/Unique_Key__c.field-meta.xml`.
>
> Use the XML element order of the existing files. Report the files you created.

### 2. Permission set `LibraryManager` (before the tests)

ASCII order (`Book_List_Item_Link__c` sorts before `Book_List_Item__c`); do not touch
existing entries; same element order as existing entries.

- `fieldPermissions`, after `Book_Edition__c.Unique_Key__c` and before
  `Book_List_Item__c.Lane__c`, in this order: `Book_List_Item_Link__c.Book_A_Title__c`,
  `Book_List_Item_Link__c.Book_B_Title__c` (editable `false`, readable `true`),
  `Book_List_Item_Link__c.Item_A__c`, `Book_List_Item_Link__c.Item_B__c`,
  `Book_List_Item_Link__c.Note__c` (editable `true`, readable `true`),
  `Book_List_Item_Link__c.Unique_Key__c` (editable `false`, readable `true`).
- `objectPermissions` `Book_List_Item_Link__c` (create, delete, edit, read `true`; modify
  all, view all `false`): after `Book_Edition__c`, before `Book_List_Item__c`.
- No `tabSettings` yet (step 7).

### 3. Tests first — `test-writer`

No stub needed (DML only). Invoke `@agent-test-writer` (Agent tool,
`subagent_type: test-writer`) with this task file path. It creates
`BookListItemLinkTriggerTest` (+ `-meta.xml`), adds tests to `BookListItemTriggerTest` and
`BookListTriggerTest`, and returns the red. STOP and report (do not fix, do not ask for
changes, do not change permissions) if: it stops; red missing; any failure not an
assertion failure (e.g. `fields being inaccessible`, in particular in
`manualKeyIsOverwritten`); a test does not match the expected-red table; or any test of
another class fails.

Contract (conventions of the existing `BookEditionTriggerTest` for saves and
`ShelfTriggerTest` for delete blocks: `allOrNone` false; on a single rejection exactly one
error, `FIELD_CUSTOM_VALIDATION_EXCEPTION`, exact message, fields contain the named field
(delete: record-level); re-query stored values). A list needs `Name`; a book `Name`; an
item `Book_List__c`, `Book__c`, `Position__c`; a link `Book_List__c` (+ `Item_A__c`,
`Item_B__c` unless the test leaves them empty).

`BookListItemLinkTriggerTest`:

- `nameIsAutoNumber`: `Name` matches `LD-\d{5,}`.
- `titlesShowBookNames`: A = item of «Rebeca», B = item of «Jane Eyre» → `Book_A_Title__c`
  «Rebeca», `Book_B_Title__c` «Jane Eyre».
- `titlesFollowBookRename`: rename «Rebeca» to «Rebecca» → re-queried `Book_A_Title__c`
  «Rebecca».
- `missingAIsRejected`: B only → «Indica el libro A.» on `Item_A__c`.
- `missingBIsRejected`: A only → «Indica el libro B.» on `Item_B__c`.
- `bothMissingShowTogether`: neither → exactly two errors, one per field.
- `clearingBOnUpdateIsRejected`: saved link; update `Item_B__c` to null → «Indica el libro
  B.»; B still stored.
- `aFromOtherListIsRejected`: link in L1, A of L2, B of L1 → «El libro A tiene que ser de
  esta lista.» on `Item_A__c`.
- `bFromOtherListIsRejected`: A of L1, B of L2 → «El libro B tiene que ser de esta lista.»
  on `Item_B__c`.
- `sameItemIsRejected`: A = B = I1 → «Un libro no puede dialogar consigo mismo.» on
  `Item_B__c`.
- `otherListWinsOverSameItem`: link in L1, A = B = an item of L2 → exactly two errors:
  «El libro A tiene que ser de esta lista.» on `Item_A__c`, «El libro B tiene que ser de
  esta lista.» on `Item_B__c` (not the «same item» one).
- `missingBAndAFromOtherListShowTogether`: A of L2, no B, link in L1 → two errors: A
  «another list», B «Indica el libro B.».
- `differentPairsSave`: I1–I2 and I1–I3 in L → both saved.
- `samePairIsRejected`: I1–I2 exists; insert I1–I2 → «Estos dos libros ya dialogan en
  esta lista.» on `Item_B__c` (not `DUPLICATE_VALUE`).
- `reversedPairIsRejected`: I1–I2 exists; insert I2–I1 → same message.
- `changeBToRepeatPairIsRejected`: I1–I2 and I1–I3 exist; update the second's B to I2 →
  rejected with the pair message; still I3.
- `changeBToNewItemSucceeds`: I1–I2; update B to I4 → saved; key recomputed.
- `uniqueKeyIsSortedIds`: in L insert I1–I2 and I4–I3 (A = I4, B = I3) → on each link the
  key = the smaller of its two 18-char Ids (case-sensitive `compareTo`) + `|` + the larger.
- `manualKeyIsOverwritten`: insert with `Unique_Key__c = 'manual'` → computed; update only
  the key to `'otro'` → still computed.
- `listCannotBeChanged`: link in L1; update `Book_List__c` to L2 → not saved; still L1.
  (Assigning a non-reparentable master-detail on a record with Id may throw
  `SObjectException` «Field is not writeable» before any DML; either outcome counts as «not
  saved».)
- `deletingLinkKeepsItems`: delete I1–I2 → deleted; I1 and I2 exist.
- `deletingListDeletesLinks`: L with a link; delete L → 0 links for L.
- `bulkDistinctPairsSave`: 400 items in L (positions 1…400), 200 links I(2k)–I(2k+1) →
  200 saved.
- `bulkRejectsLaterReversedDuplicateOnly`: as before, but index 199 is the reverse of index
  0's pair → indexes 0–198 saved, index 199 rejected with the pair message, 199 stored (the
  first is saved, the later duplicate is rejected).

Added to `BookListItemTriggerTest` (message «No se puede borrar este libro de la lista
porque dialoga con otros. Borra antes sus diálogos.»):

- `deletingItemLinkedAsAIsBlocked`: I1–I2; delete I1 → rejected with exactly one
  record-level error with the message; I1 and the link exist; link's A still I1.
- `deletingItemLinkedAsBIsBlocked`: I1–I2; delete I2 → same.
- `itemInSeveralLinksGetsOneError`: I1–I2 and I3–I1; delete I1 → exactly one error.
- `deletingItemAfterDeletingLinksSucceeds`: I1–I2; delete the link; delete I1 → deleted.
- `bulkDeleteBlocksOnlyItemsWithLinks`: 200 items in L; links I0–I1, I2–I3, … over the
  first 100 items (50 links) → delete the 200 → 100 rejected with the message, 100 deleted.

Added to `BookListTriggerTest`:

- `deletingListDeletesEverythingInside`: L with 2 phases, 2 lanes, 3 items (each with phase
  and lane), 2 threads, 3 thread items, 2 links (I1–I2, I2–I3) → delete L succeeds; 0
  phases, lanes, items, threads, thread items and links left; the 3 books still exist.

**Expected red** (without `BookListItemLinkTrigger`, `BookListItemLinkHandler` and the
item delete branch):

| Test                                     | At red           | Why                                                                                                     |
| ---------------------------------------- | ---------------- | ------------------------------------------------------------------------------------------------------- |
| `nameIsAutoNumber`                       | expected to pass | auto number from metadata                                                                               |
| `titlesShowBookNames`                    | expected to pass | formulas from metadata                                                                                  |
| `titlesFollowBookRename`                 | expected to pass | formula evaluated on read                                                                               |
| `missingAIsRejected`                     | red on assertion | the lookup is optional in the platform                                                                  |
| `missingBIsRejected`                     | red on assertion | same                                                                                                    |
| `bothMissingShowTogether`                | red on assertion | same                                                                                                    |
| `clearingBOnUpdateIsRejected`            | red on assertion | same                                                                                                    |
| `aFromOtherListIsRejected`               | red on assertion | the platform does not compare lists                                                                     |
| `bFromOtherListIsRejected`               | red on assertion | same                                                                                                    |
| `sameItemIsRejected`                     | red on assertion | the platform allows A = B                                                                               |
| `otherListWinsOverSameItem`              | red on assertion | the platform saves it                                                                                   |
| `missingBAndAFromOtherListShowTogether`  | red on assertion | the platform saves it                                                                                   |
| `differentPairsSave`                     | expected to pass | plain inserts                                                                                           |
| `samePairIsRejected`                     | red on assertion | no uniqueness in the platform                                                                           |
| `reversedPairIsRejected`                 | red on assertion | same                                                                                                    |
| `changeBToRepeatPairIsRejected`          | red on assertion | same                                                                                                    |
| `changeBToNewItemSucceeds`               | red on assertion | saves, but nothing fills the key                                                                        |
| `uniqueKeyIsSortedIds`                   | red on assertion | nothing fills the key                                                                                   |
| `manualKeyIsOverwritten`                 | red on assertion | the manual value is stored                                                                              |
| `listCannotBeChanged`                    | expected to pass | master-detail not reparentable                                                                          |
| `deletingLinkKeepsItems`                 | expected to pass | nothing blocks it; items unaffected                                                                     |
| `deletingListDeletesLinks`               | expected to pass | master-detail cascade                                                                                   |
| `bulkDistinctPairsSave`                  | expected to pass | plain insert                                                                                            |
| `bulkRejectsLaterReversedDuplicateOnly`  | red on assertion | no uniqueness                                                                                           |
| `deletingItemLinkedAsAIsBlocked`         | red on assertion | SetNull: the platform deletes the item and clears the link's A                                          |
| `deletingItemLinkedAsBIsBlocked`         | red on assertion | same                                                                                                    |
| `itemInSeveralLinksGetsOneError`         | red on assertion | same                                                                                                    |
| `deletingItemAfterDeletingLinksSucceeds` | expected to pass | no links left (known case: «remove children, then delete»)                                              |
| `bulkDeleteBlocksOnlyItemsWithLinks`     | red on assertion | SetNull: all 200 are deleted                                                                            |
| `deletingListDeletesEverythingInside`    | expected to pass | master-detail cascade; must **stay** green after the item delete block (cascade runs no child triggers) |

### 4. `BookListItemLinkHandler`

`sf apex generate class --name BookListItemLinkHandler --output-dir force-app/main/default/classes`:
`public with sharing class BookListItemLinkHandler` with exactly one public static method:

```apex
public static void enforceRules(
  List<Book_List_Item_Link__c> newRecords,   // Trigger.new (before insert / before update)
  Map<Id, Book_List_Item_Link__c> oldMap     // Trigger.oldMap (null on insert)
)
```

For **every** record, in this order:

1. Key: if `Item_A__c` and `Item_B__c` are both non-null, `a = String.valueOf(Item_A__c)`,
   `b = String.valueOf(Item_B__c)`; `Unique_Key__c = a.compareTo(b) <= 0 ? a + '|' + b :
b + '|' + a`; otherwise `null`. Always overwrite.
2. `Item_A__c == null` → `Item_A__c.addError('Indica el libro A.')`;
   `Item_B__c == null` → `Item_B__c.addError('Indica el libro B.')`.
3. One query for the lists of all non-null A and B Ids of the batch:
   `SELECT Id, Book_List__c FROM Book_List_Item__c WHERE Id IN :itemIds WITH USER_MODE`.
   A non-null and its list ≠ the link's `Book_List__c` →
   `Item_A__c.addError('El libro A tiene que ser de esta lista.')`; B likewise with
   `'El libro B tiene que ser de esta lista.'` on `Item_B__c`. «A ok» / «B ok» = non-null
   and of this list.
4. A ok, B ok and `Item_A__c == Item_B__c` →
   `Item_B__c.addError('Un libro no puede dialogar consigo mismo.')`.
5. Pair (only when A ok, B ok and A ≠ B): checked if insert or key differs (`equals`) from
   the old key. Batch: first wins; later ones get
   `Item_B__c.addError('Estos dos libros ya dialogan en esta lista.')`. Database: one query
   `SELECT Unique_Key__c FROM Book_List_Item_Link__c WHERE Unique_Key__c IN :keys AND Id NOT IN :checkedIds WITH USER_MODE`;
   each winner whose key is returned gets the same error. No query when nothing is checked.

### 5. `BookListItemLinkTrigger`

`sf apex generate trigger --name BookListItemLinkTrigger --sobject Book_List_Item_Link__c --event "before insert,before update" --output-dir force-app/main/default/triggers`.
Body: one call `BookListItemLinkHandler.enforceRules(Trigger.new, Trigger.oldMap);`. No
`before delete`.

### 6. Item delete block

- `BookListItemHandler` gains exactly one public static method, with ApexDoc:

  ```apex
  /**
   * @description Blocks deleting list items that are in at least one link, on either
   * side, with one record-level error per item.
   * @param oldRecords Trigger.old of a before delete trigger.
   */
  public static void blockDeleteWithLinks(List<Book_List_Item__c> oldRecords)
  ```

  Body: `LocationHandler.blockDeleteWithChildren(oldRecords, Book_List_Item_Link__c.SObjectType, Book_List_Item_Link__c.Item_A__c, MESSAGE);`
  then build the list of records of `oldRecords` with `hasErrors()` false and call it again
  with `Book_List_Item_Link__c.Item_B__c`. `MESSAGE` = `private static final String`
  «No se puede borrar este libro de la lista porque dialoga con otros. Borra antes sus
  diálogos.».

- `BookListItemTrigger` (edit by hand): events `before insert, before update, before
delete`. If `Trigger.isDelete` → `BookListItemHandler.blockDeleteWithLinks(Trigger.old);`
  else → the two existing calls, unchanged.

### 7. Tab and `tabSettings`

- `sf schema generate tab --object Book_List_Item_Link__c --icon 14 --directory force-app/main/default/tabs`
  → `customObject` true, `motif` `Custom14: Hands`; other shape than
  `Copy__c.tab-meta.xml` → STOP.
- `LibraryManager` `tabSettings` `Book_List_Item_Link__c` `Visible`: after `Author__c`,
  before `Book_List_Item__c`.

### 8. Layouts

- New `force-app/main/default/layouts/Book_List_Item_Link__c-Book List Item Link Layout.layout-meta.xml`:
  same structure as `Book_List_Item__c-Book List Item Layout.layout-meta.xml` without its
  related lists, `layoutItems` in order: `Name` Readonly, `Book_List__c` Required,
  `Item_A__c` Edit, `Book_A_Title__c` Readonly, `Item_B__c` Edit, `Book_B_Title__c`
  Readonly, `Note__c` Edit. (`Item_A__c` / `Item_B__c` are `Edit`, not `Required`: the
  app enforces them.)
- `Book_List__c-Book List Layout.layout-meta.xml`: after the existing
  `Book_List_Thread__c.Book_List__c` related list (unchanged), add one `relatedLists` with
  `<fields>` in this order: `NAME`, `Book_A_Title__c`, `Book_B_Title__c`, then
  `<relatedList>Book_List_Item_Link__c.Book_List__c</relatedList>`.
- `Book_List_Item__c-Book List Item Layout.layout-meta.xml`: after the existing
  `Book_List_Thread_Item__c.Item__c` related list (unchanged), add in this order:
  1. `relatedLists` with `<fields>` `NAME`, `Book_B_Title__c`, `Note__c`, then
     `<relatedList>Book_List_Item_Link__c.Item_A__c</relatedList>`;
  2. `relatedLists` with `<fields>` `NAME`, `Book_A_Title__c`, `Note__c`, then
     `<relatedList>Book_List_Item_Link__c.Item_B__c</relatedList>`.
- No `sortField`, `sortOrder` or `excludeButtons`. Nothing else changes.
- If the deploy rejects `Note__c` (long text) as a related-list column, STOP and report the
  exact error; do not remove the column without the owner.

### 9. Gates and deploy

`scripts/gates/run-lint.sh`, `scripts/gates/run-tests.sh`, then
`sf project deploy start --source-dir force-app --target-org biblioteca` (owner approves).

### 10. UI confirmation by metadata

`sf project retrieve start --metadata "Layout:Book_List_Item_Link__c-Book List Item Link Layout" --metadata "Layout:Book_List__c-Book List Layout" --metadata "Layout:Book_List_Item__c-Book List Item Layout" --metadata CustomTab:Book_List_Item_Link__c --target-org biblioteca --target-metadata-dir <scratch>/007-07-ui-check --unzip`
(`<scratch>` = session scratchpad, absolute path). Check step 8 (Lista related lists:
Fases, Carriles, Libros, Hilos, Diálogos; item related lists: Hilos, Dialoga con (A),
Dialoga con (B)) and the tab motif. Any difference → STOP.

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] sf-admin assignment delivered exactly; differences listed at Gate B.
- [ ] Empty A / B → «Indica el libro A.» / «Indica el libro B.» (together when both);
      another list → «El libro A/B tiene que ser de esta lista.»; A = B → «Un libro no
      puede dialogar consigo mismo.» on `Item_B__c`; the error order on `Item_B__c` is
      empty → another list → same → repeated pair.
- [ ] Given I1–I2, when I1–I2 or I2–I1 is created or a link is changed into it (single or
      later in a 200 batch), then «Estos dos libros ya dialogan en esta lista.» on
      `Item_B__c`; key = sorted Ids, manual values overwritten.
- [ ] Titles A and B show the current book titles.
- [ ] Deleting an item in any link (either side) fails with exactly one record-level error
      «No se puede borrar este libro de la lista porque dialoga con otros. Borra antes sus
      diálogos.»; without links it is deleted.
- [ ] Deleting a list with phases, lanes, items, threads, thread items and links deletes
      everything without error; books stay.
- [ ] `LocationHandler` unchanged.
- [ ] Permission set, tab and layout diffs match steps 2, 7 and 8; retrieve check matches.
- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-tests.sh` green (Apex tests in the org, ≥ 90 % per class; Jest if LWC).
- [ ] Deployed to `biblioteca` with no errors.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

**Owner verification (only if the behaviour can only be seen in the org or is configured by clicks):**

- None: the owner accepts the visual part of this branch with the error-free deploy.

## Out of scope for this task

- Any change to phases, lanes, threads, thread items, `BookListNumbering`, `BookTrigger`.
- Restore from the recycle bin and `docs/behaviour/` (task 08). Manual test records.
