# Task 02 — An edition with copies cannot be deleted

Branch: feat/copy
Depends on: 01 (`Copy__c` with required lookups `Edition__c` and `Shelf__c`, Restrict;
`LibraryManager` object entry)
Next: 03
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

Block deleting an edition that has at least one copy, with the exact Spanish record-level
message (tests first), keeping its Libro-Edición; editions without copies keep deleting as
today.

## Context (spec slice)

- Task 01 delivered `Copy__c` («Copia»; `Name` auto number `C-{00000}`; `Edition__c`
  «Edición», lookup to `Edition__c`, required, Restrict, relationship `Copies`; `Shelf__c`
  «Balda», lookup to `Shelf__c`, required, Restrict, relationship `Copies`). The edition and
  the shelf of a copy can be changed after creating it. `LibraryManager` grants CRUD on
  `Copy__c`, no field entries (both lookups are required).
- Existing today (keep working exactly as now): `EditionTrigger` (before insert, before
  update) → `EditionHandler.trimAndRequireName(Trigger.new)` and
  `EditionHandler.enforceUniqueIsbn(Trigger.new, Trigger.oldMap)`. Deleting an edition
  deletes its `Book_Edition__c` (master-detail); the books do not change.
- `LocationHandler.blockDeleteWithChildren(oldRecords, childType, childParentField,
message)` (shared, `inherited sharing`): one grouped user-mode query on the child,
  record-level `addError(message)` on each parent with children. Reused unchanged by
  `RoomTrigger`, `BookcaseTrigger`, `AuthorTrigger`, `SagaTrigger`, `CollectionTrigger`,
  `BookTrigger`.
- Records needed by tests: an edition needs `Name`, `Pages__c` (e.g. 300) and
  `Edition_Type__c` (e.g. `Pocket`). A copy needs `Edition__c` and `Shelf__c`; a shelf needs
  `Name` and `Bookcase__c`; a bookcase `Name` and `Room__c`; a room `Name` and `House__c`;
  a house `Name`. A book needs only `Name`; a Libro-Edición needs `Edition__c` and
  `Book__c`.

### Delete rule (owner decision)

- Same pattern as the other delete blocks of the project: the lookup carries the platform
  Restrict as a safety net, and a `before delete` in the parent's existing trigger calls
  `LocationHandler.blockDeleteWithChildren` (unchanged) with its own message, as a
  record-level error (not on a field).
- When deleting an edition (UI or API/data loads) that has at least one copy (`Copy__c`
  with that edition in `Edition__c`), the delete is prevented with exactly «No se puede
  borrar esta edición porque tiene copias. Bórralas o asígnalas a otra edición antes de
  borrarla.». Expected: `StatusCode` `FIELD_CUSTOM_VALIDATION_EXCEPTION`, no field, never
  `DELETE_FAILED`. The edition is not deleted and its Libro-Edición are not deleted either.
- An edition without copies deletes normally (and its Libro-Edición with it, as today).

### Project rules that apply

- Apex names: no new classes or triggers. `EditionTrigger` gains `before delete`; tests go
  into the existing `EditionTriggerTest` (every existing method unchanged).
- Queries with `WHERE` and user mode; no SOQL/DML in loops. Tests in bulk (200), ≥ 90 % per
  class, red → green. Only `test-writer` writes tests.
- Known (decisions log, branch 005): a test that removes the children and then deletes is
  green before any handler (Restrict already allows it).
- Decision (Phase 2): tests that insert copies may consume numbers of the org's `C-` counter.
  If you notice it, report it at Gate B; change nothing.

## Work order

### 1. Tests first — `test-writer`

No metadata or stub needed first (task 01 delivered the object and its access). Invoke
`@agent-test-writer` (Agent tool, `subagent_type: test-writer`) with this task file path.
It adds methods to the existing `EditionTriggerTest` (keeps every existing method
unchanged) and returns the red. If it stops, or the red does not match the table below, or
any failure is not an assertion failure, STOP and report to the owner.

Contract (`Database.DeleteResult` with `allOrNone` false; on rejection assert exactly one
error, `StatusCode.FIELD_CUSTOM_VALIDATION_EXCEPTION`, empty `getFields()`, exact message;
check what still exists with `COUNT()` queries). One location chain (house → room →
bookcase → shelf) is enough for all copies.

- `deleteEditionWithCopyIsBlocked`: edition E with one Libro-Edición (book B) and one copy
  → delete E rejected with the exact message; E, its Libro-Edición, the copy and B still
  exist.
- `deleteEditionWithoutCopiesSucceeds`: edition E with one Libro-Edición (book B), no copies
  → delete succeeds; E and its Libro-Edición no longer exist; B still exists.
- `deleteEditionSucceedsAfterMovingCopy`: E1 and E2; one copy in E1; update the copy's
  `Edition__c` to E2 → update succeeds; delete E1 → succeeds; the copy still exists with
  `Edition__c` = E2.
- `deleteEditionSucceedsAfterDeletingCopy`: E with one copy; delete the copy, then delete E
  → succeeds; E no longer exists.
- `bulkDeleteBlocksOnlyEditionsWithCopies`: 200 editions, one copy for each even index (100
  copies, same shelf); one delete of the 200 with `allOrNone` false → every even index
  rejected with exactly one error with the exact message, every odd index deleted; 100
  editions and 100 copies remain.

**Expected red:**

| Test                                     | At red           | Why (without the new code, what does the platform do?)                                    |
| ---------------------------------------- | ---------------- | ----------------------------------------------------------------------------------------- |
| `deleteEditionWithCopyIsBlocked`         | red on assertion | Restrict rejects with `DELETE_FAILED` and the platform's message, not the Spanish one.    |
| `deleteEditionWithoutCopiesSucceeds`     | expected to pass | No copies: Restrict does not apply; the cascade already deletes the Libro-Edición.        |
| `deleteEditionSucceedsAfterMovingCopy`   | expected to pass | Lookup is editable; after moving the copy E1 has no children, Restrict allows the delete. |
| `deleteEditionSucceedsAfterDeletingCopy` | expected to pass | No children left: Restrict allows the delete.                                             |
| `bulkDeleteBlocksOnlyEditionsWithCopies` | red on assertion | Even indexes fail with `DELETE_FAILED` and the platform's message.                        |

Every existing `EditionTriggerTest` method must still pass at red.

### 2. Implementation

`force-app/main/default/triggers/EditionTrigger.trigger`: events
`before insert, before update, before delete`; same `if (Trigger.isDelete) … else …` shape
as `CollectionTrigger`. On delete:
`LocationHandler.blockDeleteWithChildren(Trigger.old, Copy__c.SObjectType, Copy__c.Edition__c, 'No se puede borrar esta edición porque tiene copias. Bórralas o asígnalas a otra edición antes de borrarla.');`.
On insert/update keep the two existing `EditionHandler` calls unchanged, in the same order.

Do NOT change `LocationHandler` or `EditionHandler`. **If any delete test shows the
platform's Restrict message (`DELETE_FAILED`) instead of, or besides, the Spanish one,
STOP and report to the owner. Do not change `deleteConstraint` or work around it.**

### 3. Deploy

`sf project deploy start --source-dir force-app --target-org biblioteca` (owner approves).

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] Red matches the table (2 red on assertion, 3 expected to pass); then all green.
- [ ] Given an edition with at least one copy, when it is deleted (single and bulk 200),
      then it fails with exactly one record-level error `FIELD_CUSTOM_VALIDATION_EXCEPTION`
      with the exact message, and its Libro-Edición stay; editions without copies are
      deleted with their Libro-Edición. No test sees `DELETE_FAILED`.
- [ ] Existing `EditionTriggerTest` methods still pass; `LocationHandler` and
      `EditionHandler` unchanged (`git diff` empty for both).
- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-tests.sh` green (Apex tests in the org, ≥ 90 % per class; Jest if LWC).
- [ ] Deployed to `biblioteca` with no errors.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

**Owner verification (only if the behaviour can only be seen in the org or is configured by clicks):**

- (none: the delete block is covered by Apex tests; branch exception, no `On review`.)

## Out of scope for this task

- The shelf delete block (task 03).
- Any change to `Copy__c`, its layouts, the tab or `LibraryManager`.
- Any change to the edition's name/ISBN rules, `EditionHandler`, `Book_Edition__c`.
- Records in the org (the SOQL check was task 01).
- `docs/behaviour/` (task 04).
