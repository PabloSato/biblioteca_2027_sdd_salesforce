# Task 06 — The edition goes when its last copy goes

Branch: feat/book-edition-service
Depends on: 03 (editions in tests carry `Skip_Copy_Guard__c = true`)
Next: 07
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

New `CopyTrigger` → `CopyHandler`: when an edition is left without copies, because its
last copy was deleted or moved to another edition, the edition is deleted (once, also in
bulk).

## Context (spec slice)

- If the last copy (`Copy__c`) of an edition is deleted, the edition is deleted too (and
  with it, in cascade, its `Book_Edition__c`).
- If the last copy of an edition moves to another edition (`Copy__c.Edition__c` changes),
  the source edition, left without copies, is deleted too.
- Several copies of the same edition deleted (or moved) at once that leave it without
  copies: the edition is deleted only once.
- Known limitation (nothing is programmed): restoring from the recycle bin a copy whose
  edition was deleted automatically. The edition is in the recycle bin with its
  `Book_Edition__c`; the owner must restore the edition first and then the copy.
- Impact: `Edition__c` keeps «No se puede borrar si tiene copias»; after deleting its last
  copy the edition no longer exists, so the path «remove the copies, then delete the
  edition» can no longer be done in two steps.
- Existing: `Copy__c` has no trigger today. `Copy__c.Edition__c` and `Copy__c.Shelf__c`:
  required lookups, Restrict, both editable. `EditionTrigger` before delete blocks deleting
  an edition with copies (`LocationHandler.blockDeleteWithChildren`); with 0 copies it
  lets it go. `Book_Edition__c.Edition__c` is master-detail (cascade). `Book_Edition__c.Book__c`
  is a Restrict lookup: books are not deleted.
- If deleting the edition fails, the copy delete/move fails with the platform's message
  (plain user-mode DML; the exception rolls the operation back) — plan decision.
- Records needed by tests: an edition needs `Name`, `Pages__c` (300), `Edition_Type__c`
  (`Pocket`) and `Skip_Copy_Guard__c = true`; a copy `Edition__c` and `Shelf__c`; a shelf
  `Name` + `Bookcase__c`; bookcase `Name` + `Room__c`; room `Name` + `House__c`; house
  `Name`. A book needs `Name`, `Skip_Author_Guard__c = true` and VV.AA. created first with
  `TestDataFactory.insertDefaultAuthor()`.
- Approved names (owner, Phase 2): trigger `CopyTrigger`, class `CopyHandler`, test class
  `CopyTriggerTest`. Create the trigger and class with the generators:
  `sf apex generate trigger --name CopyTrigger --sobject Copy__c --event "after update,after delete" --output-dir force-app/main/default/triggers`
  and `sf apex generate class --name CopyHandler --output-dir force-app/main/default/classes`
  (announce each; check the generated `apiVersion` equals `sourceApiVersion` in
  `sfdx-project.json`).

## Work order

### 1. Stub

Generate `CopyTrigger` (empty body) and `CopyHandler` (`public with sharing class
CopyHandler {}`) so the test class compiles; no logic yet.

### 2. Tests first — `test-writer`

Invoke `@agent-test-writer` with this task file path. Read the test files against
`.claude/agents/test-writer.md` § Known platform traps before accepting the red. If it
stops, the red does not match the table, or a failure is not on an assertion: STOP.

#### 2a. New class `CopyTriggerTest`

One location chain (house → room → bookcase → shelf S1; a second shelf S2 where needed).
Moves use `new Copy__c(Id = copy.Id, Edition__c = …)` / `(Id = …, Shelf__c = …)`.

- `deleteLastCopyDeletesEdition`: edition E with one Libro-Edición (book B) and one copy;
  delete the copy → success; E and its Libro-Edición no longer exist; B still exists.
- `deleteCopyWithOtherCopiesKeepsEdition`: E with two copies; delete one → E exists with one
  copy.
- `moveLastCopyDeletesSourceEdition`: E1 with one copy, E2 with one copy; move E1's copy to
  E2 → success; E1 no longer exists; E2 exists; the copy is in E2.
- `moveCopyWithOtherCopiesKeepsSourceEdition`: E1 with two copies, E2; move one to E2 → E1
  and E2 exist.
- `changingOnlyShelfKeepsEdition`: E with one copy in S1; move it to S2 → E exists.
- `deleteAllCopiesOfEditionAtOnceDeletesItOnce`: 100 editions with two copies each (200
  copies); delete the 200 copies in one `Database.delete(…, false)` → 200 succeed; 0 of
  those editions exist.
- `bulkMoveDeletesEachSourceEdition`: 200 editions with one copy each, plus target edition
  T with one copy; move the 200 copies to T in one `Database.update(…, false)` → 200
  succeed; the 200 source editions no longer exist; T exists with 201 copies.

#### 2b. Existing tests to adjust (owner-approved exception in `test-writer.md`)

Remove these two methods: they test the two-step path («move or delete the copy, then
delete the edition») that no longer exists; `moveLastCopyDeletesSourceEdition` and
`deleteLastCopyDeletesEdition` replace them:

- `EditionTriggerTest.deleteEditionSucceedsAfterMovingCopy`
- `EditionTriggerTest.deleteEditionSucceedsAfterDeletingCopy`

Nothing else changes in existing tests.

**Expected red:**

| Test                                          | At red           | Why (without the new code, what does the platform do?) |
| --------------------------------------------- | ---------------- | ------------------------------------------------------ |
| `deleteLastCopyDeletesEdition`                | red on assertion | E and its Libro-Edición stay.                          |
| `deleteCopyWithOtherCopiesKeepsEdition`       | expected to pass | Plain delete; E stays today too.                       |
| `moveLastCopyDeletesSourceEdition`            | red on assertion | E1 stays.                                              |
| `moveCopyWithOtherCopiesKeepsSourceEdition`   | expected to pass | Plain update; E1 stays today too.                      |
| `changingOnlyShelfKeepsEdition`               | expected to pass | Plain update.                                          |
| `deleteAllCopiesOfEditionAtOnceDeletesItOnce` | red on assertion | The 100 editions stay.                                 |
| `bulkMoveDeletesEachSourceEdition`            | red on assertion | The 200 source editions stay.                          |

Every remaining existing test must still pass at red. If an existing test fails after the
implementation: STOP and report to the owner.

### 3. Implementation

- `CopyTrigger` (after update, after delete) → `CopyHandler`.
- `CopyHandler` (`with sharing`): collect the editions that lost a copy — on delete the old
  `Edition__c`; on update the old `Edition__c` when it changed. One user-mode query for
  those that now have no copies; delete them in one user-mode DML (each edition once).

### 4. Deploy

`sf project deploy start --source-dir force-app --target-org biblioteca` (owner approves).

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] Red matches the table (4 red on assertion, 3 expected to pass); then all green.
- [ ] Given an edition whose last copy is deleted or moved (single and bulk), then the
      edition and its Libro-Edición are deleted once and its books stay; with copies left,
      or when only the shelf changes, the edition stays.
- [ ] Existing tests changed only as § 2b says (diff read at Gate B).
- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-tests.sh` green (Apex tests in the org, ≥ 90 % per class; Jest if LWC).
- [ ] Deployed to `biblioteca` with no errors.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

**Owner verification (only if the behaviour can only be seen in the org or is configured by clicks):**

- (none: no `On review` in this branch — owner.)

## Out of scope for this task

- Restoring copies from the recycle bin (known limitation, nothing programmed).
- Creating copies (standard form; not in the service).
- `BookService` (task 07); `data/sample/` (task 08); `docs/behaviour/` (task 09).
