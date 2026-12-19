# Task 04 — Trim the existing Apex tests to the testing rules

Branch: feat/book-edition-service
Depends on: 03 (all existing tests carry the guard flags; 404 methods pass today)
Next: 05
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

Cut the Apex suite from 404 methods to 200 by applying `.claude/rules/testing.md`.
To do it, move the edge cases of the shared mechanisms into their own test classes
(including the new `BookListNumberingTest`) and remove from each object class what is
redundant, platform or proves nothing. Tests only: no production code changes.

## Context (spec slice)

Owner's request (2026-12-19): the suite has 404 methods and takes more than 7 minutes. Most
of it is redundant. Rules applied (from `.claude/rules/testing.md` and
`.claude/agents/test-writer.md`):

- **R1 — Shared logic is tested once.** A mechanism used by several objects is tested in
  depth only in its own test class. Each object keeps only wiring tests: one case per
  inherited behaviour. When a mechanism class does not cover an edge case, the case is
  **added to the mechanism class** and removed from the object classes.
- **R2 — One case, one test.** Variants of the same case collapse into one.
- **R3 — Do not test the platform.** Examples: `Name` trimming, required fields and lookups,
  defaults, restricted picklists, field length, formulas, auto-number, master-detail not
  reparentable, cascade delete, native Restrict.
- **R4 — Bulk: exactly one 200-record test per trigger.** Logic inside one load is tested
  with 2–3 records.
- **R5 — No tests that prove nothing** (they pass whatever the code does).

Shared mechanisms and their users:

- `RecordNameUniqueness.enforce(List<SObject> newRecords, Map<Id, SObject> oldMap, String duplicateMessage)`
  — required, unique `Name` per object, ignoring case, accents (except `ñ`; `ç` → `c`) and
  outer spaces; inner spaces count; LIKE metacharacters literal; the record itself is
  excluded. Users: `Collection__c`, `Universe__c`, `Saga__c`, `House__c`, `Author__c`,
  `Book_List__c`. Test class: `RecordNameUniquenessTest`, which calls `enforce` directly
  with in-memory `Collection__c` records.
- `LocationHandler.enforceUniqueNameInParent(...)` — required, trimmed `Name`;
  `Unique_Key__c` = parent Id + `|` + lowercased name (accents and inner spaces count);
  unique inside its parent, first in the batch wins. Users: `Room__c`, `Bookcase__c`,
  `Shelf__c`, `Book_List_Phase__c`, `Book_List_Lane__c`, `Book_List_Thread__c`.
- `LocationHandler.blockDeleteWithChildren(...)` — record-level error on each record that
  still has children, one error per record whatever the number of children; records
  without children are deleted. Users: `House__c`, `Room__c`, `Bookcase__c`, `Shelf__c`,
  `Collection__c`, `Saga__c`, `Author__c`, `Book__c` (editions and, through
  `BookHandler.blockDeleteInLists`, lists), `Edition__c`, `Book_List_Phase__c`,
  `Book_List_Lane__c`, `Book_List_Item__c` (through `BookListItemHandler.blockDeleteWithLinks`).
  NOT used by `Universe__c`, whose delete block is its own trigger code.
- Test class of both `LocationHandler` methods: `LocationHandlerTest`. It uses `Room__c`
  through DML, under a `House__c`. `RoomTrigger` messages are «Ya existe una habitación con
  ese nombre en esta casa.» (duplicate) and «No se puede borrar esta habitación porque
  tiene estanterías. Bórralas o muévelas a otra habitación antes de borrarla.» (delete).
  A `Bookcase__c` needs `Name` and `Room__c`.
- `BookListNumbering.enforceUniquePositiveInteger(List<SObject> newRecords, Map<Id, SObject> oldMap, Schema.SObjectField parentField, Schema.SObjectField numberField, Schema.SObjectField keyField, String invalidMessage, String duplicateMessage)`
  (the class exists; this is its signature). Behaviour:
  - a number that is not null and is ≤ 0 or has decimals → `invalidMessage` on
    `numberField`, key `null`, never checked as repeated;
  - number or parent null → key `null`, not checked;
  - otherwise key = parent Id + `|` + the integer (`3.0` → `|3`), always recomputed (a
    manual value is overwritten);
  - on update, a record whose key did not change is not checked;
  - first in the batch wins (later ones get `duplicateMessage` on `numberField`);
  - a key already used by another record in the database → `duplicateMessage`;
  - the record itself is excluded.
    Users: `Book_List_Phase__c` (`Order__c`/`Order_Key__c`, parent `Book_List__c`),
    `Book_List_Item__c` (`Position__c`/`Position_Key__c`, parent `Book_List__c`),
    `Book_List_Thread_Item__c` (`Order__c`/`Order_Key__c`, parent `Thread__c`).
    It has no test class today: this task creates `BookListNumberingTest`.
- Deleting a `Book_List__c` cascades (master-detail, platform) to phases, lanes, items,
  threads, thread items and links without running their delete triggers. Phase and lane
  lookups on the item are SetNull, so the cascade is not blocked (decision 2026-12-13,
  branch 007). One test keeps this guarded:
  `BookListTriggerTest.deletingListDeletesEverythingInside`.

## Work order

### 1. Tests — `test-writer`

No metadata, no stub (the three mechanism classes exist with the signatures above). Invoke
`@agent-test-writer` with this task file path. Before accepting the result, read every
changed test file (Read tool, no deploy) against `.claude/agents/test-writer.md` § Known
platform traps. If it stops, or a remaining existing method fails: STOP.

#### 1a. New methods in the mechanism classes

These move coverage that the object classes held. The mechanism already exists, so they
are **expected to pass** at red. This is not a defect: report them as "coverage moved".

`RecordNameUniquenessTest` (same style as the class: call `RecordNameUniqueness.enforce`
directly with in-memory `Collection__c`, message `MESSAGE`, assert with the existing
`hasNameError` helper):

| Method                                  | Setup (inserted)     | Call                                                                                                                                                                | Expect                                     |
| --------------------------------------- | -------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------ |
| `innerSpacesCount`                      | `Sala de estar`      | `[new Collection__c(Name = 'Sala  de estar')]`, oldMap `null`                                                                                                       | no errors                                  |
| `likeMetacharactersAreLiteral`          | `100% Cómic`         | `[u = '100_ Comic', p = '100% comic']`, oldMap `null`                                                                                                               | `u` no errors; `p` has `MESSAGE` on `Name` |
| `renameOwnNameWithOtherCasingIsAllowed` | `c` = `Saga X`       | `[new Collection__c(Id = c.Id, Name = 'SAGA X')]`, oldMap `{c.Id => new Collection__c(Id = c.Id, Name = 'Saga X')}`                                                 | no errors                                  |
| `swapNamesInOneUpdateIsAllowed`         | `a` = `X`, `b` = `Y` | `[new Collection__c(Id = a.Id, Name = 'Y'), new Collection__c(Id = b.Id, Name = 'X')]`, oldMap `{a.Id => (Id = a.Id, Name = 'X'), b.Id => (Id = b.Id, Name = 'Y')}` | neither has errors                         |

`LocationHandlerTest` (same style as the class: `Room__c` through DML, existing helpers
`newHouse`, `insertRoom`, `assertError`, `assertSuccess`, `DUPLICATE_MESSAGE`). Add a
constant `DELETE_MESSAGE` with the `RoomTrigger` delete message quoted in Context. On a
blocked delete, assert: not successful, exactly one error,
`StatusCode.FIELD_CUSTOM_VALIDATION_EXCEPTION`, `getFields()` empty, message =
`DELETE_MESSAGE`.

| Method                                  | Setup                                                                                 | Action                                                                       | Expect                                                                             |
| --------------------------------------- | ------------------------------------------------------------------------------------- | ---------------------------------------------------------------------------- | ---------------------------------------------------------------------------------- |
| `inBatchDuplicateKeepsFirstOccurrence`  | house H                                                                               | `Database.insert([Room 'Salón', Room ' SALÓN ', Room 'Cocina'] in H, false)` | `[0]` saved; `[1]` `assertError(DUPLICATE_MESSAGE)`; `[2]` saved; 2 `Room__c` in H |
| `deleteBlocksOnlyRecordsWithChildren`   | house H; rooms R1 `Salón`, R2 `Cocina`; one `Bookcase__c` (`Name` `E1`, `Room__c` R1) | `Database.delete([R1, R2], false)`                                           | `[0]` blocked as above; `[1]` success; R1 still exists; R2 no longer exists        |
| `recordWithSeveralChildrenGetsOneError` | house H; room R1; two bookcases `E1`, `E2` in R1                                      | `Database.delete(R1.Id, false)`                                              | blocked as above (exactly one error); R1 still exists                              |

#### 1b. New class `BookListNumberingTest`

`@IsTest private with sharing class BookListNumberingTest`; `.cls` and `-meta.xml`
(`apiVersion` = `sourceApiVersion` of `sfdx-project.json`). It calls
`BookListNumbering.enforceUniquePositiveInteger` directly on in-memory
`Book_List_Phase__c` records: `parentField` = `Book_List_Phase__c.Book_List__c`,
`numberField` = `Book_List_Phase__c.Order__c`, `keyField` = `Book_List_Phase__c.Order_Key__c`,
`invalidMessage` = `'Número inválido de prueba'`, `duplicateMessage` = `'Número repetido de prueba'`.

- A helper asserts "has message X on `Order__c`", as `RecordNameUniquenessTest.hasNameError`
  does.
- Parents are `Book_List__c` inserted by the test (`Name` only).
- Phases that must exist in the database are inserted with DML (`Name`, `Book_List__c`,
  `Order__c`).
- For an update, the new version is **re-queried** (`SELECT Id, Book_List__c, Order__c, Order_Key__c FROM Book_List_Phase__c WHERE Id = :id`)
  and only `Order__c` is changed on it. Never build it with `new Book_List_Phase__c(Id = …, Book_List__c = …)`:
  `Book_List__c` is a non-reparentable master-detail. `oldMap` holds a second re-queried
  copy, unchanged.

| Method                                  | Setup                                         | Call (records, oldMap)                                                                                  | Expect                                                                          |
| --------------------------------------- | --------------------------------------------- | ------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------- |
| `keyIsParentPipeInteger`                | list L                                        | `[p1 (L, 3.0), p2 (L, 7)]`, `null`; then an empty list, `null`                                          | no errors; `p1.Order_Key__c` = L.Id + `'                                        | 3'`; `p2`= L.Id +`'                                         | 7'`; the empty call does not throw |
| `invalidNumberIsRejected`               | list L                                        | `[a (L, 0), b (L, -2), c (L, 3.5)]`, `null`                                                             | each has the invalid message on `Order__c`; each `Order_Key__c` null            |
| `invalidNumbersAreNotCheckedAsRepeated` | list L                                        | `[a (L, 0), b (L, 0)]`, `null`                                                                          | each has exactly one error, the invalid message (none has the repeated message) |
| `inBatchDuplicateKeepsFirstOccurrence`  | list L                                        | `[a (L, 1), b (L, 1), c (L, 2)]`, `null`                                                                | `a` no errors; `b` repeated message on `Order__c`; `c` no errors                |
| `databaseDuplicateIsRejected`           | list L; phase `Uno` (L, 1) inserted           | `[new (L, 1)]`, `null`                                                                                  | repeated message on `Order__c`                                                  |
| `sameNumberInOtherParentIsAllowed`      | lists L1, L2; phase `Uno` (L1, 1) inserted    | `[new (L2, 1)]`, `null`                                                                                 | no errors                                                                       |
| `unchangedKeyIsNotRechecked`            | list L; phases A (L, 1) and B (L, 2) inserted | B re-queried with `Order__c` = 1; oldMap = {B.Id → a copy of B whose `Order_Key__c` is set to L.Id + `' | 1'`}                                                                            | no errors (old and new key are equal, so it is not checked) |
| `changedNumberIsCheckedAgainstDatabase` | list L; phases A (L, 1) and B (L, 2) inserted | B re-queried with `Order__c` = 1; oldMap = {B.Id → B re-queried unchanged}                              | repeated message on `Order__c`                                                  |
| `manualKeyIsOverwritten`                | list L                                        | `[p (L, 4) with Order_Key__c = 'manual']`, `null`                                                       | `p.Order_Key__c` = L.Id + `'                                                    | 4'`                                                         |
| `emptyNumberGetsNoKeyAndIsNotChecked`   | list L                                        | `[a (L, null) with Order_Key__c = 'manual', b (L, null)]`, `null`                                       | no errors; both `Order_Key__c` null                                             |

`Order__c` is required on `Book_List_Phase__c` in the database. That does not matter here:
the method is called in memory, nothing is inserted with a null order.

#### 1c. Existing tests to adjust (owner-approved exception in `test-writer.md`)

Make exactly these changes and nothing else. Every method listed as "delete" is removed
whole. A helper or constant left unused after the deletions is removed too (only within the
same class). No other existing method changes. Methods not listed stay as they are.

**`RecordNameUniquenessTest`** — 5 → 9. No existing method changes (only § 1a).

**`LocationHandlerTest`** — 15 → 16 (§ 1a adds 3).

| Method                                     | Action | Rule                                                                                                 |
| ------------------------------------------ | ------ | ---------------------------------------------------------------------------------------------------- |
| `missingParentIsRejected`                  | delete | R3 (required lookup)                                                                                 |
| `bulkSameNameUnderDifferentParentsAllSave` | delete | R2 (same case as `sameNameInDifferentParentIsAllowed`); R4 (Room's 200 test is in `RoomTriggerTest`) |

**`HouseTriggerTest`** — 13 → 5. Kept: `insertWithoutNameFails`,
`caseAccentAndOuterSpaceVariantsAreDuplicates`, `renameToExistingNameFails`,
`deleteHouseWithRoomsIsBlocked`, `bulkDeleteBlocksOnlyHousesWithRooms` (the 200 test).

| Method                                | Action | Rule                                                                                 |
| ------------------------------------- | ------ | ------------------------------------------------------------------------------------ |
| `nameIsStoredTrimmed`                 | delete | R3                                                                                   |
| `sameNameAsOtherObjectIsAllowed`      | delete | R5                                                                                   |
| `innerSpacesCount`                    | delete | R1 (`RecordNameUniquenessTest.innerSpacesCount`)                                     |
| `bulkInsertOfDistinctNamesSucceeds`   | delete | R4                                                                                   |
| `bulkInsertRejectsLaterDuplicateOnly` | delete | R1 (`RecordNameUniquenessTest.inBatchDuplicateKeepsFirstOccurrence`); R4             |
| `deleteHouseWithoutRoomsSucceeds`     | delete | R1 (`LocationHandlerTest.deleteBlocksOnlyRecordsWithChildren`; also the bulk delete) |
| `deleteSucceedsAfterRemovingRooms`    | delete | R2                                                                                   |
| `deleteSucceedsAfterMovingRooms`      | delete | R2                                                                                   |

**`CollectionTriggerTest`** — 17 → 5. Kept: `insertWithoutNameFails`,
`caseAccentAndOuterSpaceVariantsAreDuplicates`, `renameToExistingNameFails`,
`deleteCollectionWithEditionIsBlocked`, `bulkDeleteBlocksOnlyCollectionsWithEditions` (200).

| Method                                          | Action | Rule                                                                  |
| ----------------------------------------------- | ------ | --------------------------------------------------------------------- |
| `renameToBlankFails`                            | delete | R1 (`blankNamesGetRequiredErrorAndEmptyListIsNoOp`)                   |
| `nameIsStoredTrimmed`                           | delete | R3                                                                    |
| `innerSpacesCount`                              | delete | R1 (`RecordNameUniquenessTest.innerSpacesCount`)                      |
| `enyeIsNotFoldedButCedillaAndUmlautAre`         | delete | R1 (`foldingTableIsApplied`)                                          |
| `likeMetacharactersAreLiteral`                  | delete | R1 (moved to `RecordNameUniquenessTest`)                              |
| `renameToOwnNameWithOtherCasingSucceeds`        | delete | R1 (`RecordNameUniquenessTest.renameOwnNameWithOtherCasingIsAllowed`) |
| `updateWithoutNameChangeSucceeds`               | delete | R1 (`unchangedNameIsNotRecheckedEvenIfDuplicateExists`)               |
| `swapNamesInOneUpdateSucceeds`                  | delete | R1 (`RecordNameUniquenessTest.swapNamesInOneUpdateIsAllowed`)         |
| `bulkInsertOfDistinctNamesSucceeds`             | delete | R4                                                                    |
| `bulkInsertRejectsLaterDuplicateOnly`           | delete | R1; R4                                                                |
| `deleteCollectionWithoutEditionsSucceeds`       | delete | R1 (`LocationHandlerTest.deleteBlocksOnlyRecordsWithChildren`)        |
| `deleteCollectionSucceedsAfterRemovingEditions` | delete | R2                                                                    |

**`SagaTriggerTest`** — 13 → 5. Kept: `insertWithoutNameFails`,
`caseAccentAndOuterSpaceVariantsAreDuplicates`, `renameToExistingNameFails`,
`deleteSagaWithBookIsBlocked`, `bulkDeleteBlocksOnlySagasWithBooks` (200).

| Method                                    | Action | Rule   |
| ----------------------------------------- | ------ | ------ |
| `nameIsStoredTrimmed`                     | delete | R3     |
| `sameNameAsUniverseOrCollectionIsAllowed` | delete | R5     |
| `universeIsOptional`                      | delete | R3     |
| `innerSpacesCount`                        | delete | R1     |
| `bulkInsertOfDistinctNamesSucceeds`       | delete | R4     |
| `bulkInsertRejectsLaterDuplicateOnly`     | delete | R1; R4 |
| `deleteSagaWithoutBooksSucceeds`          | delete | R1     |
| `deleteSagaSucceedsAfterRemovingBooks`    | delete | R2     |

**`UniverseTriggerTest`** — 17 → 9. Kept: `insertWithoutNameFails`,
`caseAccentAndOuterSpaceVariantsAreDuplicates`, `renameToExistingNameFails`,
`deleteUniverseWithSagaIsBlocked`, `deleteUniverseWithoutSagasSucceeds` (own delete code,
not the mechanism), `deleteUniverseWithBookIsBlocked`,
`deleteUniverseWithSagaAndBookShowsCombinedMessage`, `bookThroughSagaDoesNotCountAsBook`,
`bulkDeleteShowsMessagePerCase` (200).

| Method                                     | Action | Rule                                            |
| ------------------------------------------ | ------ | ----------------------------------------------- |
| `nameIsStoredTrimmed`                      | delete | R3                                              |
| `sameNameAsCollectionIsAllowed`            | delete | R5                                              |
| `innerSpacesCount`                         | delete | R1                                              |
| `bulkInsertOfDistinctNamesSucceeds`        | delete | R4                                              |
| `bulkInsertRejectsLaterDuplicateOnly`      | delete | R1; R4                                          |
| `bulkDeleteRejectsOnlyUniversesWithSagas`  | delete | R4 (covered by `bulkDeleteShowsMessagePerCase`) |
| `deleteSucceedsAfterMovingOrClearingSaga`  | delete | R2                                              |
| `deleteUniverseSucceedsAfterRemovingBooks` | delete | R2                                              |

**`AuthorTriggerTest`** — 13 → 5. Kept: `insertWithoutNameFails`,
`caseAccentAndOuterSpaceVariantsAreDuplicates`, `renameToExistingNameFails`,
`deleteAuthorInSomeBookIsBlocked`, `bulkDeleteBlocksOnlyAuthorsInBooks` (200).

| Method                                | Action | Rule   |
| ------------------------------------- | ------ | ------ |
| `nameIsStoredTrimmed`                 | delete | R3     |
| `sameNameAsOtherObjectIsAllowed`      | delete | R5     |
| `optionalFieldsAreStored`             | delete | R3     |
| `innerSpacesCount`                    | delete | R1     |
| `bulkInsertOfDistinctNamesSucceeds`   | delete | R4     |
| `bulkInsertRejectsLaterDuplicateOnly` | delete | R1; R4 |
| `deleteAuthorWithoutBooksSucceeds`    | delete | R1     |
| `deleteSucceedsAfterRemovingLinks`    | delete | R2     |

**`BookListTriggerTest`** — 15 → 5. Kept: `blankNameIsRejected`, `duplicateNameIsRejected`,
`renameToExistingNameIsRejected`, `bulkRejectsLaterDuplicateOnly` (200; this trigger has no
delete logic), `deletingListDeletesEverythingInside` (the one cascade guard, see Context).

| Method                           | Action | Rule                                |
| -------------------------------- | ------ | ----------------------------------- |
| `nameIsTrimmed`                  | delete | R3                                  |
| `duplicateIgnoresCaseAndAccents` | delete | R1                                  |
| `cedillaEqualsC`                 | delete | R1 (`foldingTableIsApplied`)        |
| `enyeIsNotN`                     | delete | R1 (`foldingTableIsApplied`)        |
| `innerSpacesCount`               | delete | R1                                  |
| `updateKeepingOwnNameSucceeds`   | delete | R1 (`unchangedNameIsNotRechecked…`) |
| `sameNameAsCollectionIsAllowed`  | delete | R5                                  |
| `descriptionAndVersionAreStored` | delete | R3                                  |
| `versionLongerThan20IsRejected`  | delete | R3 (field length)                   |
| `bulkDistinctNamesSave`          | delete | R4                                  |

**`RoomTriggerTest`** — 8 → 4. Kept: `duplicateInSameHouseShowsRoomMessage`,
`blankNameIsRejected`, `deleteRoomWithBookcasesIsBlocked`,
`bulkDeleteBlocksOnlyRoomsWithBookcases` (200).

| Method                               | Action | Rule                                                            |
| ------------------------------------ | ------ | --------------------------------------------------------------- |
| `bulkDistinctNamesSucceed`           | delete | R4                                                              |
| `bulkRejectsLaterDuplicateOnly`      | delete | R1 (`LocationHandlerTest.inBatchDuplicateKeepsFirstOccurrence`) |
| `deleteRoomWithoutBookcasesSucceeds` | delete | R1                                                              |
| `deleteSucceedsAfterMovingBookcases` | delete | R2                                                              |

**`BookcaseTriggerTest`** — 13 → 5. Kept: `duplicateInSameRoomShowsBookcaseMessage`,
`renameToSiblingNameIsRejected`, `blankNameIsRejected`, `deleteBookcaseWithShelvesIsBlocked`,
`bulkDeleteBlocksOnlyBookcasesWithShelves` (200).

| Method                                   | Action | Rule                                      |
| ---------------------------------------- | ------ | ----------------------------------------- |
| `keyHasParentIdAndLowercasedTrimmedName` | delete | R1                                        |
| `accentsCount`                           | delete | R1                                        |
| `sameNameInDifferentRoomIsAllowed`       | delete | R1                                        |
| `moveToRoomWithSameNameIsRejected`       | delete | R1 (`moveToParentWithSameNameIsRejected`) |
| `bulkDistinctNamesSucceed`               | delete | R4                                        |
| `bulkRejectsLaterDuplicateOnly`          | delete | R1                                        |
| `deleteBookcaseWithoutShelvesSucceeds`   | delete | R1                                        |
| `deleteSucceedsAfterMovingShelves`       | delete | R2                                        |

**`ShelfTriggerTest`** — 14 → 5. Kept: `duplicateInSameBookcaseShowsShelfMessage`,
`renameToSiblingNameIsRejected`, `blankNameIsRejected`, `deleteShelfWithCopyIsBlocked`,
`bulkDeleteBlocksOnlyShelvesWithCopies` (200).

| Method                                   | Action | Rule |
| ---------------------------------------- | ------ | ---- |
| `keyHasParentIdAndLowercasedTrimmedName` | delete | R1   |
| `accentsCount`                           | delete | R1   |
| `sameNameInDifferentBookcaseIsAllowed`   | delete | R1   |
| `moveToBookcaseWithSameNameIsRejected`   | delete | R1   |
| `bulkDistinctNamesSucceed`               | delete | R4   |
| `bulkRejectsLaterDuplicateOnly`          | delete | R1   |
| `deleteShelfSucceeds`                    | delete | R1   |
| `deleteShelfSucceedsAfterMovingCopy`     | delete | R2   |
| `deleteShelfSucceedsAfterDeletingCopy`   | delete | R2   |

**`BookListLaneTriggerTest`** — 17 → 5. Kept: `blankNameIsRejected`,
`duplicateNameInListIsRejected`, `renameToExistingNameIsRejected`,
`deletingLaneWithBooksIsBlocked`, `bulkDeleteBlocksOnlyLanesWithBooks` (200).

| Method                                 | Action | Rule                                                               |
| -------------------------------------- | ------ | ------------------------------------------------------------------ |
| `nameIsTrimmed`                        | delete | R3                                                                 |
| `listCannotBeChanged`                  | delete | R3                                                                 |
| `deletingListDeletesRecords`           | delete | R3; R2 (`BookListTriggerTest.deletingListDeletesEverythingInside`) |
| `accentsCount`                         | delete | R1                                                                 |
| `innerSpacesCount`                     | delete | R1                                                                 |
| `sameNameInOtherListIsAllowed`         | delete | R1                                                                 |
| `uniqueKeyIsListPipeLowerName`         | delete | R1                                                                 |
| `manualKeyIsOverwritten`               | delete | R1 (`userValueIsOverwrittenOnInsert/OnUpdate`)                     |
| `bulkDistinctSave`                     | delete | R4                                                                 |
| `bulkRejectsLaterDuplicateOnly`        | delete | R1                                                                 |
| `deletingLaneWithoutBooksSucceeds`     | delete | R1                                                                 |
| `deletingLaneAfterMovingBooksSucceeds` | delete | R2                                                                 |

**`BookListThreadTriggerTest`** — 14 → 4. Kept: `blankNameIsRejected`,
`duplicateNameInListIsRejected`, `renameToExistingNameIsRejected`,
`bulkRejectsLaterDuplicateOnly` (200; this trigger has no delete logic).

| Method                           | Action | Rule   |
| -------------------------------- | ------ | ------ |
| `nameIsTrimmed`                  | delete | R3     |
| `listCannotBeChanged`            | delete | R3     |
| `deletingListDeletesRecords`     | delete | R3; R2 |
| `accentsCount`                   | delete | R1     |
| `innerSpacesCount`               | delete | R1     |
| `sameNameInOtherListIsAllowed`   | delete | R1     |
| `uniqueKeyIsListPipeLowerName`   | delete | R1     |
| `manualKeyIsOverwritten`         | delete | R1     |
| `bulkDistinctSave`               | delete | R4     |
| `phaseLaneAndThreadCanShareName` | delete | R5     |

**`BookListPhaseTriggerTest`** — 30 → 8. Kept: `blankNameIsRejected`,
`duplicateNameInListIsRejected`, `renameToExistingNameIsRejected`, `zeroOrderIsRejected`,
`duplicateOrderInListIsRejected`, `invalidOrderAndDuplicateNameShowTogether` (both
mechanisms on one record), `deletingPhaseWithBooksIsBlocked`,
`bulkDeleteBlocksOnlyPhasesWithBooks` (200).

| Method                                  | Action | Rule                                                 |
| --------------------------------------- | ------ | ---------------------------------------------------- |
| `nameIsTrimmed`                         | delete | R3                                                   |
| `accentsCount`                          | delete | R1                                                   |
| `innerSpacesCount`                      | delete | R1                                                   |
| `sameNameInOtherListIsAllowed`          | delete | R1                                                   |
| `uniqueKeyIsListPipeLowerName`          | delete | R1                                                   |
| `negativeOrderIsRejected`               | delete | R1 (`BookListNumberingTest.invalidNumberIsRejected`) |
| `decimalOrderIsRejected`                | delete | R1                                                   |
| `wholeDecimalOrderIsValid`              | delete | R1 (`keyIsParentPipeInteger`)                        |
| `sameOrderInOtherListIsAllowed`         | delete | R1                                                   |
| `changeOrderToExistingIsRejected`       | delete | R1 (`changedNumberIsCheckedAgainstDatabase`)         |
| `changeOrderToFreeValueSucceeds`        | delete | R1                                                   |
| `updateWithoutChangesSucceeds`          | delete | R5                                                   |
| `orderKeyIsListPipeInteger`             | delete | R1                                                   |
| `missingOrderIsRejected`                | delete | R3 (required field)                                  |
| `manualKeysAreOverwritten`              | delete | R1 (both keys belong to mechanisms)                  |
| `listCannotBeChanged`                   | delete | R3                                                   |
| `deletingListDeletesPhases`             | delete | R3; R2                                               |
| `bulkDistinctSave`                      | delete | R4                                                   |
| `bulkRejectsLaterDuplicatesOnly`        | delete | R1 (both "first wins" are mechanism cases)           |
| `bulkInvalidOrdersAreNotDuplicates`     | delete | R1 (`invalidNumbersAreNotCheckedAsRepeated`)         |
| `deletingPhaseWithoutBooksSucceeds`     | delete | R1                                                   |
| `deletingPhaseAfterMovingBooksSucceeds` | delete | R2                                                   |

**`BookListItemTriggerTest`** — 39 → 18. Kept: `sameBookTwiceInListIsRejected`,
`sameBookInOtherListIsAllowed`, `changeBookToOneAlreadyInListIsRejected`,
`changeBookToNewOneSucceeds`, `uniqueKeyIsListPipeBook`, `manualKeysAreOverwritten`,
`zeroPositionIsRejected`, `duplicatePositionInListIsRejected`, `phaseAndLaneOfSameListSave`,
`phaseFromOtherListIsRejected`, `laneFromOtherListIsRejected`,
`phaseAndLaneFromOtherListShowTogether`, `invalidPositionAndRepeatedBookShowTogether`,
`deletingItemLinkedAsAIsBlocked`, `deletingItemLinkedAsBIsBlocked`,
`itemInSeveralLinksGetsOneError` (own two-pass logic), `bulkDeleteBlocksOnlyItemsWithLinks`
(200), `bulkRejectsLaterDuplicatesOnly` (changed, below).

| Method                                          | Action | Rule                                                               |
| ----------------------------------------------- | ------ | ------------------------------------------------------------------ |
| `nameIsAutoNumber`                              | delete | R3                                                                 |
| `inclusionStatusDefaultsToIncluded`             | delete | R3                                                                 |
| `everyInclusionStatusSaves`                     | delete | R3                                                                 |
| `unknownInclusionStatusIsRejected`              | delete | R3 (restricted picklist)                                           |
| `missingBookIsRejected`                         | delete | R3                                                                 |
| `missingPositionIsRejected`                     | delete | R3                                                                 |
| `negativePositionIsRejected`                    | delete | R1                                                                 |
| `decimalPositionIsRejected`                     | delete | R1                                                                 |
| `samePositionInOtherListIsAllowed`              | delete | R1                                                                 |
| `changePositionToExistingIsRejected`            | delete | R1                                                                 |
| `positionKeyIsListPipeInteger`                  | delete | R1                                                                 |
| `discardedItemStays`                            | delete | R5                                                                 |
| `noPhaseNoLaneSaves`                            | delete | R5                                                                 |
| `changePhaseToOtherListIsRejected`              | delete | R2 (same check as `phaseFromOtherListIsRejected`)                  |
| `listCannotBeChanged`                           | delete | R3                                                                 |
| `deletingItemDirectlySucceeds`                  | delete | R2 (covered by the successful half of the bulk delete)             |
| `deletingListWithPhasesLanesAndItemsDeletesAll` | delete | R3; R2 (`BookListTriggerTest.deletingListDeletesEverythingInside`) |
| `bulkDistinctSave`                              | delete | R4                                                                 |
| `bulkInvalidPositionsAreNotDuplicates`          | delete | R1                                                                 |
| `bulkPhaseFromOtherList`                        | delete | R4                                                                 |
| `deletingItemAfterDeletingLinksSucceeds`        | delete | R2                                                                 |
| `bulkRejectsLaterDuplicatesOnly`                | change | R4: 200 → 3 records (exact change below)                           |

`bulkRejectsLaterDuplicatesOnly`, exact change: `newBooks(200)` → `newBooks(3)`; the loop
builds 3 items (`i < 3`, positions 1–3); `records[198].Book__c = books[0].Id` →
`records[1].Book__c = books[0].Id`; `records[199].Position__c = 1` →
`records[2].Position__c = 1`; in the result loop `i == 198` → `i == 1` (`BOOK_DUPLICATE`
on `Book__c`) and `i == 199` → `i == 2` (`POSITION_DUPLICATE` on `Position__c`); the final
count 198 → 1, message «Deben guardarse 198» → «Debe guardarse 1».

**`BookListThreadItemTriggerTest`** — 27 → 10. Kept: `itemFromOtherListIsRejected`,
`sameItemTwiceInThreadIsRejected`, `sameItemInTwoThreadsIsAllowed`,
`otherListIsNotCheckedAsRepeated`, `uniqueKeyIsThreadPipeItem`, `manualKeysAreOverwritten`,
`zeroOrderIsRejected`, `duplicateOrderInThreadIsRejected`,
`otherListAndInvalidOrderShowTogether`, `bulkRejectsLaterDuplicatesOnly` (200; this trigger
has no delete logic).

| Method                                     | Action | Rule                                       |
| ------------------------------------------ | ------ | ------------------------------------------ |
| `nameIsAutoNumber`                         | delete | R3                                         |
| `titleShowsBookName`                       | delete | R3 (formula)                               |
| `titleFollowsBookRename`                   | delete | R3 (formula)                               |
| `titleFollowsItemBookChange`               | delete | R3 (formula)                               |
| `manyWithoutOrderAreAllowed`               | delete | R1 (`emptyNumberGetsNoKeyAndIsNotChecked`) |
| `manualOrderKeyWithoutOrderIsCleared`      | delete | R1 (`emptyNumberGetsNoKeyAndIsNotChecked`) |
| `negativeOrderIsRejected`                  | delete | R1                                         |
| `decimalOrderIsRejected`                   | delete | R1                                         |
| `sameOrderInOtherThreadIsAllowed`          | delete | R1                                         |
| `changeOrderToExistingIsRejected`          | delete | R1                                         |
| `clearingOrderSucceeds`                    | delete | R1                                         |
| `orderKeyIsThreadPipeInteger`              | delete | R1                                         |
| `threadAndItemCannotBeChanged`             | delete | R3                                         |
| `deletingItemDeletesItsThreadItems`        | delete | R3 (cascade)                               |
| `deletingThreadDeletesThreadItemsNotItems` | delete | R3 (cascade)                               |
| `bulkDistinctSave`                         | delete | R4                                         |
| `bulkOtherList`                            | delete | R4                                         |

**`BookListItemLinkTriggerTest`** — 24 → 15. Kept: `missingAIsRejected`,
`missingBIsRejected`, `bothMissingShowTogether`, `aFromOtherListIsRejected`,
`bFromOtherListIsRejected`, `sameItemIsRejected`, `otherListWinsOverSameItem`,
`differentPairsSave`, `samePairIsRejected`, `reversedPairIsRejected`,
`changeBToRepeatPairIsRejected`, `changeBToNewItemSucceeds`, `uniqueKeyIsSortedIds`,
`manualKeyIsOverwritten`, `bulkRejectsLaterReversedDuplicateOnly` (200).

| Method                                  | Action | Rule                                    |
| --------------------------------------- | ------ | --------------------------------------- |
| `nameIsAutoNumber`                      | delete | R3                                      |
| `titlesShowBookNames`                   | delete | R3 (formula)                            |
| `titlesFollowBookRename`                | delete | R3 (formula)                            |
| `listCannotBeChanged`                   | delete | R3                                      |
| `deletingLinkKeepsItems`                | delete | R3                                      |
| `deletingListDeletesLinks`              | delete | R3; R2                                  |
| `clearingBOnUpdateIsRejected`           | delete | R2 (same check as `missingBIsRejected`) |
| `missingBAndAFromOtherListShowTogether` | delete | R2 (same as `bothMissingShowTogether`)  |
| `bulkDistinctPairsSave`                 | delete | R4                                      |

**`BookTriggerTest`** — 49 → 27. Kept: `insertWithoutTitleFails`,
`sagaWithoutNumberIsRejected`, `numberWithoutSagaIsRejected`,
`sagaBookWithOwnUniverseIsRejected`, `negativeNumberIsRejected`, `zeroAndDecimalsAreAllowed`,
`severalBrokenRulesShowAllErrors`, `negativeNumberIsNotCheckedForDuplicates`,
`uniqueKeyHasAgreedFormat`, `uniqueKeyUsesRoundedNumber`, `uniqueKeyIsAlwaysOverwritten`,
`uniqueKeyFollowsChanges`, `sameNumberInSameSagaIsRejected`,
`changingToTakenNumberIsRejected`, `sameNumberInDifferentSagasIsAllowed`,
`deleteBookWithEditionIsBlocked`, `bulkDeleteBlocksOnlyBooksWithEditions` (200),
`deletingBookInListIsBlocked`, `bookWithEditionsAndListsShowsOnlyEditionsMessage`,
`insertWithoutSkipFlagIsRejected`, `insertWithSkipFlagSavesAndClearsFlag`,
`skipFlagInsertLinksDefaultAuthor`, `skipFlagInsertWithoutDefaultAuthorIsRejected`,
`updateClearsSkipFlag`, and the three changed below.

| Method                                           | Action | Rule                                                                                  |
| ------------------------------------------------ | ------ | ------------------------------------------------------------------------------------- |
| `updateToBlankTitleFails`                        | delete | R2 (same rule as `insertWithoutTitleFails`)                                           |
| `titleIsStoredTrimmed`                           | delete | R3                                                                                    |
| `innerSpacesAreKept`                             | delete | R5                                                                                    |
| `sameTitleTwiceIsAllowed`                        | delete | R5                                                                                    |
| `readingStatusDefaultsToPending`                 | delete | R3                                                                                    |
| `clearingReadingStatusFails`                     | delete | R3 (required field)                                                                   |
| `isComicDefaultsToFalseAndIsIndependentOfTags`   | delete | R3                                                                                    |
| `bookWithoutSagaSaves`                           | delete | R2                                                                                    |
| `editingBookWithoutChangingNumberSaves`          | delete | R5                                                                                    |
| `failedSaveKeepsKey`                             | delete | R3 (a failed DML does not store)                                                      |
| `deleteBookWithEditionKeepsItsAuthors`           | delete | R3                                                                                    |
| `deleteBookWithoutEditionsDeletesItsAuthorLinks` | delete | R1 (delete without children); R3 (cascade)                                            |
| `deleteBookSucceedsAfterRemovingFromEditions`    | delete | R2                                                                                    |
| `deletingDiscardedBookIsBlocked`                 | delete | R2 (same as `deletingBookInListIsBlocked`)                                            |
| `bookInTwoListsGetsOneError`                     | delete | R1 (`LocationHandlerTest.recordWithSeveralChildrenGetsOneError`)                      |
| `afterRemovingEditionsListsMessageAppears`       | delete | R2                                                                                    |
| `afterRemovingFromListsBookIsDeleted`            | delete | R2                                                                                    |
| `bulkSameTitleAllSave`                           | delete | R4                                                                                    |
| `bulkRejectsOnlyBlankTitles`                     | delete | R4                                                                                    |
| `bulkDistinctNumbersSave`                        | delete | R4                                                                                    |
| `bulkRejectsOnlyBrokenRules`                     | delete | R4                                                                                    |
| `bulkDeleteBlocksOnlyBooksInLists`               | delete | R4                                                                                    |
| `bulkRejectsLaterDuplicateOnly`                  | change | R4: 200 → 3 records (below)                                                           |
| `bulkSkipFlagInsertLinksOneDefaultAuthorEach`    | change | R4: 200 → 3 records (below); kept: per-book alignment in after insert is own logic    |
| `bulkInsertWithoutSkipFlagIsRejected`            | change | R4: 200 → 3 records (below); kept: the only mixed load (some rejected, others linked) |

Exact changes. Keep each method's name, helpers, messages and assertion style. Change only
the number of records, the indexes and the expected counts:

- `bulkRejectsLaterDuplicateOnly`: one saga, 3 books (with the skip flag) in one
  `Database.insert(…, false)`, saga numbers 1, 2 and 1 → `[0]` and `[1]` saved; `[2]`
  rejected with the same duplicate assertion the method uses today; the count of books of
  that saga = 2.
- `bulkSkipFlagInsertLinksOneDefaultAuthorEach`: 3 books with the skip flag in one insert →
  each of the 3 books has exactly one `Book_Author__c`, with VV.AA. and role `Author`; 3
  such links in total.
- `bulkInsertWithoutSkipFlagIsRejected`: 3 books in one `Database.insert(…, false)`: `[0]`
  with the flag, `[1]` without it, `[2]` with it → `[1]` rejected with the same guard
  assertion the method uses today; `[0]` and `[2]` saved, each with exactly one
  `Book_Author__c` (VV.AA., role `Author`); the title of `[1]` is not stored.

**`BookAuthorTriggerTest`** — 20 → 7. Kept: `sameAuthorTwiceInSameBookIsRejected`,
`sameAuthorInDifferentBooksIsAllowed`, `changingAuthorToOneAlreadyInBookIsRejected`,
`uniqueKeyIsBookPipeAuthor`, `manualUniqueKeyIsOverwritten`,
`uniqueKeyRecomputedWhenAuthorChanges`, `bulkRejectsLaterDuplicateOnly` (stays at 200 for
now: task 05 adds the trigger's new 200 test and reduces this one to 3).

| Method                               | Action | Rule                                             |
| ------------------------------------ | ------ | ------------------------------------------------ |
| `nameIsAutoNumber`                   | delete | R3                                               |
| `roleDefaultsToAuthor`               | delete | R3                                               |
| `invalidRoleIsRejected`              | delete | R3 (restricted picklist)                         |
| `clearingRoleIsRejected`             | delete | R3                                               |
| `bookCannotBeChanged`                | delete | R3                                               |
| `missingAuthorIsRejected`            | delete | R3                                               |
| `deletingBookDeletesLinksNotAuthors` | delete | R3 (cascade)                                     |
| `roleCanChange`                      | delete | R5                                               |
| `twoAuthorsWithRolesInOneBook`       | delete | R5                                               |
| `changingOnlyRoleDoesNotRecheck`     | delete | R5 (the record excludes itself: passes whatever) |
| `changingAuthorToNewOneSucceeds`     | delete | R2 (`uniqueKeyRecomputedWhenAuthorChanges`)      |
| `bulkDistinctPairsSave`              | delete | R4                                               |
| `bulkUniqueKeysAreSet`               | delete | R4                                               |

**`BookEditionTriggerTest`** — 13 → 7. Kept: `sameBookInDifferentEditionsIsAllowed`,
`sameBookTwiceInEditionIsRejected`, `changingBookToOneAlreadyInEditionIsRejected`,
`changingBookToNewOneSucceeds`, `uniqueKeyIsEditionPipeBook`, `manualUniqueKeyIsOverwritten`,
`bulkRejectsLaterDuplicateOnly` (200).

| Method                                | Action | Rule         |
| ------------------------------------- | ------ | ------------ |
| `nameIsAutoNumber`                    | delete | R3           |
| `editionCannotBeChanged`              | delete | R3           |
| `missingBookIsRejected`               | delete | R3           |
| `deletingEditionDeletesLinksNotBooks` | delete | R3 (cascade) |
| `anthologyWithTwoBooks`               | delete | R5           |
| `bulkDistinctPairsSave`               | delete | R4           |

**`EditionTriggerTest`** — 28 → 16. Kept: `blankNameIsRejected`, `validIsbnsSave`,
`malformedIsbnIsRejected`, `editionsWithoutIsbnAreAllowed`, `duplicateIsbnIsRejected`,
`changingIsbnToTakenOneIsRejected`, `malformedDuplicateIsbnShowsOnlyFormatError`,
`pagesMustBePositiveInteger`, `collectionNumberWithoutCollectionIsRejected`,
`collectionNumberMustBePositiveInteger`, `deleteEditionWithCopyIsBlocked`,
`bulkDeleteBlocksOnlyEditionsWithCopies` (200), `insertWithoutSkipFlagIsRejected`,
`insertWithSkipFlagSavesAndClearsFlag`, `updateClearsSkipFlag`,
`bulkRejectsLaterDuplicateIsbnOnly` (changed, below).

| Method                                   | Action | Rule                                                                                                                 |
| ---------------------------------------- | ------ | -------------------------------------------------------------------------------------------------------------------- |
| `nameIsTrimmed`                          | delete | R3                                                                                                                   |
| `sameNameIsAllowed`                      | delete | R5                                                                                                                   |
| `pagesAreRequired`                       | delete | R3                                                                                                                   |
| `editionTypeIsRequired`                  | delete | R3                                                                                                                   |
| `languagesDefaultToSpanish`              | delete | R3                                                                                                                   |
| `editingOtherFieldsSaves`                | delete | R5                                                                                                                   |
| `collectionNumberIsOptionalAndNotUnique` | delete | R5                                                                                                                   |
| `deleteEditionWithoutCopiesSucceeds`     | delete | R1                                                                                                                   |
| `deleteEditionSucceedsAfterMovingCopy`   | delete | R2 (and the path disappears in task 07)                                                                              |
| `deleteEditionSucceedsAfterDeletingCopy` | delete | R2 (and the path disappears in task 07)                                                                              |
| `bulkDistinctIsbnsSave`                  | delete | R4                                                                                                                   |
| `bulkInsertWithoutSkipFlagIsRejected`    | delete | R4: the guard is per record; covered by `insertWithoutSkipFlagIsRejected` and `insertWithSkipFlagSavesAndClearsFlag` |
| `bulkRejectsLaterDuplicateIsbnOnly`      | change | R4: 200 → 3 records (below)                                                                                          |

`bulkRejectsLaterDuplicateIsbnOnly`, exact change: 3 editions (with the skip flag) in one
`Database.insert(…, false)` with the method's own ISBN helper: `[0]` ISBN 0, `[1]` ISBN 1,
`[2]` ISBN 0 → `[0]` and `[1]` saved; `[2]` rejected with the same duplicate assertion the
method uses today; editions stored = 2. Keep the method's name, helpers and messages.

#### 1d. Totals

404 → 200 methods: 221 deleted, 7 added to the existing mechanism classes, 10 in the new
`BookListNumberingTest`. Every trigger class keeps exactly one 200-record test (the one
named "(200)" in its "Kept" line); the mechanism classes have none.

If after the changes a trigger class has no 200-record test, or more than one: STOP and
report it; do not add or remove tests on your own.

### 2. Expected result at red

| Test                                      | At red                            | Why                                                                       |
| ----------------------------------------- | --------------------------------- | ------------------------------------------------------------------------- |
| the 7 new methods of § 1a                 | expected to pass — coverage moved | The mechanism already does it; the case was tested in the object classes. |
| the 10 methods of `BookListNumberingTest` | expected to pass — coverage moved | Same: `BookListNumbering` exists and its users tested it.                 |
| every changed or remaining method         | pass                              | Only deletions and smaller loads.                                         |

Any failure is a STOP: report it to the owner.

### 3. No implementation

No production code changes in this task.

### 4. Deploy

`sf project deploy start --source-dir force-app --target-org biblioteca` (owner approves).

## Spec behaviour → where it stays tested

Every behaviour still has at least one test. The table lists, per area, where:

| Behaviour                                                                                    | Test after the task                                                                                                                                                                                            |
| -------------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Unique name per object (case, accents, ñ/ç, spaces, LIKE, self, swap, unchanged, first wins) | `RecordNameUniquenessTest` (9) + one wiring duplicate, blank and rename per object                                                                                                                             |
| Unique name inside parent, key, move, rename, first wins                                     | `LocationHandlerTest` (16) + wiring per object                                                                                                                                                                 |
| Delete blocked with children; without children deleted; one error per record                 | `LocationHandlerTest` + one "blocked" and one 200 test per object                                                                                                                                              |
| Numbered children (invalid, key, unique, first wins, empty)                                  | `BookListNumberingTest` (10) + one invalid and one duplicate per object                                                                                                                                        |
| Universe delete messages (sagas, books, both)                                                | `UniverseTriggerTest` (own code, all cases kept)                                                                                                                                                               |
| Book saga rules, key, rounding, list/edition delete messages, guards                         | `BookTriggerTest`                                                                                                                                                                                              |
| Edition ISBN, pages, collection number, guards                                               | `EditionTriggerTest`                                                                                                                                                                                           |
| Item, thread item and link own rules                                                         | their classes                                                                                                                                                                                                  |
| List delete cascades without blocking                                                        | `BookListTriggerTest.deletingListDeletesEverythingInside`                                                                                                                                                      |
| Not tested — platform                                                                        | `Name` trimming, defaults, required fields/lookups, restricted picklists, field length, formulas, auto-number, non-reparentable master-detail, cascades of `Book_Author__c` / `Book_Edition__c` / thread items |

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] Existing tests changed only as § 1c says. New methods exactly as § 1a and § 1b say.
      The method count per class matches § 1c (counted at Gate B by reading each file).
- [ ] All tests of the changed classes pass (`scripts/gates/run-red.sh`). The 17 new
      methods were reported as "coverage moved".
- [ ] Every trigger class has exactly one 200-record test.
- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-red.sh` green.
- [ ] Deployed to `biblioteca` with no errors.
- [ ] The pre-commit (full suite) passes with coverage ≥ 90 % per class. If a class falls
      under 90 %: STOP and report the class and its coverage. The owner decides which
      deleted test comes back.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

**Owner verification (only if the behaviour can only be seen in the org or is configured by clicks):**

- (none: no `On review` in this branch — owner.)

## Out of scope for this task

- Production code (classes, triggers, metadata).
- `TestDataFactory` (not touched).
- Tests of tasks 05–08 (they are written by those tasks, already under the new rules).
- `docs/behaviour/` (task 10).
