# Task 05 — A book with editions cannot be deleted

Branch: feat/book-edition
Depends on: 04 (`Book_Edition__c`, `Book_Edition__c.Book__c` lookup with Restrict)
Next: 06
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

Block deleting a book that has at least one Libro-Edición, with the exact Spanish
record-level message, tests first.

## Context (spec slice)

- Task 04 delivered `Book_Edition__c` («Libro-Edición»): `Edition__c` master-detail to
  `Edition__c`; `Book__c` lookup to `Book__c`, required, relationship `Book_Editions`,
  delete constraint **Restrict**; `Unique_Key__c` set by `BookEditionTrigger`. An edition
  (`Edition__c`) needs `Name`, `Pages__c` (integer > 0, e.g. 300) and `Edition_Type__c`
  (e.g. `Pocket`).
- Existing today (keep working exactly as now):
  - `BookTrigger` (before insert, before update) → `BookHandler.trimAndRequireTitle(Trigger.new);`
    then `BookHandler.enforceSagaRules(Trigger.new, Trigger.oldMap);`.
  - Deleting a book deletes its `Book_Author__c` records (master-detail cascade); authors
    do not change.
  - `LocationHandler.blockDeleteWithChildren(oldRecords, childType, childParentField,
message)` (shared, `inherited sharing`): one grouped user-mode query on the child,
    record-level `addError(message)` on each parent with children. Reused unchanged by
    `RoomTrigger`, `BookcaseTrigger`, `AuthorTrigger`, `SagaTrigger`.

### Delete rule (owner decision)

- Same pattern as `Author__c` and `Saga__c`: the lookup carries the platform `Restrict`
  (safety net) and a `before delete` in the existing `BookTrigger` calls
  `LocationHandler.blockDeleteWithChildren` (unchanged) with its own message, as a
  record-level error. No new classes.
- **Libro** with at least one Libro-Edición: not deleted (UI and API/data loads). Exact
  message: «No se puede borrar este libro porque tiene ediciones. Quítalo de esas ediciones
  antes de borrarlo.» Expected: `StatusCode` `FIELD_CUSTOM_VALIDATION_EXCEPTION`, no field,
  never `DELETE_FAILED`.
- Impact on existing behaviour: a book with edition links cannot be deleted at all (its
  Libro-Autor records stay); a book without editions is still deleted together with its
  Libro-Autor records.

### Project rules that apply

- Apex names (owner-approved): no new classes. `BookTrigger` gains `before delete`; tests go
  into the existing `BookTriggerTest`. `BookHandler`, `LocationHandler` unchanged.
- Tests in bulk (200), ≥ 90 % per class, red → green. Only `test-writer` writes tests.

## Work order

### 1. Tests first — `test-writer`

No metadata or stub needed.

**First attempt already exists (re-planning, 2026-12-12).** If `BookTriggerTest` already
contains the five methods listed below (written by `test-writer` in the first attempt, not
committed), do NOT invoke `test-writer` again: run `scripts/gates/run-tests.sh` and judge
the red against the table at the end of this step. Otherwise invoke `@agent-test-writer`
(Agent tool, `subagent_type: test-writer`) with this task file path. It adds methods to the
existing `BookTriggerTest` (keeps every existing method unchanged) and returns the red. If
it stops, or the red does not match the table, STOP and report.

Contract (`Database.DeleteResult` with `allOrNone` false; on rejection exactly one error,
`StatusCode.FIELD_CUSTOM_VALIDATION_EXCEPTION`, empty fields, exact message, and not
`DELETE_FAILED`; check records with `COUNT()`). Books without saga.

- `deleteBookWithEditionIsBlocked`: book in one edition → rejected with the exact message;
  book and link still exist.
- `deleteBookWithEditionKeepsItsAuthors`: book with one Libro-Autor and one Libro-Edición →
  rejected; the Libro-Autor still exists.
- `deleteBookWithoutEditionsDeletesItsAuthorLinks`: book with one Libro-Autor and no
  editions → deleted; 0 Libro-Autor left for it; the author still exists.
- `deleteBookSucceedsAfterRemovingFromEditions`: delete the link, then the book → succeeds;
  the edition still exists.
- `bulkDeleteBlocksOnlyBooksWithEditions`: 200 books, a link to one edition in each even
  index; one delete with `allOrNone` false → every even index rejected with exactly the
  message, every odd index deleted (100 books remain).

Expected red (before the `before delete` exists). Rule: without the new code, the platform
`Restrict` on `Book_Edition__c.Book__c` already blocks the delete with `DELETE_FAILED`
when a link exists, and already lets it through when there is none.

| Test                                             | At red               | Why                                                                                                 |
| ------------------------------------------------ | -------------------- | --------------------------------------------------------------------------------------------------- |
| `deleteBookWithEditionIsBlocked`                 | red, on assertion    | `Restrict` rejects with `DELETE_FAILED`, not `FIELD_CUSTOM_VALIDATION_EXCEPTION` with the message   |
| `deleteBookWithEditionKeepsItsAuthors`           | red, on assertion    | same                                                                                                |
| `bulkDeleteBlocksOnlyBooksWithEditions`          | red, on assertion    | same (on the even indexes)                                                                          |
| `deleteBookWithoutEditionsDeletesItsAuthorLinks` | **expected to pass** | no link: nothing to block; the master-detail cascade already deletes the Libro-Autor                |
| `deleteBookSucceedsAfterRemovingFromEditions`    | **expected to pass** | the link is deleted first, so `Restrict` has nothing to block (same case as task 03, decisions log) |

So the valid red is exactly 3 failures, all on assertions with `DELETE_FAILED`, and every
other test in the org (existing ones included) passes. The two «expected to pass» tests stay:
they guard that the new block does not stop a book without editions. Any other result (a
fourth failure, a non-assertion error, or one of the three passing) → STOP and report.

### 2. Implementation

`force-app/main/default/triggers/BookTrigger.trigger`: events
`before insert, before update, before delete`; `if (Trigger.isDelete) … else …` shape as
`AuthorTrigger`. On delete:
`LocationHandler.blockDeleteWithChildren(Trigger.old, Book_Edition__c.SObjectType, Book_Edition__c.Book__c, 'No se puede borrar este libro porque tiene ediciones. Quítalo de esas ediciones antes de borrarlo.');`.
In the else branch keep the two existing calls unchanged and in the same order.

Do NOT change `BookHandler` or `LocationHandler`. **If any delete test shows
`DELETE_FAILED` instead of, or besides, the Spanish message, STOP and report. Do not change
`deleteConstraint` or work around it.**

### 3. Deploy

`sf project deploy start --source-dir force-app --target-org biblioteca` (owner approves).

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] Given a book with at least one Libro-Edición, when it is deleted (single and bulk
      200), then it fails with exactly one record-level error
      `FIELD_CUSTOM_VALIDATION_EXCEPTION` with the exact message, and its Libro-Autor
      records stay; books without editions are deleted with their Libro-Autor records. No
      test sees `DELETE_FAILED`.
- [ ] Existing `BookTriggerTest` methods still pass; `BookHandler` and `LocationHandler`
      unchanged (`git diff` empty for both).
- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-tests.sh` green (Apex tests in the org, ≥ 90 % per class; Jest if LWC).
- [ ] Deployed to `biblioteca` with no errors.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

**Owner verification (only if the behaviour can only be seen in the org or is configured by clicks):**

Give the owner this script at Gate B (hard-reload first). The agent does not create these
records.

- [ ] Delete the book «Las Dos Torres» (in the edición «El Señor de los Anillos» from task 04) → «No se puede borrar este libro porque tiene ediciones. Quítalo de esas ediciones
      antes de borrarlo.» (not the platform's message); the book stays.
- [ ] Create the book «El Hobbit» (no saga) with no editions and delete it → it is deleted.

<!-- If the owner-verification list is non-empty: after Gate B, set status.md to
     `On review` and STOP. Do NOT tick this task or advance the pointer until the owner
     confirms. "No, more X" reopens THIS task — never a new one. -->

## Out of scope for this task

- Any change to `Book__c` fields, layout, title or saga rules.
- `Book_Author__c` (task 06).
- Behaviour on restore from the recycle bin (documented in task 07).
- `docs/behaviour/` (task 07).
