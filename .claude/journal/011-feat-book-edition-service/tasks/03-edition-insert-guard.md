# Task 03 — Edition insert guard and skip flag

Branch: feat/book-edition-service
Depends on: 02 (`TestDataFactory`; book guard and `Skip_Author_Guard__c` in tests)
Next: 04
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

`Edition__c` can no longer be inserted directly: the insert is rejected unless the record
carries `Skip_Copy_Guard__c` = `true`, which never stays `true`. Existing tests adjusted by
`test-writer` (setup only).

## Context (spec slice)

- Rule of the model: an edition cannot exist without at least one copy. The block
  `Edition__c` + its `Book_Edition__c` + one `Copy__c` is all or nothing; it is created by
  the service (task 07).
- The `Edition__c` trigger rejects the insert, with a Spanish message, unless the service
  marks it (task 07, not here) or the record carries `Skip_Copy_Guard__c` = `true`.
- Field `Skip_Copy_Guard__c` on `Edition__c`: label «Saltar control de copia»; checkbox,
  `false` by default; NOT on any page layout; HAS field permission in `LibraryManager`.
- The trigger sets the checkbox back to `false` before saving: it never stays `true` in the
  database (on insert and on update).
- Guard message, as a **record** error (not on a field):
  «Las ediciones solo se pueden crear con el alta de ediciones, junto con su primera copia.»
- The guard acts only on create. Editing, deleting or restoring editions stays as today.
- Accepted exception: an edition created with `Skip_Copy_Guard__c` whose copy fails
  afterwards stays without a copy; nothing is programmed to prevent it.
- Existing behaviour to keep exactly: `EditionTrigger` (before insert, before update,
  before delete). Delete branch: `LocationHandler.blockDeleteWithChildren(Trigger.old,
Copy__c.SObjectType, Copy__c.Edition__c, 'No se puede borrar esta edición porque tiene
copias. Bórralas o asígnalas a otra edición antes de borrarla.')`. Insert/update branch:
  `EditionHandler.trimAndRequireName(Trigger.new)` then
  `EditionHandler.enforceUniqueIsbn(Trigger.new, Trigger.oldMap)`.
- Records needed by tests: an edition needs `Name`, `Pages__c` (e.g. 300) and
  `Edition_Type__c` (e.g. `Pocket`).
- Approved names (owner, Phase 2): the guard goes in `EditionHandler`. No new class or
  trigger.
- sf-admin writes the field and its permission (owner decision: custom fields and their
  `LibraryManager` permissions go to sf-admin; XML hand-written, validated by deploy).

## Work order

### 1. Field and permission — sf-admin

Invoke the Agent tool with `subagent_type: sf-admin` and exactly this assignment
(verbatim). Compare element by element; list differences at Gate B.

> Create one custom field and its permission in `LibraryManager`. Nothing else: no
> layouts, no other fields, no change to any `.object-meta.xml`.
>
> 1. `force-app/main/default/objects/Edition__c/fields/Skip_Copy_Guard__c.field-meta.xml`,
>    same style as `force-app/main/default/objects/Book__c/fields/Is_Comic__c.field-meta.xml`,
>    with exactly these elements in this order: `fullName` `Skip_Copy_Guard__c`,
>    `defaultValue` `false`,
>    `description` `Solo para cargas de datos y tests: deja crear la edición sin el alta de ediciones y sin su primera copia. El sistema lo vuelve a poner a falso al guardar.`,
>    `label` `Saltar control de copia`, `trackTrending` `false`, `type` `Checkbox`.
> 2. `force-app/main/default/permissionsets/LibraryManager.permissionset-meta.xml`: add one
>    `fieldPermissions` block for `Edition__c.Skip_Copy_Guard__c` with `editable` `true`,
>    `readable` `true`, at its alphabetical place. Nothing else in the file changes.
>
> Do not deploy.

### 2. Tests first — `test-writer`

No stub. Invoke `@agent-test-writer` with this task file path. Then read every test file it
touched against `.claude/agents/test-writer.md` § Known platform traps before accepting
the red. If it stops, the red does not match the table, or a failure is not on an
assertion: STOP and report.

#### 2a. New tests in `EditionTriggerTest`

Contract: inserts with `Database.insert(…, false)`; on rejection exactly one error,
`StatusCode.FIELD_CUSTOM_VALIDATION_EXCEPTION`, empty `getFields()`, exact message.

- `insertWithoutSkipFlagIsRejected`: one edition without `Skip_Copy_Guard__c` → rejected
  with the guard message; no `Edition__c` exists.
- `insertWithSkipFlagSavesAndClearsFlag`: one edition with `Skip_Copy_Guard__c` = `true`
  → saved; re-queried flag is `false`.
- `updateClearsSkipFlag`: edition inserted with the flag; update
  `new Edition__c(Id = edition.Id, Skip_Copy_Guard__c = true)` → saved; re-queried flag is
  `false`.
- `bulkInsertWithoutSkipFlagIsRejected`: 200 editions (distinct names, no ISBN), flag
  `true` on even indexes only → even indexes saved with the flag `false`, odd indexes
  rejected with the guard message; 100 editions exist.

#### 2b. Existing tests to adjust (owner-approved exception in `test-writer.md`)

- **Rule A — setup, every test class in `force-app/main/default/classes`:** every
  `Edition__c` a test inserts (directly or through a helper of the class) carries
  `Skip_Copy_Guard__c = true`. Nothing else changes.
- No assertion changes.

**Expected red:**

| Test                                   | At red           | Why (without the new code, what does the platform do?) |
| -------------------------------------- | ---------------- | ------------------------------------------------------ |
| `insertWithoutSkipFlagIsRejected`      | red on assertion | No guard: the edition is saved.                        |
| `insertWithSkipFlagSavesAndClearsFlag` | red on assertion | Nothing resets the flag: stored `true`.                |
| `updateClearsSkipFlag`                 | red on assertion | The update stores `true`.                              |
| `bulkInsertWithoutSkipFlagIsRejected`  | red on assertion | All 200 saved.                                         |
| Every method adjusted by Rule A        | expected to pass | The trigger ignores the new field.                     |

Every other existing test must still pass at red.

### 3. Implementation

- `EditionHandler` (existing): before insert, every record whose `Skip_Copy_Guard__c` is
  not `true` gets `record.addError('Las ediciones solo se pueden crear con el alta de ediciones, junto con su primera copia.')`.
  Before insert AND before update: `Skip_Copy_Guard__c = false` on every record.
- `EditionTrigger`: call both in the insert/update branch, before the two existing calls
  (kept unchanged, same order). Delete branch unchanged.

If any existing test fails after the implementation for a reason not covered by Rule A:
STOP and report to the owner.

### 4. Deploy

`sf project deploy start --source-dir force-app --target-org biblioteca` (owner approves).

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] Red matches the table (4 red on assertion); then all green.
- [ ] Given an edition inserted without the flag (single and bulk), it is rejected with the
      exact record error; with the flag it is saved and the flag is stored `false` (insert
      and update).
- [ ] Existing tests changed only as Rule A says (diff read at Gate B).
- [ ] `Skip_Copy_Guard__c` not in any layout (`git diff` of `layouts/` empty).
- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-tests.sh` green (Apex tests in the org, ≥ 90 % per class; Jest if LWC).
- [ ] Deployed to `biblioteca` with no errors.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

**Owner verification (only if the behaviour can only be seen in the org or is configured by clicks):**

- (none: no `On review` in this branch — owner.)

## Out of scope for this task

- Deleting the edition when its last copy goes (task 06); `BookService` (task 07).
- Any change to `Copy__c`, `Book_Edition__c`, the book guard.
- `data/sample/` (task 08); `docs/behaviour/` (task 09).
