# Task 04 — Saga and Universo cannot be deleted while they have books; «Libros» related lists

Branch: feat/book-saga-universe
Depends on: 01 (`Book__c.Saga__c` and `Book__c.Universe__c`, both lookups with Restrict)
Next: 05
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

Block deleting a saga or a universe that has books, with the exact Spanish message of each
case (including the combined «sagas y libros» one for universes), tests first, and add the
«Libros» related lists to the Saga and Universo pages.

## Context (spec slice)

- Task 01 delivered `Book__c.Saga__c` (lookup to `Saga__c`, relationship `Books`, label
  «Libros», delete constraint Restrict) and `Book__c.Universe__c` (lookup to `Universe__c`,
  field label «Universo propio» since task 03, relationship `Books`, relationship label
  «Libros», Restrict). A book with a saga can never have an own
  universe. `Book__c.Saga_Number__c` («Nº en la saga») and `Reading_Status__c` («Estado de
  lectura») exist. Book `Name` label is «Título».
- Existing today (keep working exactly as now):
  - `SagaTrigger` (before insert, before update) → `RecordNameUniqueness.enforce(...)`
    with «Ya existe una saga con ese nombre.».
  - `UniverseTrigger` (before insert, before update, before delete): on delete, inline code
    queries `Saga__c` with `Universe__c IN :Trigger.oldMap.keySet()` (`WITH USER_MODE`) and
    `addError` at record level «No se puede borrar este universo porque tiene sagas
    asociadas. Quítale las sagas o asígnalas a otro universo antes de borrarlo.»; on
    insert/update → `RecordNameUniqueness.enforce(...)` with «Ya existe un universo con ese
    nombre.».
  - `LocationHandler.blockDeleteWithChildren(oldRecords, childType, childParentField,
message)` (shared, `inherited sharing`): one grouped user-mode query on the child,
    record-level `addError(message)` on each parent with children. Already reused unchanged
    by `RoomTrigger`, `BookcaseTrigger`, `AuthorTrigger`.

### Delete rules (UI and API/data loads)

The error is at record level (no field) and the record is not deleted. Mechanism
(owner-approved): record-level `addError` in the before delete trigger of `Saga__c` and of
`Universe__c`. Expected in tests: `StatusCode.FIELD_CUSTOM_VALIDATION_EXCEPTION`, no field,
exact message. The Restrict constraint is only a safety net; its platform error
(`DELETE_FAILED`) is not expected in the normal flow. A saga without books and a universe
without books or sagas delete normally.

| Case                                                                            | Exact message                                                                                                                                               |
| ------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Saga with at least one book (`Book__c.Saga__c` points to it).                   | «No se puede borrar esta saga porque tiene libros asociados. Quítale los libros o asígnalos a otra saga antes de borrarla.»                                 |
| Universe with at least one book (`Book__c.Universe__c` points to it), no sagas. | «No se puede borrar este universo porque tiene libros asociados. Quítale los libros o asígnalos a otro universo antes de borrarlo.»                         |
| Universe with at least one saga and at least one book.                          | «No se puede borrar este universo porque tiene sagas y libros asociados. Quítaselos o asígnalos a otro universo antes de borrarlo.» (one message, not both) |
| Universe with at least one saga and no books.                                   | Unchanged: «No se puede borrar este universo porque tiene sagas asociadas. Quítale las sagas o asígnalas a otro universo antes de borrarlo.»                |

For a universe, «books» are only those with it as own universe (`Book__c.Universe__c`).
Books that reach it through a saga do not count separately: the sagas block covers them.

### Related lists

- **Saga page:** related list «Libros» (books whose `Saga__c` is this saga) with columns Nº
  en la saga, Título, Estado de lectura, in that order, sorted by Nº en la saga ascending.
- **Universo page:** related list «Libros» (books whose `Universe__c` is this universe)
  below the «Sagas» list, with columns Título, Estado de lectura, in that order, sorted by
  Título ascending. Only books with this universe as own universe; those belonging through
  a saga do not appear.

### Project rules that apply

- Apex names (owner-approved): no new classes or triggers. `SagaTrigger` gains
  `before delete` and reuses `LocationHandler.blockDeleteWithChildren` **unchanged**;
  `UniverseTrigger`'s inline delete code is extended. Tests go into the existing
  `SagaTriggerTest` and `UniverseTriggerTest`.
- Queries with `WHERE` and user mode; no SOQL/DML in loops. Tests in bulk (200), ≥ 90 % per
  class, red → green.

## Work order

### 1. Tests first — `test-writer`

No metadata or stub is needed first (the lookups exist since task 01). Invoke
`@agent-test-writer` (Agent tool, `subagent_type: test-writer`) with this task file path.
It adds methods to the existing `SagaTriggerTest.cls` and `UniverseTriggerTest.cls` (keeps
every existing method unchanged, including `deleteUniverseWithSagaIsBlocked` and
`bulkDeleteRejectsOnlyUniversesWithSagas`) and returns the red. If it stops, or the red is
missing or not on assertions, STOP and report to the owner.

Contract (conventions of the existing `UniverseTriggerTest`: `Database.DeleteResult` with
`allOrNone` false; on rejection assert exactly one error, its `StatusCode`
`FIELD_CUSTOM_VALIDATION_EXCEPTION`, that its fields are empty and its exact message; check
the records still exist with `COUNT()`). A book in a saga needs `Saga_Number__c` (any value
≥ 0, distinct inside the saga) and no `Universe__c`; a book with own universe has no saga
and no number.

`SagaTriggerTest`:

- `deleteSagaWithBookIsBlocked`: saga with one book → rejected with «No se puede borrar esta
  saga porque tiene libros asociados. Quítale los libros o asígnalos a otra saga antes de
  borrarla.» (assert it is not `DELETE_FAILED`); saga and book still exist.
- `deleteSagaWithoutBooksSucceeds`.
- `deleteSagaSucceedsAfterRemovingBooks`: clear the book's `Saga__c` and `Saga_Number__c`,
  then delete the saga → succeeds; the book still exists.
- `bulkDeleteBlocksOnlySagasWithBooks`: 200 sagas, one book in each even index; one delete
  with `allOrNone` false → every even index rejected with exactly the message, every odd
  index deleted (100 sagas remain).

`UniverseTriggerTest`:

- `deleteUniverseWithBookIsBlocked`: universe with one book (own universe) and no saga →
  rejected with «No se puede borrar este universo porque tiene libros asociados. Quítale los
  libros o asígnalos a otro universo antes de borrarlo.»; universe and book still exist.
- `deleteUniverseWithSagaAndBookShowsCombinedMessage`: universe with one saga and one book
  (own universe) → exactly one error «No se puede borrar este universo porque tiene sagas y
  libros asociados. Quítaselos o asígnalos a otro universo antes de borrarlo.».
- `bookThroughSagaDoesNotCountAsBook`: universe U, saga S in U, book in S (no own
  universe) → rejected with exactly the existing sagas message («…tiene sagas asociadas…»).
- `deleteUniverseSucceedsAfterRemovingBooks`: universe with one book; clear the book's
  `Universe__c`; delete → succeeds; the book still exists.
- `bulkDeleteShowsMessagePerCase`: 200 universes; index mod 4 = 0 → one saga; = 1 → one
  book; = 2 → one saga and one book; = 3 → nothing. One delete with `allOrNone` false →
  each index gets exactly its case's message (sagas / books / combined); mod 3 deleted
  (150 universes remain).

### 2. Implementation (until green)

`force-app/main/default/triggers/SagaTrigger.trigger`: events
`before insert, before update, before delete`; same `if (Trigger.isDelete) … else …` shape
as `RoomTrigger`. On delete:
`LocationHandler.blockDeleteWithChildren(Trigger.old, Book__c.SObjectType, Book__c.Saga__c, 'No se puede borrar esta saga porque tiene libros asociados. Quítale los libros o asígnalos a otra saga antes de borrarla.');`.
On insert/update keep the existing `RecordNameUniqueness.enforce(...)` call unchanged.

`force-app/main/default/triggers/UniverseTrigger.trigger`, delete branch only (insert/update
branch unchanged):

1. Keep the existing `Saga__c` query → set `withSagas`.
2. Add one query
   `SELECT Universe__c FROM Book__c WHERE Universe__c IN :Trigger.oldMap.keySet() WITH USER_MODE`
   → set `withBooks`.
3. For each record of `Trigger.old`: in both sets → `addError` combined message; only in
   `withSagas` → existing sagas message; only in `withBooks` → books message; in neither →
   nothing. Exactly one `addError` per record at most.

Do NOT change `LocationHandler` or `RecordNameUniqueness`. **If any delete test shows the
platform's Restrict message (`DELETE_FAILED`) instead of, or besides, the Spanish one, STOP
and report to the owner. Do not change `deleteConstraint` or work around it.**

### 3. Layouts

- `force-app/main/default/layouts/Saga__c-Saga Layout.layout-meta.xml`: add, after
  `layoutSections`, one `relatedLists` with, in this element order:
  `<fields>Saga_Number__c</fields>`, `<fields>NAME</fields>`,
  `<fields>Reading_Status__c</fields>`, `<relatedList>Book__c.Saga__c</relatedList>`,
  `<sortField>Saga_Number__c</sortField>`, `<sortOrder>Asc</sortOrder>`.
- `force-app/main/default/layouts/Universe__c-Universe Layout.layout-meta.xml`: add a
  second `relatedLists`, right after the existing «Sagas» one
  (`Saga__c.Universe__c`, unchanged), with: `<fields>NAME</fields>`,
  `<fields>Reading_Status__c</fields>`, `<relatedList>Book__c.Universe__c</relatedList>`,
  `<sortField>NAME</sortField>`, `<sortOrder>Asc</sortOrder>`.
- No `excludeButtons`. Nothing else changes. If the deploy rejects a `sortField` value,
  STOP and report the exact error to the owner (do not try other values).

### 4. Deploy

`sf project deploy start --source-dir force-app --target-org biblioteca` (owner approves).

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] Given a saga with at least one book, when it is deleted (single and bulk 200), then it
      fails with exactly one record-level error `FIELD_CUSTOM_VALIDATION_EXCEPTION` with
      the exact saga message; sagas without books are deleted.
- [ ] Given a universe with books only / sagas and books / sagas only, when it is deleted
      (single and bulk 200), then it fails with exactly one error carrying exactly that
      case's message; a book reaching it through a saga counts as sagas only; universes
      without sagas or books are deleted.
- [ ] No test sees `DELETE_FAILED`.
- [ ] Existing `SagaTriggerTest` and `UniverseTriggerTest` methods still pass;
      `LocationHandler` and `RecordNameUniqueness` unchanged (`git diff` empty for both).
- [ ] Layout diffs show only the new related lists, with columns and sort as specified.
- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-tests.sh` green (Apex tests in the org, ≥ 90 % per class; Jest if LWC).
- [ ] Deployed to `biblioteca` with no errors.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

**Owner verification (only if the behaviour can only be seen in the org or is configured by clicks):**

- [ ] The Saga page shows the related list «Libros» with columns Nº en la saga, Título,
      Estado de lectura, sorted by Nº en la saga ascending.
- [ ] The Universo page shows «Sagas» and, below it, «Libros» with columns Título, Estado
      de lectura, sorted by Título ascending; a book that belongs to the universe only
      through its saga does not appear in «Libros».
- [ ] Deleting from the UI a saga with books, a universe with books, and a universe with
      sagas and books shows each Spanish message (not the platform's); a saga without books
      deletes.

<!-- If the owner-verification list is non-empty: after Gate B, set status.md to
     `On review` and STOP. Do NOT tick this task or advance the pointer until the owner
     confirms. "No, more X" reopens THIS task — never a new one. -->

## Out of scope for this task

- Any other change to `Saga__c` or `Universe__c` (fields, name rules, Saga «Información»
  section).
- Showing on the Universo page the books that belong to it through their sagas.
- Behaviour on restore from the recycle bin (known limitation, documented in task 05).
- `Book__c` fields, labels, rules or layout (tasks 01–03).
- `docs/behaviour/` (task 05).
