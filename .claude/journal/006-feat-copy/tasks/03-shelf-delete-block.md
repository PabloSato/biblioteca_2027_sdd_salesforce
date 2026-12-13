# Task 03 — A shelf with copies cannot be deleted

Branch: feat/copy
Depends on: 01 (`Copy__c` with required lookups `Edition__c` and `Shelf__c`, Restrict;
`LibraryManager` object entry)
Next: 04
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

Block deleting a shelf that has at least one copy, with the exact Spanish record-level
message (tests first); shelves without copies keep deleting as today.

## Context (spec slice)

- Task 01 delivered `Copy__c` («Copia»; `Name` auto number `C-{00000}`; `Edition__c`
  «Edición», lookup to `Edition__c`, required, Restrict, relationship `Copies`; `Shelf__c`
  «Balda», lookup to `Shelf__c`, required, Restrict, relationship `Copies`). The edition and
  the shelf of a copy can be changed after creating it. `LibraryManager` grants CRUD on
  `Copy__c`, no field entries (both lookups are required).
- Existing today (keep working exactly as now): `ShelfTrigger` (before insert, before
  update) → `LocationHandler.enforceUniqueNameInParent(Trigger.new, Trigger.oldMap,
Shelf__c.Bookcase__c, 'Ya existe una balda con ese nombre en esta estantería.')`.
- `LocationHandler.blockDeleteWithChildren(oldRecords, childType, childParentField,
message)` (shared, `inherited sharing`): one grouped user-mode query on the child,
  record-level `addError(message)` on each parent with children. `BookcaseTrigger` is the
  model (it blocks deleting a bookcase with shelves the same way).
- Records needed by tests: a shelf needs `Name` (unique inside its bookcase) and
  `Bookcase__c`; a bookcase `Name` and `Room__c`; a room `Name` and `House__c`; a house
  `Name`. A copy needs `Edition__c` and `Shelf__c`; an edition needs `Name`, `Pages__c`
  (e.g. 300) and `Edition_Type__c` (e.g. `Pocket`).

### Delete rule (owner decision)

- Same pattern as the other delete blocks of the project: the lookup carries the platform
  Restrict as a safety net, and a `before delete` in the parent's existing trigger calls
  `LocationHandler.blockDeleteWithChildren` (unchanged) with its own message, as a
  record-level error (not on a field).
- When deleting a shelf (UI or API/data loads) that has at least one copy (`Copy__c` with
  that shelf in `Shelf__c`), the delete is prevented with exactly «No se puede borrar esta
  balda porque tiene copias. Bórralas o muévelas a otra balda antes de borrarla.».
  Expected: `StatusCode` `FIELD_CUSTOM_VALIDATION_EXCEPTION`, no field, never
  `DELETE_FAILED`. The shelf is not deleted.
- A shelf without copies deletes normally.

### Project rules that apply

- Apex names: no new classes or triggers. `ShelfTrigger` gains `before delete`; tests go
  into the existing `ShelfTriggerTest` (every existing method unchanged; the existing
  `deleteShelfSucceeds` already covers «a shelf without copies deletes normally»).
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
It adds methods to the existing `ShelfTriggerTest` (keeps every existing method and its
`setup()` unchanged) and returns the red. If it stops, or the red does not match the table
below, or any failure is not an assertion failure, STOP and report to the owner.

Contract (`Database.DeleteResult` with `allOrNone` false; on rejection assert exactly one
error, `StatusCode.FIELD_CUSTOM_VALIDATION_EXCEPTION`, empty `getFields()`, exact message;
check what still exists with `COUNT()` queries). One edition is enough for all copies.

- `deleteShelfWithCopyIsBlocked`: shelf S with one copy → delete S rejected with the exact
  message; S and the copy still exist.
- `deleteShelfSucceedsAfterMovingCopy`: shelves S1 and S2 in the same bookcase; one copy on
  S1; update the copy's `Shelf__c` to S2 → update succeeds; delete S1 → succeeds; the copy
  still exists with `Shelf__c` = S2.
- `deleteShelfSucceedsAfterDeletingCopy`: S with one copy; delete the copy, then delete S →
  succeeds; S no longer exists.
- `bulkDeleteBlocksOnlyShelvesWithCopies`: 200 shelves with distinct names in one
  bookcase, one copy for each even index (100 copies); one delete of the 200 with
  `allOrNone` false → every even index rejected with exactly one error with the exact
  message, every odd index deleted; 100 shelves and 100 copies remain.

**Expected red:**

| Test                                    | At red           | Why (without the new code, what does the platform do?)                                    |
| --------------------------------------- | ---------------- | ----------------------------------------------------------------------------------------- |
| `deleteShelfWithCopyIsBlocked`          | red on assertion | Restrict rejects with `DELETE_FAILED` and the platform's message, not the Spanish one.    |
| `deleteShelfSucceedsAfterMovingCopy`    | expected to pass | Lookup is editable; after moving the copy S1 has no children, Restrict allows the delete. |
| `deleteShelfSucceedsAfterDeletingCopy`  | expected to pass | No children left: Restrict allows the delete.                                             |
| `bulkDeleteBlocksOnlyShelvesWithCopies` | red on assertion | Even indexes fail with `DELETE_FAILED` and the platform's message.                        |

Every existing `ShelfTriggerTest` method (including `deleteShelfSucceeds`) must still pass
at red.

### 2. Implementation

`force-app/main/default/triggers/ShelfTrigger.trigger`: events
`before insert, before update, before delete`; same `if (Trigger.isDelete) … else …` shape
as `BookcaseTrigger`. On delete:
`LocationHandler.blockDeleteWithChildren(Trigger.old, Copy__c.SObjectType, Copy__c.Shelf__c, 'No se puede borrar esta balda porque tiene copias. Bórralas o muévelas a otra balda antes de borrarla.');`.
On insert/update keep the existing `LocationHandler.enforceUniqueNameInParent(...)` call
unchanged.

Do NOT change `LocationHandler`. **If any delete test shows the platform's Restrict
message (`DELETE_FAILED`) instead of, or besides, the Spanish one, STOP and report to the
owner. Do not change `deleteConstraint` or work around it.**

### 3. Deploy

`sf project deploy start --source-dir force-app --target-org biblioteca` (owner approves).

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] Red matches the table (2 red on assertion, 2 expected to pass); then all green.
- [ ] Given a shelf with at least one copy, when it is deleted (single and bulk 200), then
      it fails with exactly one record-level error `FIELD_CUSTOM_VALIDATION_EXCEPTION` with
      the exact message; shelves without copies are deleted. No test sees `DELETE_FAILED`.
- [ ] Existing `ShelfTriggerTest` methods still pass; `LocationHandler` unchanged
      (`git diff` empty).
- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-tests.sh` green (Apex tests in the org, ≥ 90 % per class; Jest if LWC).
- [ ] Deployed to `biblioteca` with no errors.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

**Owner verification (only if the behaviour can only be seen in the org or is configured by clicks):**

- (none: the delete block is covered by Apex tests; branch exception, no `On review`.)

## Out of scope for this task

- The edition delete block (task 02).
- Any change to `Copy__c`, its layouts, the tab or `LibraryManager`.
- Any change to the shelf's name rules or `Bookcase__c`.
- Records in the org (the SOQL check was task 01).
- `docs/behaviour/` (task 04).
