# Task 03 — A collection with editions cannot be deleted; «Ediciones» related list on Colección

Branch: feat/book-edition
Depends on: 02 (`Edition__c`, `Edition__c.Collection__c` lookup with Restrict,
`Collection_Number__c`)
Next: 04
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

Block deleting a collection that has at least one edition, with the exact Spanish
record-level message (tests first), and add the «Ediciones» related list to the Colección
layout.

## Context (spec slice)

- Task 02 delivered `Edition__c` («Edición»; Name «Nombre», required, not unique;
  `Pages__c` «Páginas» Number(5,0) required, integer > 0; `Edition_Type__c` «Tipo de
  edición» required, global value set `EditionType`, e.g. `Pocket`; `ISBN__c` optional;
  `Collection__c` «Colección», lookup to `Collection__c`, relationship `Editions`, label
  «Ediciones», delete constraint **Restrict**; `Collection_Number__c` «Nº en la colección»,
  Number(6,0), only with a collection, integer > 0 if filled).
- Existing today (keep working exactly as now): `CollectionTrigger` (before insert, before
  update) → `RecordNameUniqueness.enforce(Trigger.new, Trigger.oldMap, 'Ya existe una
colección con ese nombre.')`.
- `LocationHandler.blockDeleteWithChildren(oldRecords, childType, childParentField,
message)` (shared, `inherited sharing`): one grouped user-mode query on the child,
  record-level `addError(message)` on each parent with children. Reused unchanged by
  `RoomTrigger`, `BookcaseTrigger`, `AuthorTrigger`, `SagaTrigger`.

### Delete rule (owner decision)

- Same pattern as `Author__c` and `Saga__c`: the lookup carries the platform `Restrict` as a
  safety net, and a `before delete` in the parent's existing trigger calls
  `LocationHandler.blockDeleteWithChildren` (unchanged) with its own message, as a
  record-level error. No new classes for deletes.
- **Colección** with at least one edition: not deleted (UI and API/data loads). Exact
  message: «No se puede borrar esta colección porque tiene ediciones. Quítale las ediciones
  o asígnalas a otra colección antes de borrarla.» Expected: `StatusCode`
  `FIELD_CUSTOM_VALIDATION_EXCEPTION`, no field, never `DELETE_FAILED`.
- A collection without editions deletes normally.

### Related list (owner decision)

- Colección layout (existing): add the related list «Ediciones» (`Edition__c` by
  `Collection__c`) with columns Nombre, Nº en la colección, ISBN, in that order. The rest
  does not change. No sort specified: none is set.

### Project rules that apply

- Apex names (owner-approved): no new classes. `CollectionTrigger` gains `before delete`;
  tests go into the existing `CollectionTriggerTest`.
- Queries with `WHERE` and user mode; no SOQL/DML in loops. Tests in bulk (200), ≥ 90 % per
  class, red → green. Only `test-writer` writes tests.

## Work order

### 1. Tests first — `test-writer`

No metadata or stub needed first. Invoke `@agent-test-writer` (Agent tool,
`subagent_type: test-writer`) with this task file path. It adds methods to the existing
`CollectionTriggerTest` (keeps every existing method unchanged) and returns the red. If it
stops, or the red is missing or not on assertions, STOP and report to the owner.

Contract (`Database.DeleteResult` with `allOrNone` false; on rejection assert exactly one
error, `StatusCode.FIELD_CUSTOM_VALIDATION_EXCEPTION`, empty fields, exact message, and
that it is not `DELETE_FAILED`; check the records still exist with `COUNT()`). An edition
needs `Name`, `Pages__c` (e.g. 300) and `Edition_Type__c` (e.g. `Pocket`); with a
collection, `Collection_Number__c` may be empty.

- `deleteCollectionWithEditionIsBlocked`: collection with one edition → rejected with the
  exact message; collection and edition still exist.
- `deleteCollectionWithoutEditionsSucceeds`.
- `deleteCollectionSucceedsAfterRemovingEditions`: edition with collection and number 3;
  clear its `Collection__c` and `Collection_Number__c`; delete the collection → succeeds;
  the edition still exists.
- `bulkDeleteBlocksOnlyCollectionsWithEditions`: 200 collections, one edition in each even
  index; one delete with `allOrNone` false → every even index rejected with exactly the
  message, every odd index deleted (100 collections remain).

`deleteCollectionWithoutEditionsSucceeds` is expected to pass already at red; the other
three must be red on assertions (the platform's `DELETE_FAILED` today). Otherwise STOP.

### 2. Implementation

`force-app/main/default/triggers/CollectionTrigger.trigger`: events
`before insert, before update, before delete`; same `if (Trigger.isDelete) … else …` shape
as `AuthorTrigger`. On delete:
`LocationHandler.blockDeleteWithChildren(Trigger.old, Edition__c.SObjectType, Edition__c.Collection__c, 'No se puede borrar esta colección porque tiene ediciones. Quítale las ediciones o asígnalas a otra colección antes de borrarla.');`.
On insert/update keep the existing `RecordNameUniqueness.enforce(...)` call unchanged.

Do NOT change `LocationHandler` or `RecordNameUniqueness`. **If any delete test shows the
platform's Restrict message (`DELETE_FAILED`) instead of, or besides, the Spanish one,
STOP and report to the owner. Do not change `deleteConstraint` or work around it.**

### 3. Layout

`force-app/main/default/layouts/Collection__c-Collection Layout.layout-meta.xml`: add, after
`layoutSections`, one `relatedLists` with, in this element order: `<fields>NAME</fields>`,
`<fields>Collection_Number__c</fields>`, `<fields>ISBN__c</fields>`,
`<relatedList>Edition__c.Collection__c</relatedList>`. No `sortField`, `sortOrder` or
`excludeButtons`. Nothing else changes.

### 4. Deploy

`sf project deploy start --source-dir force-app --target-org biblioteca` (owner approves).

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] Given a collection with at least one edition, when it is deleted (single and bulk
      200), then it fails with exactly one record-level error
      `FIELD_CUSTOM_VALIDATION_EXCEPTION` with the exact message; collections without
      editions are deleted. No test sees `DELETE_FAILED`.
- [ ] Existing `CollectionTriggerTest` methods still pass; `LocationHandler` and
      `RecordNameUniqueness` unchanged (`git diff` empty for both).
- [ ] Layout diff shows only the new related list.
- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-tests.sh` green (Apex tests in the org, ≥ 90 % per class; Jest if LWC).
- [ ] Deployed to `biblioteca` with no errors.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

**Owner verification (only if the behaviour can only be seen in the org or is configured by clicks):**

Give the owner this script at Gate B (hard-reload first: Cmd + Shift + R). The agent does
not create these records.

- [ ] Open the colección «Austral» (from task 02's script; create it if missing, and give
      the edición «Rayuela» Colección «Austral», Nº 12). The related list «Ediciones» shows
      «Rayuela» with columns Nombre, Nº en la colección, ISBN.
- [ ] Delete «Austral» → «No se puede borrar esta colección porque tiene ediciones.
      Quítale las ediciones o asígnalas a otra colección antes de borrarla.» (not the
      platform's message); the colección stays.
- [ ] Create the colección «Contemporánea» (no editions) and delete it → it is deleted.

<!-- If the owner-verification list is non-empty: after Gate B, set status.md to
     `On review` and STOP. Do NOT tick this task or advance the pointer until the owner
     confirms. "No, more X" reopens THIS task — never a new one. -->

## Out of scope for this task

- Any other change to `Collection__c` or `Edition__c` (fields, rules, Edition layout).
- `Book_Edition__c` and the book delete block (tasks 04–05).
- Behaviour on restore from the recycle bin (documented in task 07).
- `docs/behaviour/` (task 07).
