# Task 04 — Libro de la lista (`Book_List_Item__c`): book once per list, position, phase and lane of the same list, phase/lane delete blocks

Branch: feat/book-list
Depends on: 01 (`Book_List__c`), 02 (`Book_List_Phase__c`, `BookListNumbering`, `BookListPhaseTrigger`), 03 (`Book_List_Lane__c`, `BookListLaneTrigger`, Lista related lists Fases, Carriles, Hilos)
Next: 05
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

Deliver `Book_List_Item__c` («Libro de la lista») end to end: object and fields,
system-maintained `Unique_Key__c` and `Position_Key__c`; a book only once per list,
position integer > 0 unique in the list, phase and lane of the same list
(`BookListItemTrigger` → `BookListNumbering` + new `BookListItemHandler`); the delete
blocks «phase with books» and «lane with books» (`BookListPhaseTrigger`,
`BookListLaneTrigger` → `LocationHandler`); tests first; tab, layout, related lists
«Libros» on Lista, Fase and Carril, «Listas» on Libro, and `LibraryManager` access.

## Context (spec slice)

- Feature goal: a book list (`Book_List__c`, «Lista») is an ordered sequence of books
  (`Book__c`). Optional layers: phases (`Book_List_Phase__c`, ordered blocks; group books
  but do not order them), lanes (`Book_List_Lane__c`, parallel lines). A list may have no
  phases or lanes.
- Existing: `Book_List__c` (text `Name` unique in app); `Book_List_Phase__c` (master-detail
  `Book_List__c`, `Order__c` required, trigger `BookListPhaseTrigger` with before
  insert/update); `Book_List_Lane__c` (master-detail `Book_List__c`, trigger
  `BookListLaneTrigger` before insert/update); `BookListNumbering.enforceUniquePositiveInteger(newRecords,
oldMap, parentField, numberField, keyField, invalidMessage, duplicateMessage)` (task 02:
  rejects 0 / negatives / decimals with `invalidMessage` on the number, fills the key
  parent Id|integer, rejects repeats in batch — first wins — and in DB with
  `duplicateMessage`; invalid numbers are not checked as repeated; null number → empty key,
  no error). `Book__c` (`Name` «Título» required; `Reading_Status__c` required, default
  `Pending`; `BookTrigger` before delete blocks books with editions).
- `Book_List_Item__c`: label «Libro de la lista», plural «Libros de la lista» (= tab).
  Searchable, reportable; no activities, no history; sharing controlled by parent.

| Field (label)       | API name              | Type / rules                                                                                                                                                                                                                                                                 |
| ------------------- | --------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Número              | `Name`                | Auto number `LI-{00000}`, label «Número», starting number 1 **set explicitly** (first item of the org: `LI-00001`). In tests Salesforce numbers differently: accept `LI-` + 5 or more digits.                                                                                |
| Lista               | `Book_List__c`        | Master-detail to `Book_List__c`, not reparentable. Relationship `Items`, related list «Libros» on the list.                                                                                                                                                                  |
| Libro               | `Book__c`             | Lookup to `Book__c`, required, delete constraint Restrict («no permitir borrado»). Relationship `Book_List_Items`, related list «Listas» on the book. Can be changed.                                                                                                        |
| Fase                | `Phase__c`            | Lookup to `Book_List_Phase__c`, optional, delete constraint SetNull («borrar el valor»). Relationship `Items`, related list «Libros» on the phase.                                                                                                                           |
| Carril              | `Lane__c`             | Lookup to `Book_List_Lane__c`, optional, SetNull. Relationship `Items`, related list «Libros» on the lane.                                                                                                                                                                   |
| Posición            | `Position__c`         | Number(6,0), required (platform), integer > 0, unique in the list. The book's global order in the list.                                                                                                                                                                      |
| Estado de inclusión | `Inclusion_Status__c` | Picklist of the field itself (not a global value set), **restricted**, required, default `Included`. Values (API / label): `Included` «Incluido», `Candidate` «Candidato», `Extra` «Extra», `Discarded` «Descartado». Discarded items are not deleted: their status changes. |
| Justificación       | `Rationale__c`        | Long text area, optional (why the book is in the list). 32768, 10 lines.                                                                                                                                                                                                     |
| Notas               | `Notes__c`            | Long text area, optional. 32768, 10 lines.                                                                                                                                                                                                                                   |
| Clave única         | `Unique_Key__c`       | Text(100), Unique, case-sensitive: list Id `                                                                                                                                                                                                                                 | ` book Id.                   |
| Clave de posición   | `Position_Key__c`     | Text(100), Unique, case-sensitive: list Id `                                                                                                                                                                                                                                 | `position as integer (e.g.`… | 3`). |

### Rules on save (UI and API / data loads), owner decision

| When                          | Field         | Message                                            |
| ----------------------------- | ------------- | -------------------------------------------------- |
| book already in this list     | `Book__c`     | Este libro ya está en esta lista.                  |
| position 0, negative, decimal | `Position__c` | La posición debe ser un número entero mayor que 0. |
| position repeated in the list | `Position__c` | Ya hay un libro en esa posición en esta lista.     |
| phase from another list       | `Phase__c`    | La fase tiene que ser de esta lista.               |
| lane from another list        | `Lane__c`     | El carril tiene que ser de esta lista.             |

- Same book in another list → allowed. Same position in another list → allowed. In one
  load with two equal books (or positions) in the same list: the first is saved, the next
  rejected.
- Not rounded: 3.5 by API is rejected. 3.0 is the integer 3.
- One error per field: an invalid position is not checked as repeated. Errors on different
  fields are shown together.
- `Book__c`, `Position__c`, `Inclusion_Status__c` (and the master-detail): platform
  required, generic message.
- What can change after creation: not the list (delete and recreate). The book (not
  repeated in the list), phase and lane (of the same list), position, status, rationale and
  notes can change and are checked again on save.
- Keys: filled by the system on every save; manual/API values overwritten; Unique flag only
  a safety net; 18-char Ids; a missing part or an invalid number → empty key.

### Delete (owner decision)

- A phase or lane with items cannot be deleted directly. Record-level error (not a field):
  - phase: «No se puede borrar esta fase porque tiene libros. Quítaselos o asígnalos a otra
    fase antes de borrarla.»
  - lane: «No se puede borrar este carril porque tiene libros. Quítaselos o asígnalos a otro
    carril antes de borrarlo.»
- A phase or lane without items is deleted normally (e.g. after moving its items to another
  phase/lane or leaving them empty).
- Why SetNull + app block (accepted analysis): with Restrict on the in-list lookups, the
  whole-list cascade delete might be blocked. With SetNull, deleting a list deletes its
  phases, lanes and items without error. Salesforce does not run the before-delete triggers
  of records deleted by a master-detail cascade, so these blocks only act on direct
  deletes. This is checked by test `deletingListWithPhasesLanesAndItemsDeletesAll`.
- Deleting an item directly is allowed (no links exist yet; the «item with links» block
  comes in task 07).
- A book (`Book__c`) in a list cannot be deleted: until task 05 this is the platform's
  generic Restrict error; task 05 adds the Spanish message.

### Layouts, tab, permissions (owner decision)

- Layout «Libro de la lista», section «Información», in order: Número (read-only), Lista,
  Libro, Posición, Estado de inclusión, Fase, Carril, Justificación, Notas. No keys.
- Related lists (row order: platform's, no custom sort):

  | On layout of      | Related list | Columns                                                    |
  | ----------------- | ------------ | ---------------------------------------------------------- |
  | Lista             | Libros       | Número, Posición, Libro, Estado de inclusión, Fase, Carril |
  | Fase              | Libros       | Número, Posición, Libro, Estado de inclusión, Carril       |
  | Carril            | Libros       | Número, Posición, Libro, Estado de inclusión, Fase         |
  | Libro (`Book__c`) | Listas       | Número, Lista, Posición, Estado de inclusión               |

  On the Lista the final order is Fases, Carriles, **Libros**, Hilos (Diálogos in task 07).

- Tab «Libros de la lista», icon `Custom11: Star`, `Visible` in `LibraryManager`.
- `LibraryManager`: create, read, edit, delete on `Book_List_Item__c`, no view all / modify
  all. `Phase__c`, `Lane__c`, `Rationale__c`, `Notes__c` read and edit; `Unique_Key__c`,
  `Position_Key__c` read-only; `Book__c`, `Position__c`, `Inclusion_Status__c`,
  `Book_List__c` no field permission.

### Project rules that apply

- Apex names approved: trigger `BookListItemTrigger`, class `BookListItemHandler`, tests in
  `BookListItemTriggerTest`; the phase/lane delete-block tests go into the existing
  `BookListPhaseTriggerTest` and `BookListLaneTriggerTest`. `LocationHandler` and
  `BookListNumbering` reused **unchanged**. No other classes.
- API names English, labels Spanish; no `gender`. Picklist values exactly as listed. Apex
  `with sharing`, `WITH USER_MODE`, no SOQL/DML in loops; `equals()` for key strings.
  Bulk tests (200), ≥ 90 % per class, red → green. Only `test-writer` writes tests.
- `sf-admin verdict (task 01): yes` in `.claude/status.md` → sf-admin writes object and
  fields. Tabs: `sf schema generate tab`, `--directory` ending in `/tabs`; `tabSettings`
  with its tab. Retrieve-to-verify with `--target-metadata-dir <scratchpad>/<dir> --unzip`.
- Field permissions before the tests (avoids «fields being inaccessible»). Updates in
  tests: see `.claude/agents/test-writer.md` § Known platform traps (records with
  `Book_List__c` are updated as `new X(Id = …, <changed field>)`).
- `guard-bash.py` blocks shell commands mentioning a test class name. Gates exactly as
  `.claude/instructions/gates.md`.

## Work order

`Book_List_Item__c` and `BookListItemHandler` do not exist today. If you find an
equivalent, STOP and ask.

### 1. Object and fields — sf-admin

Read `sf-admin verdict (task 01): …` in `.claude/status.md`. `yes` → invoke the Agent tool
with `subagent_type: sf-admin` and exactly the assignment below (verbatim). Other value or
missing → STOP and ask. Compare element by element; list differences at Gate B; wrong or
missing → STOP and report.

> Create the custom object `Book_List_Item__c` and its ten custom fields in
> `force-app/main/default/objects/Book_List_Item__c/`. Nothing else: no validation rules,
> no other objects, layouts, tabs or permission sets.
>
> 1. `Book_List_Item__c.object-meta.xml`: same elements and values as
>    `force-app/main/default/objects/Book_Edition__c/Book_Edition__c.object-meta.xml`,
>    except `label` «Libro de la lista», `pluralLabel` «Libros de la lista», and
>    `nameField` `displayFormat` `LI-{00000}` (label «Número», `startingNumber` 1, type
>    AutoNumber, same element order). Do NOT add `gender`.
> 2. `fields/Book_List__c.field-meta.xml`: same as
>    `objects/Book_List_Phase__c/fields/Book_List__c.field-meta.xml`, except
>    `relationshipLabel` «Libros», `relationshipName` `Items`.
> 3. `fields/Book__c.field-meta.xml`: `fullName` `Book__c`, `deleteConstraint` Restrict,
>    `label` «Libro», `referenceTo` `Book__c`, `relationshipLabel` «Listas»,
>    `relationshipName` `Book_List_Items`, `required` true, `trackTrending` false, `type`
>    Lookup (same shape as `objects/Book_Edition__c/fields/Book__c.field-meta.xml`).
> 4. `fields/Phase__c.field-meta.xml`: `fullName` `Phase__c`, `deleteConstraint` SetNull,
>    `label` «Fase», `referenceTo` `Book_List_Phase__c`, `relationshipLabel` «Libros»,
>    `relationshipName` `Items`, `required` false, `trackTrending` false, `type` Lookup
>    (same shape as `objects/Edition__c/fields/Collection__c.field-meta.xml`).
> 5. `fields/Lane__c.field-meta.xml`: same as item 4 with `fullName` `Lane__c`, `label`
>    «Carril», `referenceTo` `Book_List_Lane__c`.
> 6. `fields/Position__c.field-meta.xml`: same as
>    `objects/Book_List_Phase__c/fields/Order__c.field-meta.xml` (Number, precision 6,
>    scale 0, required true), with `fullName` `Position__c`, `label` «Posición».
> 7. `fields/Inclusion_Status__c.field-meta.xml`: same shape as
>    `objects/Book_Author__c/fields/Role__c.field-meta.xml` (Picklist, `required` true,
>    `restricted` true, `sorted` false), `fullName` `Inclusion_Status__c`, `label` «Estado
>    de inclusión», values in this order: `Included` «Incluido» (`default` true),
>    `Candidate` «Candidato», `Extra` «Extra», `Discarded` «Descartado» (`default` false).
> 8. `fields/Rationale__c.field-meta.xml`: same as
>    `objects/Book_List_Phase__c/fields/Description__c.field-meta.xml`, `fullName`
>    `Rationale__c`, `label` «Justificación».
> 9. `fields/Notes__c.field-meta.xml`: same, `fullName` `Notes__c`, `label` «Notas».
> 10. `fields/Unique_Key__c.field-meta.xml`: identical to
>     `objects/Book_List_Phase__c/fields/Unique_Key__c.field-meta.xml`.
> 11. `fields/Position_Key__c.field-meta.xml`: same as item 10 with `fullName`
>     `Position_Key__c`, `label` «Clave de posición».
>
> Use the XML element order of the existing files. Report the files you created.

If the deploy rejects `startingNumber` or `SetNull`, STOP and report the exact error.

### 2. Permission set `LibraryManager` (before the tests)

ASCII order (`Book_List_Item__c` sorts before `Book_List_Lane__c`); do not touch existing
entries; same element order as existing entries.

- `fieldPermissions`, after `Book_Edition__c.Unique_Key__c` and before
  `Book_List_Lane__c.Description__c`, in this order: `Book_List_Item__c.Lane__c`,
  `Book_List_Item__c.Notes__c`, `Book_List_Item__c.Phase__c` (each editable `true`,
  readable `true`), `Book_List_Item__c.Position_Key__c` (editable `false`, readable
  `true`), `Book_List_Item__c.Rationale__c` (editable `true`, readable `true`),
  `Book_List_Item__c.Unique_Key__c` (editable `false`, readable `true`).
- `objectPermissions` `Book_List_Item__c` (create, delete, edit, read `true`; modify all,
  view all `false`): after `Book_Edition__c`, before `Book_List_Lane__c`.
- No `tabSettings` yet (step 7).

### 3. Tests first — `test-writer`

No stub needed (DML only). Invoke `@agent-test-writer` (Agent tool,
`subagent_type: test-writer`) with this task file path. It creates
`BookListItemTriggerTest` (+ `-meta.xml`) and adds tests to `BookListPhaseTriggerTest` and
`BookListLaneTriggerTest`, and returns the red. STOP and report (do not fix, do not ask for
changes, do not change permissions) if: it stops; red missing; any failure not an assertion
failure (e.g. `fields being inaccessible`, in particular in `manualKeysAreOverwritten`); a
test does not match the expected-red table; or any test of another class fails.

Contract (conventions of the existing `BookEditionTriggerTest` for saves and
`ShelfTriggerTest` for delete blocks: `Database.SaveResult` / `Database.DeleteResult` with
`allOrNone` false; on a single rejection exactly one error,
`FIELD_CUSTOM_VALIDATION_EXCEPTION`, exact message, fields contain the named field (for
delete blocks: record-level, no field); re-query stored values). A book needs only `Name`.
A list needs `Name`; a phase `Name`, `Book_List__c`, `Order__c`; a lane `Name`,
`Book_List__c`. An item needs `Book_List__c`, `Book__c`, `Position__c`.

`BookListItemTriggerTest`:

- `nameIsAutoNumber`: `Name` matches `LI-\d{5,}`.
- `inclusionStatusDefaultsToIncluded`: insert without status → stored `Included`.
- `everyInclusionStatusSaves`: four items with `Included`, `Candidate`, `Extra`,
  `Discarded` → all saved.
- `unknownInclusionStatusIsRejected`: status `'Wishlist'` → not saved (no message
  assertion).
- `missingBookIsRejected`, `missingPositionIsRejected`: not saved (no message assertion).
- `sameBookTwiceInListIsRejected`: B in L (pos 1); B in L again (pos 2) → «Este libro ya
  está en esta lista.» on `Book__c` (not `DUPLICATE_VALUE`).
- `sameBookInOtherListIsAllowed`: B in L1 and in L2 → both saved.
- `changeBookToOneAlreadyInListIsRejected`: B1 (pos 1), B2 (pos 2) in L; change the B2
  item's book to B1 → rejected with the message; still B2.
- `changeBookToNewOneSucceeds`: B1 in L; change to B3 → saved; `Unique_Key__c` = L|B3.
- `uniqueKeyIsListPipeBook`: key = L's 18-char Id + `|` + B's 18-char Id.
- `zeroPositionIsRejected`, `negativePositionIsRejected`, `decimalPositionIsRejected`:
  0, −1, 2.5 → each «La posición debe ser un número entero mayor que 0.» on
  `Position__c`.
- `duplicatePositionInListIsRejected`: pos 1 in L; another book at pos 1 in L → «Ya hay un
  libro en esa posición en esta lista.» on `Position__c`.
- `samePositionInOtherListIsAllowed`: pos 1 in L1 and L2 → both saved.
- `changePositionToExistingIsRejected`: positions 1, 2 in L; update 2 → 1 → rejected; still 2.
- `positionKeyIsListPipeInteger`: pos 30 → `Position_Key__c` = L's Id + `|30`.
- `manualKeysAreOverwritten`: insert with both keys `'manual'` → computed; update only both
  keys to `'otro'` → still computed.
- `discardedItemStays`: update status to `Discarded` → saved; the item still exists.
- `noPhaseNoLaneSaves`: item without phase and lane → saved.
- `phaseAndLaneOfSameListSave`: phase P and lane C of L → item in L with P and C saved.
- `phaseFromOtherListIsRejected`: P of L2; item in L1 with P → «La fase tiene que ser de
  esta lista.» on `Phase__c`.
- `laneFromOtherListIsRejected`: C of L2; item in L1 with C → «El carril tiene que ser de
  esta lista.» on `Lane__c`.
- `changePhaseToOtherListIsRejected`: item in L1 without phase; update `Phase__c` to a
  phase of L2 → rejected with the phase message.
- `phaseAndLaneFromOtherListShowTogether`: both from L2, item in L1 → exactly two errors,
  phase message on `Phase__c` and lane message on `Lane__c`.
- `invalidPositionAndRepeatedBookShowTogether`: B at pos 1 in L; insert B at pos 0 in L →
  exactly two errors: book message on `Book__c`, invalid-position message on
  `Position__c`.
- `listCannotBeChanged`: item in L1; update `Book_List__c` to L2 → not saved; still L1.
  (Known: assigning a non-reparentable master-detail on a record with Id may throw
  `SObjectException` «Field is not writeable» before any DML; either that exception or a
  failed save counts as «not saved».)
- `deletingItemDirectlySucceeds`: delete an item → deleted; its book still exists.
- `deletingListWithPhasesLanesAndItemsDeletesAll`: L with 2 phases, 2 lanes and 3 items
  (each with a phase and a lane) → delete L succeeds; 0 phases, lanes and items left for L;
  the 3 books still exist.
- `bulkDistinctSave`: 200 books, one list, positions 1…200 → 200 saved.
- `bulkRejectsLaterDuplicatesOnly`: 200 items in L, distinct except index 198 repeats index
  0's book (other position) and index 199 repeats index 0's position (other book) → indexes
  0–197 saved; index 198 gets the book message; index 199 gets the position message (the
  first is saved, the later duplicates are rejected); 198 stored.
- `bulkInvalidPositionsAreNotDuplicates`: two items in one load, same list, both position 0
  (different books) → both get the invalid-position message.
- `bulkPhaseFromOtherList`: 200 items in L1, the even ones with a phase of L2, the odd ones
  with a phase of L1 → 100 saved, 100 rejected with the phase message.

Added to `BookListPhaseTriggerTest` (message «No se puede borrar esta fase porque tiene
libros. Quítaselos o asígnalos a otra fase antes de borrarla.»):

- `deletingPhaseWithBooksIsBlocked`: P with one item → delete rejected with exactly one
  record-level error with the message; P exists; the item's `Phase__c` is still P.
- `deletingPhaseWithoutBooksSucceeds`: P without items → deleted.
- `deletingPhaseAfterMovingBooksSucceeds`: P with one item; move the item to P2 → delete P
  succeeds; the item is in P2.
- `bulkDeleteBlocksOnlyPhasesWithBooks`: 200 phases in L; one item in each even-index phase
  (100 items, distinct books and positions); delete the 200 → 100 rejected with the
  message, 100 deleted.

Added to `BookListLaneTriggerTest` (message «No se puede borrar este carril porque tiene
libros. Quítaselos o asígnalos a otro carril antes de borrarlo.»): the same four tests with
lanes: `deletingLaneWithBooksIsBlocked`, `deletingLaneWithoutBooksSucceeds`,
`deletingLaneAfterMovingBooksSucceeds`, `bulkDeleteBlocksOnlyLanesWithBooks`.

**Expected red** (without `BookListItemTrigger`, `BookListItemHandler` and the delete
branches):

| Test                                                                                | At red           | Why                                                                                                 |
| ----------------------------------------------------------------------------------- | ---------------- | --------------------------------------------------------------------------------------------------- |
| `nameIsAutoNumber`                                                                  | expected to pass | auto number from metadata                                                                           |
| `inclusionStatusDefaultsToIncluded`                                                 | expected to pass | picklist default                                                                                    |
| `everyInclusionStatusSaves`                                                         | expected to pass | valid picklist values                                                                               |
| `unknownInclusionStatusIsRejected`                                                  | expected to pass | restricted picklist                                                                                 |
| `missingBookIsRejected`, `missingPositionIsRejected`                                | expected to pass | required fields                                                                                     |
| `sameBookTwiceInListIsRejected`                                                     | red on assertion | no uniqueness in the platform                                                                       |
| `sameBookInOtherListIsAllowed`                                                      | expected to pass | no uniqueness at all                                                                                |
| `changeBookToOneAlreadyInListIsRejected`                                            | red on assertion | no uniqueness                                                                                       |
| `changeBookToNewOneSucceeds`                                                        | red on assertion | saves, but nothing fills the key                                                                    |
| `uniqueKeyIsListPipeBook`                                                           | red on assertion | nothing fills the key                                                                               |
| `zeroPositionIsRejected`, `negativePositionIsRejected`, `decimalPositionIsRejected` | red on assertion | the platform accepts them via Apex DML                                                              |
| `duplicatePositionInListIsRejected`                                                 | red on assertion | no uniqueness                                                                                       |
| `samePositionInOtherListIsAllowed`                                                  | expected to pass | no uniqueness at all                                                                                |
| `changePositionToExistingIsRejected`                                                | red on assertion | no uniqueness                                                                                       |
| `positionKeyIsListPipeInteger`                                                      | red on assertion | nothing fills the key                                                                               |
| `manualKeysAreOverwritten`                                                          | red on assertion | manual values stored as typed                                                                       |
| `discardedItemStays`                                                                | expected to pass | plain update                                                                                        |
| `noPhaseNoLaneSaves`                                                                | expected to pass | optional lookups                                                                                    |
| `phaseAndLaneOfSameListSave`                                                        | expected to pass | plain insert                                                                                        |
| `phaseFromOtherListIsRejected`                                                      | red on assertion | the platform does not compare lists                                                                 |
| `laneFromOtherListIsRejected`                                                       | red on assertion | same                                                                                                |
| `changePhaseToOtherListIsRejected`                                                  | red on assertion | same                                                                                                |
| `phaseAndLaneFromOtherListShowTogether`                                             | red on assertion | same                                                                                                |
| `invalidPositionAndRepeatedBookShowTogether`                                        | red on assertion | the platform saves it                                                                               |
| `listCannotBeChanged`                                                               | expected to pass | master-detail not reparentable                                                                      |
| `deletingItemDirectlySucceeds`                                                      | expected to pass | nothing blocks it                                                                                   |
| `deletingListWithPhasesLanesAndItemsDeletesAll`                                     | expected to pass | master-detail cascade; must **stay** green after the delete blocks (cascade runs no child triggers) |
| `bulkDistinctSave`                                                                  | expected to pass | plain insert                                                                                        |
| `bulkRejectsLaterDuplicatesOnly`                                                    | red on assertion | no uniqueness                                                                                       |
| `bulkInvalidPositionsAreNotDuplicates`                                              | red on assertion | the platform saves 0                                                                                |
| `bulkPhaseFromOtherList`                                                            | red on assertion | the platform does not compare lists                                                                 |
| `deletingPhaseWithBooksIsBlocked` / `deletingLaneWithBooksIsBlocked`                | red on assertion | SetNull: the platform deletes it and clears the item's lookup                                       |
| `deletingPhaseWithoutBooksSucceeds` / `deletingLaneWithoutBooksSucceeds`            | expected to pass | nothing blocks it                                                                                   |
| `deletingPhaseAfterMovingBooksSucceeds` / `deletingLaneAfterMovingBooksSucceeds`    | expected to pass | no items left on it (known case: «remove children, then delete»)                                    |
| `bulkDeleteBlocksOnlyPhasesWithBooks` / `bulkDeleteBlocksOnlyLanesWithBooks`        | red on assertion | SetNull: all 200 are deleted                                                                        |

### 4. `BookListItemHandler`

`sf apex generate class --name BookListItemHandler --output-dir force-app/main/default/classes`:
`public with sharing class BookListItemHandler` with exactly one public static method (task
07 adds a second one):

```apex
public static void enforceRules(
  List<Book_List_Item__c> newRecords,   // Trigger.new (before insert / before update)
  Map<Id, Book_List_Item__c> oldMap     // Trigger.oldMap (null on insert)
)
```

1. For **every** record: `Unique_Key__c` = `String.valueOf(Book_List__c) + '|' +
String.valueOf(Book__c)` if both are non-null, else `null`. Always overwrite.
2. Book once per list (same pattern as `BookEditionHandler`): a record is checked if its
   key is non-null and it is an insert or its key differs (`equals`) from
   `oldMap.get(Id).Unique_Key__c`. Batch: first wins; later ones get
   `Book__c.addError('Este libro ya está en esta lista.')`. Database: one query
   `SELECT Unique_Key__c FROM Book_List_Item__c WHERE Unique_Key__c IN :keys AND Id NOT IN :checkedIds WITH USER_MODE`;
   each winner whose key is returned gets the same error. No query when nothing is checked.
3. Phase and lane of the same list, checked on **every** save: collect the non-null
   `Phase__c` and `Lane__c` Ids; one query each (only if its set is non-empty):
   `SELECT Id, Book_List__c FROM Book_List_Phase__c WHERE Id IN :phaseIds WITH USER_MODE`
   and the same on `Book_List_Lane__c`. A record whose phase's `Book_List__c` differs from
   its own `Book_List__c` gets `Phase__c.addError('La fase tiene que ser de esta lista.')`;
   lane → `Lane__c.addError('El carril tiene que ser de esta lista.')`.

### 5. `BookListItemTrigger`

`sf apex generate trigger --name BookListItemTrigger --sobject Book_List_Item__c --event "before insert,before update" --output-dir force-app/main/default/triggers`.
Body, two calls in this order:

```apex
BookListNumbering.enforceUniquePositiveInteger(
  Trigger.new,
  Trigger.oldMap,
  Book_List_Item__c.Book_List__c,
  Book_List_Item__c.Position__c,
  Book_List_Item__c.Position_Key__c,
  'La posición debe ser un número entero mayor que 0.',
  'Ya hay un libro en esa posición en esta lista.'
);
BookListItemHandler.enforceRules(Trigger.new, Trigger.oldMap);
```

No `before delete` yet (task 07).

### 6. Delete blocks on phase and lane

Edit the existing triggers by hand (the generator does not modify existing triggers):

- `BookListPhaseTrigger`: events `before insert, before update, before delete`. If
  `Trigger.isDelete` →
  `LocationHandler.blockDeleteWithChildren(Trigger.old, Book_List_Item__c.SObjectType, Book_List_Item__c.Phase__c, 'No se puede borrar esta fase porque tiene libros. Quítaselos o asígnalos a otra fase antes de borrarla.');`
  else → the two existing calls, unchanged (same shape as `ShelfTrigger`).
- `BookListLaneTrigger`: same, with `Book_List_Item__c.Lane__c` and «No se puede borrar
  este carril porque tiene libros. Quítaselos o asígnalos a otro carril antes de
  borrarlo.»; else → the existing call, unchanged.

### 7. Tab and `tabSettings`

- `sf schema generate tab --object Book_List_Item__c --icon 11 --directory force-app/main/default/tabs`
  → `customObject` true, `motif` `Custom11: Star`; other shape than `Copy__c.tab-meta.xml`
  → STOP.
- `LibraryManager` `tabSettings` `Book_List_Item__c` `Visible`: after `Author__c`, before
  `Book_List_Lane__c`.

### 8. Layouts

- New `force-app/main/default/layouts/Book_List_Item__c-Book List Item Layout.layout-meta.xml`:
  same structure as `Book_List_Phase__c-Book List Phase Layout.layout-meta.xml`,
  `layoutItems` in order: `Name` Readonly, `Book_List__c` Required, `Book__c` Required,
  `Position__c` Required, `Inclusion_Status__c` Required, `Phase__c` Edit, `Lane__c` Edit,
  `Rationale__c` Edit, `Notes__c` Edit. No related lists yet (tasks 06 and 07).
- `Book_List__c-Book List Layout.layout-meta.xml`: insert, between the
  `Book_List_Lane__c.Book_List__c` and `Book_List_Thread__c.Book_List__c` related lists
  (both unchanged), one `relatedLists`: `<fields>NAME</fields>`,
  `<fields>Position__c</fields>`, `<fields>Book__c</fields>`,
  `<fields>Inclusion_Status__c</fields>`, `<fields>Phase__c</fields>`,
  `<fields>Lane__c</fields>`, `<relatedList>Book_List_Item__c.Book_List__c</relatedList>`.
- `Book_List_Phase__c-Book List Phase Layout.layout-meta.xml`: add after `layoutSections`
  one `relatedLists` with `<fields>` in this order: `NAME`, `Position__c`, `Book__c`, `Inclusion_Status__c`, `Lane__c`,
  `<relatedList>Book_List_Item__c.Phase__c</relatedList>`.
- `Book_List_Lane__c-Book List Lane Layout.layout-meta.xml`: add after `layoutSections`
  one `relatedLists` with `<fields>` in this order: `NAME`, `Position__c`, `Book__c`, `Inclusion_Status__c`, `Phase__c`,
  `<relatedList>Book_List_Item__c.Lane__c</relatedList>`.
- `Book__c-Book Layout.layout-meta.xml`: add a third `relatedLists`, right after the
  existing `Book_Edition__c.Book__c` one (the two existing ones unchanged), with `<fields>`
  in this order: `NAME`,
  `Book_List__c`, `Position__c`, `Inclusion_Status__c`,
  `<relatedList>Book_List_Item__c.Book__c</relatedList>`.
- No `sortField`, `sortOrder` or `excludeButtons`. Nothing else changes.

### 9. Gates and deploy

`scripts/gates/run-lint.sh`, `scripts/gates/run-tests.sh`, then
`sf project deploy start --source-dir force-app --target-org biblioteca` (owner approves).

### 10. UI confirmation by metadata

`sf project retrieve start --metadata "Layout:Book_List_Item__c-Book List Item Layout" --metadata "Layout:Book_List__c-Book List Layout" --metadata "Layout:Book_List_Phase__c-Book List Phase Layout" --metadata "Layout:Book_List_Lane__c-Book List Lane Layout" --metadata "Layout:Book__c-Book Layout" --metadata CustomTab:Book_List_Item__c --target-org biblioteca --target-metadata-dir <scratch>/007-04-ui-check --unzip`
(`<scratch>` = session scratchpad, absolute path). Check every item, column and order of
step 8 (Lista related lists: Fases, Carriles, Libros, Hilos) and the tab motif. Any
difference → STOP.

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] sf-admin assignment delivered exactly; differences listed at Gate B.
- [ ] Given B in L, when B is added to L again or another item of L is changed to B (single
      or later in a 200 batch), then rejected with exactly one error «Este libro ya está en
      esta lista.» on `Book__c`; B in another list is saved.
- [ ] Position 0 / −1 / 2.5 → «La posición debe ser un número entero mayor que 0.», not
      checked as repeated; a repeated position in L → «Ya hay un libro en esa posición en
      esta lista.»; keys list|book and list|position on every save, manual values
      overwritten.
- [ ] Phase / lane of another list → their messages, together when both.
- [ ] Deleting a phase / lane with items fails with its exact record-level message (also in
      bulk, only those with items); without items it is deleted; deleting a whole list with
      phases, lanes and items deletes everything without error.
- [ ] `LocationHandler`, `BookListNumbering` unchanged.
- [ ] Permission set, tab and layout diffs match steps 2, 7 and 8; retrieve check matches.
- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-tests.sh` green (Apex tests in the org, ≥ 90 % per class; Jest if LWC).
- [ ] Deployed to `biblioteca` with no errors.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

**Owner verification (only if the behaviour can only be seen in the org or is configured by clicks):**

- None: the owner accepts the visual part of this branch with the error-free deploy.

## Out of scope for this task

- The Spanish message when deleting a book that is in a list (task 05); until then the
  platform's Restrict error.
- Thread items (task 06), links «dialoga con» and the «item with links» block (task 07).
- Any change to `BookTrigger`, `BookHandler`, `LocationHandler`, `BookListNumbering`.
- Automatic renumbering, custom related-list sort. Restore from the recycle bin and
  `docs/behaviour/` (task 08). Manual test records.
