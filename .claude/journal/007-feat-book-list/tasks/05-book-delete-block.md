# Task 05 — A book in a list cannot be deleted (`Book__c`), with its own message

Branch: feat/book-list
Depends on: 04 (`Book_List_Item__c` with `Book__c` lookup Restrict)
Next: 06
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

Deleting a `Book__c` that is in at least one list fails with a Spanish record-level
message; when the book also has editions, only the existing editions message is shown.
New method `BookHandler.blockDeleteInLists`, called from `BookTrigger`'s delete branch;
tests first in the existing `BookTriggerTest`.

## Context (spec slice)

- Existing: `Book__c` («Libro»; `Name` «Título» required). `BookTrigger` (before insert,
  before update, before delete): on delete it calls
  `LocationHandler.blockDeleteWithChildren(Trigger.old, Book_Edition__c.SObjectType, Book_Edition__c.Book__c, 'No se puede borrar este libro porque tiene ediciones. Quítalo de esas ediciones antes de borrarlo.')`;
  on insert/update `BookHandler.trimAndRequireTitle` and `BookHandler.enforceSagaRules`
  (unchanged). Deleting a book deletes its `Book_Author__c` (master-detail).
  `Book_List_Item__c` (task 04): `Book_List__c` master-detail, `Book__c` lookup required
  with Restrict, `Position__c` required integer > 0 unique in the list,
  `Inclusion_Status__c` (`Included` default, `Candidate`, `Extra`, `Discarded`).
- `LocationHandler.blockDeleteWithChildren(oldRecords, childType, childParentField,
message)`: adds `message` as a record-level error to every record of `oldRecords` that
  has at least one child; empty list → returns.

### Behaviour (owner decision)

- When deleting a book (UI or API / data loads), if at least one `Book_List_Item__c` has
  that book in `Book__c` (in any status, also `Discarded`), the delete is prevented with
  «No se puede borrar este libro porque está en alguna lista. Quítalo de esas listas antes
  de borrarlo.», as a record-level error (not a field). The book's `Book_Author__c` stay.
- If the book has editions and is also in lists, **only** the existing editions message is
  shown; after removing the editions and retrying, the lists message appears.
- A book without editions or lists is deleted as today (with its Libro-Autor).
- One error per record: a book in several lists gets the message once.
- The Restrict constraint of `Book_List_Item__c.Book__c` stays as a safety net.
- Saving rules of `Book__c` do not change.

### Project rules that apply

- Approved: `BookHandler` gains one method; tests go into the existing `BookTriggerTest`.
  `LocationHandler` reused **unchanged**. No new classes or triggers.
- Apex `with sharing`; no SOQL/DML in loops. Bulk tests (200), ≥ 90 % per class, red →
  green. Only `test-writer` writes tests; never ask it to change a test so code passes.
- `guard-bash.py` blocks shell commands mentioning a test class name. Gates exactly as
  `.claude/instructions/gates.md`.

## Work order

### 1. Metadata

None (no new objects, fields or permissions).

### 2. Stub

None: the tests use DML only and never call `BookHandler` directly.

### 3. Tests first — `test-writer`

Invoke `@agent-test-writer` (Agent tool, `subagent_type: test-writer`) with this task file
path. It adds tests to the existing `BookTriggerTest` and returns the red. STOP and report
(do not fix, do not ask for changes) if: it stops; red missing; any failure not an
assertion failure; a test does not match the expected-red table; or any existing test
fails.

Contract (conventions of the existing delete tests in `BookTriggerTest`:
`Database.DeleteResult` with `allOrNone` false; on rejection exactly one record-level
error, `FIELD_CUSTOM_VALIDATION_EXCEPTION`, exact message). A list needs `Name`; an item
`Book_List__c`, `Book__c`, `Position__c`. An edition needs `Name`, `Pages__c` (e.g. 300),
`Edition_Type__c` (e.g. `Pocket`); a `Book_Edition__c` needs `Edition__c`, `Book__c`. A
`Book_Author__c` needs `Book__c`, `Author__c` (an `Author__c` needs `Name`).

- `deletingBookInListIsBlocked`: book B with one Libro-Autor, in list L → delete rejected
  with «No se puede borrar este libro porque está en alguna lista. Quítalo de esas listas
  antes de borrarlo.»; B, its item and its Libro-Autor still exist.
- `deletingDiscardedBookIsBlocked`: B in L with status `Discarded` → rejected with the
  same message.
- `bookInTwoListsGetsOneError`: B in L1 and L2 → rejected with exactly one error, the
  message.
- `bookWithEditionsAndListsShowsOnlyEditionsMessage`: B in an edition and in L → rejected
  with exactly one error, «No se puede borrar este libro porque tiene ediciones. Quítalo de
  esas ediciones antes de borrarlo.».
- `afterRemovingEditionsListsMessageAppears`: as before; delete the `Book_Edition__c`;
  delete B → rejected with the lists message.
- `afterRemovingFromListsBookIsDeleted`: B with one Libro-Autor in L; delete the item;
  delete B → deleted; its Libro-Autor deleted; L still exists.
- `bulkDeleteBlocksOnlyBooksInLists`: 200 books, the even-index ones in L (100 items,
  positions 1…100) → delete the 200 → 100 rejected with the lists message, 100 deleted.

**Expected red** (without the new method and the trigger call):

| Test                                               | At red           | Why                                                                                               |
| -------------------------------------------------- | ---------------- | ------------------------------------------------------------------------------------------------- |
| `deletingBookInListIsBlocked`                      | red on assertion | the Restrict constraint blocks it, but with the platform's generic error, not the message         |
| `deletingDiscardedBookIsBlocked`                   | red on assertion | same                                                                                              |
| `bookInTwoListsGetsOneError`                       | red on assertion | same (generic message)                                                                            |
| `bookWithEditionsAndListsShowsOnlyEditionsMessage` | expected to pass | the editions block in `BookTrigger` already rejects it with its message before the Restrict check |
| `afterRemovingEditionsListsMessageAppears`         | red on assertion | generic Restrict error                                                                            |
| `afterRemovingFromListsBookIsDeleted`              | expected to pass | no items left (known case: «remove children, then delete»)                                        |
| `bulkDeleteBlocksOnlyBooksInLists`                 | red on assertion | the 100 are blocked with the generic error                                                        |

If `bookWithEditionsAndListsShowsOnlyEditionsMessage` is red at this point (e.g. the
platform adds its Restrict error next to the editions message), STOP and report: the
expected-red table would be wrong.

### 4. Implementation

- `BookHandler` (existing) gains exactly one public static method, with ApexDoc:

  ```apex
  /**
   * @description Blocks deleting books that are in at least one list, unless the record
   * already carries an error (the editions block runs first and wins).
   * @param oldRecords Trigger.old of a before delete trigger.
   */
  public static void blockDeleteInLists(List<Book__c> oldRecords)
  ```

  Body: build the list of records of `oldRecords` for which `hasErrors()` is false; call
  `LocationHandler.blockDeleteWithChildren(<that list>, Book_List_Item__c.SObjectType, Book_List_Item__c.Book__c, 'No se puede borrar este libro porque está en alguna lista. Quítalo de esas listas antes de borrarlo.');`.
  Message in a `private static final String`, like the other messages of `BookHandler`.

- `BookTrigger` delete branch: keep the editions call first, unchanged; add right after it
  `BookHandler.blockDeleteInLists(Trigger.old);`. The insert/update branch is unchanged.
- If `hasErrors()` does not detect the editions error on `Trigger.old` (test
  `bookWithEditionsAndListsShowsOnlyEditionsMessage` gets two errors), STOP and report; do
  not look for another technique without the owner.

### 5. Gates and deploy

`scripts/gates/run-lint.sh`, `scripts/gates/run-tests.sh`, then
`sf project deploy start --source-dir force-app --target-org biblioteca` (owner approves).

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] Given a book in at least one list (any status), when it is deleted (single or in a
      200 batch), then it is rejected with exactly one record-level error «No se puede
      borrar este libro porque está en alguna lista. Quítalo de esas listas antes de
      borrarlo.»; its items and Libro-Autor stay.
- [ ] Given a book with editions and lists, only the editions message; after removing the
      editions, the lists message.
- [ ] A book without editions or lists is deleted with its Libro-Autor.
- [ ] `LocationHandler` unchanged; `BookTrigger` save branch unchanged.
- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-tests.sh` green (Apex tests in the org, ≥ 90 % per class; Jest if LWC).
- [ ] Deployed to `biblioteca` with no errors.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

**Owner verification (only if the behaviour can only be seen in the org or is configured by clicks):**

- None.

## Out of scope for this task

- Any change to the saving rules of `Book__c`, to `Book_List_Item__c` or its trigger.
- Thread items, links (tasks 06–07). `docs/behaviour/` (task 08).
