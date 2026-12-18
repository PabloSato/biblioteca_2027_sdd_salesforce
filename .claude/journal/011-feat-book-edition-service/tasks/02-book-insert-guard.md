# Task 02 — Book insert guard, skip flag and automatic VV.AA. on loads

Branch: feat/book-edition-service
Depends on: 01 (`Author__c.Code__c`, VV.AA. with `Code__c` = `VVAA` in the org)
Next: 03
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

`Book__c` can no longer be inserted directly: the insert is rejected unless the record
carries `Skip_Author_Guard__c` = `true`; that flag never stays `true`; and a book inserted
with it gets VV.AA. as author automatically (or is not created if VV.AA. is missing).
Existing tests adjusted by `test-writer` (setup only, plus the listed count filters).

## Context (spec slice)

- Rule of the model: a book always has at least one author: VV.AA. if no other is given.
- The `Book__c` trigger rejects the insert, with a Spanish message, unless the service
  marks it (task 07, not here) or the record carries `Skip_Author_Guard__c` = `true`.
- Field `Skip_Author_Guard__c` on `Book__c`: label «Saltar control de autor»; checkbox,
  `false` by default; NOT on any page layout; HAS field permission in `LibraryManager`
  (`sf data import tree` respects field permissions).
- The trigger sets the checkbox back to `false` before saving: it never stays `true` in the
  database (on insert and on update).
- Guard message, as a **record** error (not on a field):
  «Los libros solo se pueden crear con el alta de libros, no directamente.»
- The guard acts only on create. Editing, deleting or restoring books stays as today.
- A book created outside the service with `Skip_Author_Guard__c` = `true` (data loads,
  tests) receives VV.AA. automatically when created: one `Book_Author__c` with
  `Author__c` = the author whose `Code__c` = `VVAA`, `Role__c` = `Author`. The book and
  that link are atomic: if no author has `Code__c` = `VVAA`, or the link cannot be saved,
  the book is not created, with the record error:
  «No se encuentra el autor VV.AA. (código VVAA). Cárgalo desde los datos semilla antes de crear libros.»
- VV.AA. is found by `Code__c` = `VVAA` (query with `WHERE` and `WITH USER_MODE`), never by
  an Id written in code. Tests do not see org data: every test that creates books first
  creates its own VV.AA. with `Code__c` = `VVAA`.
- Existing behaviour to keep exactly: `BookTrigger` (before insert, before update, before
  delete). Delete branch: `LocationHandler.blockDeleteWithChildren(… Book_Edition__c …)`
  then `BookHandler.blockDeleteInLists(Trigger.old)`. Insert/update branch:
  `BookHandler.trimAndRequireTitle(Trigger.new)` then
  `BookHandler.enforceSagaRules(Trigger.new, Trigger.oldMap)`. `BookAuthorTrigger`
  (before insert, before update) → `BookAuthorHandler.enforceOneLinkPerAuthorAndBook`.
  `Book_Author__c.Role__c` is a restricted picklist `Author` (default) / `Illustrator` /
  `AuthorAndIllustrator`. `Book_Author__c.Book__c` is a non-reparentable master-detail.
- Approved names (owner, Phase 2): the guard goes in `BookHandler`; the VV.AA. logic in
  `BookAuthorHandler`; test data helper class `TestDataFactory` (written by `test-writer`).
  No other new class or trigger.
- Project rules: DML and queries in user mode; queries with `WHERE`; no SOQL/DML in loops;
  `with sharing`. Salesforce keeps one error per field. Apex `!=` on Strings ignores case.
- sf-admin writes the field and its permission (owner decision: custom fields and their
  `LibraryManager` permissions go to sf-admin; XML hand-written, validated by deploy).

## Work order

### 1. Field and permission — sf-admin

Invoke the Agent tool with `subagent_type: sf-admin` and exactly this assignment
(verbatim). Compare element by element; list differences at Gate B.

> Create one custom field and its permission in `LibraryManager`. Nothing else: no
> layouts, no other fields, no change to any `.object-meta.xml`.
>
> 1. `force-app/main/default/objects/Book__c/fields/Skip_Author_Guard__c.field-meta.xml`,
>    same style as `Is_Comic__c.field-meta.xml` in that folder, with exactly these elements
>    in this order: `fullName` `Skip_Author_Guard__c`, `defaultValue` `false`,
>    `description` `Solo para cargas de datos y tests: deja crear el libro sin el alta de libros y le pone VV.AA. como autor. El sistema lo vuelve a poner a falso al guardar.`,
>    `label` `Saltar control de autor`, `trackTrending` `false`, `type` `Checkbox`.
> 2. `force-app/main/default/permissionsets/LibraryManager.permissionset-meta.xml`: add one
>    `fieldPermissions` block for `Book__c.Skip_Author_Guard__c` with `editable` `true`,
>    `readable` `true`, at its alphabetical place. Nothing else in the file changes.
>
> Do not deploy.

### 2. Tests first — `test-writer`

No stub (tests use DML only). Invoke `@agent-test-writer` (Agent tool,
`subagent_type: test-writer`) with this task file path. Then read every test file it
touched (Read tool) against `.claude/agents/test-writer.md` § Known platform traps before
accepting the red. If it stops, the red does not match the table, or a failure is not on an
assertion: STOP and report to the owner.

#### 2a. New class `TestDataFactory`

`force-app/main/default/classes/TestDataFactory.cls` (+ `-meta.xml`), `@IsTest`
`public with sharing class TestDataFactory`, with exactly one method in this task:

- `public static Author__c insertDefaultAuthor()` — inserts and returns
  `new Author__c(Name = 'VV.AA.', Code__c = 'VVAA')`.

#### 2b. New tests in `BookTriggerTest`

Contract: inserts with `Database.insert(…, false)`; on rejection assert exactly one error,
`StatusCode.FIELD_CUSTOM_VALIDATION_EXCEPTION`, empty `getFields()`, exact message. Each
method creates VV.AA. with `TestDataFactory.insertDefaultAuthor()` unless stated.

- `insertWithoutSkipFlagIsRejected`: insert one book (`Name` 'Libro') without
  `Skip_Author_Guard__c` → rejected with the guard message; no `Book__c` exists.
- `insertWithSkipFlagSavesAndClearsFlag`: insert one book with `Skip_Author_Guard__c` =
  `true` → saved; re-queried `Skip_Author_Guard__c` is `false`.
- `skipFlagInsertLinksDefaultAuthor`: insert one book with the flag → the book has exactly
  one `Book_Author__c`, `Author__c` = VV.AA., `Role__c` = `Author`.
- `skipFlagInsertWithoutDefaultAuthorIsRejected`: NO VV.AA. created; insert one book with
  the flag → rejected with «No se encuentra el autor VV.AA. (código VVAA). Cárgalo desde
  los datos semilla antes de crear libros.»; no `Book__c` and no `Book_Author__c` exist.
- `updateClearsSkipFlag`: book inserted with the flag; update
  `new Book__c(Id = book.Id, Skip_Author_Guard__c = true)` → saved; re-queried flag is
  `false`.
- `bulkSkipFlagInsertLinksOneDefaultAuthorEach`: 200 books with the flag (distinct names)
  → all saved; 200 `Book_Author__c` exist, all with `Author__c` = VV.AA. and `Role__c` =
  `Author`, exactly one per book; no book has the flag `true`.
- `bulkInsertWithoutSkipFlagIsRejected`: 200 books, flag `true` on even indexes only →
  even indexes saved, odd indexes rejected with the guard message; 100 books exist.

#### 2c. Existing tests to adjust (owner-approved exception in `test-writer.md`)

Change exactly this, nothing else in existing methods:

- **Rule A — setup, every test class in `force-app/main/default/classes`:** every
  `Book__c` a test inserts (directly or through a helper of the class) carries
  `Skip_Author_Guard__c = true`; every test method that inserts at least one `Book__c`
  first calls `TestDataFactory.insertDefaultAuthor()` — in the method, or in the same
  helper/setup code that inserts its books. If a class inserts books in `@TestSetup`, the
  call goes in that `@TestSetup`; never add a new `@TestSetup` for it.
- **Rule B — assertions, only these methods** (the expected numbers do not change; the
  query excludes VV.AA., keeping the returned `Author__c` in a variable to filter by):
  - `BookAuthorTriggerTest`: `invalidRoleIsRejected`, `missingAuthorIsRejected`,
    `sameAuthorTwiceInSameBookIsRejected`, `sameAuthorInDifferentBooksIsAllowed`,
    `bulkDistinctPairsSave`, `bulkRejectsLaterDuplicateOnly`, `bulkUniqueKeysAreSet`,
    `twoAuthorsWithRolesInOneBook` → every `Book_Author__c` query or subquery the method
    asserts on adds `Author__c != :<VV.AA. Id>`.
  - `AuthorTriggerTest.bulkDeleteBlocksOnlyAuthorsInBooks` → the final `Author__c` count
    adds `Id != :<VV.AA. Id>`.
  - `BookTriggerTest` (added by owner, 2026-12-18): `deleteBookWithEditionKeepsItsAuthors`
    and `deletingBookInListIsBlocked` → the `COUNT() FROM Book_Author__c WHERE Book__c = :book.Id`
    they assert (expected 1) adds `AND Author__c != :<VV.AA. Id>`; keep the value returned by
    `TestDataFactory.insertDefaultAuthor()` in a variable. Nothing else changes in them.

**Expected red:**

| Test                                           | At red           | Why (without the new code, what does the platform do?)                                         |
| ---------------------------------------------- | ---------------- | ---------------------------------------------------------------------------------------------- |
| `insertWithoutSkipFlagIsRejected`              | red on assertion | No guard: the book is saved.                                                                   |
| `insertWithSkipFlagSavesAndClearsFlag`         | red on assertion | Nothing resets the flag: it is stored `true`.                                                  |
| `skipFlagInsertLinksDefaultAuthor`             | red on assertion | No automatic link: 0 `Book_Author__c`.                                                         |
| `skipFlagInsertWithoutDefaultAuthorIsRejected` | red on assertion | The book is saved.                                                                             |
| `updateClearsSkipFlag`                         | red on assertion | The update stores `true`.                                                                      |
| `bulkSkipFlagInsertLinksOneDefaultAuthorEach`  | red on assertion | 0 links; flags stay `true`.                                                                    |
| `bulkInsertWithoutSkipFlagIsRejected`          | red on assertion | All 200 saved.                                                                                 |
| Every adjusted existing method (Rules A and B) | expected to pass | Without the trigger change no VV.AA. link is added, so the filtered counts equal the old ones. |

Every other existing test must still pass at red.

### 3. Implementation

- `BookHandler` (existing): before insert, the guard: every record whose
  `Skip_Author_Guard__c` is not `true` gets `record.addError('Los libros solo se pueden crear con el alta de libros, no directamente.')`.
  Before insert AND before update: set `Skip_Author_Guard__c = false` on every record.
- `BookAuthorHandler` (existing): `public static Id findDefaultAuthorId()` — returns the Id
  of the `Author__c` with `Code__c = 'VVAA'` (`WITH USER_MODE`, `LIMIT 1`) or `null`.
  Tasks 05 and 07 reuse it. Plus the method that, after insert, links VV.AA. (Role
  `Author`) to the books that were inserted with the flag; if `findDefaultAuthorId()` is
  `null`, or a link fails to save (`Database.insert(links, false, AccessLevel.USER_MODE)`),
  the corresponding book gets `addError` with the «No se encuentra el autor VV.AA. …
  antes de crear libros.» message (record error), so it is not created.
- `BookTrigger`: add `after insert`. Keep the existing calls and their order; the guard and
  the flag reset run first in the before branch.
- The flag is reset in before insert but after insert needs to know which books had it.
  `Trigger.new` keeps the same order in before and after insert of the same batch; with
  `allOrNone` false the platform may re-run before insert on the surviving records, so
  recompute whatever you carry on every before-insert run.

If any existing test fails after the implementation for a reason not covered by Rules A/B:
STOP and report to the owner (do not ask `test-writer` for unlisted changes).

### 4. Deploy

`sf project deploy start --source-dir force-app --target-org biblioteca` (owner approves).

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] Red matches the table (7 red on assertion; adjusted and other existing tests pass);
      then all green.
- [ ] Given a book inserted without the flag (single and bulk), then it is rejected with the
      exact record error; given the flag, it is saved, the flag is stored `false` (insert
      and update) and it has exactly one VV.AA. link with role `Author`; without VV.AA. it
      is not created and gets the exact message.
- [ ] Existing tests changed only as Rules A/B say (read the diff of every existing test
      class at Gate B).
- [ ] `Skip_Author_Guard__c` not in any layout (`git diff` of `layouts/` empty).
- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-tests.sh` green (Apex tests in the org, ≥ 90 % per class; Jest if LWC).
- [ ] Deployed to `biblioteca` with no errors.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

**Owner verification (only if the behaviour can only be seen in the org or is configured by clicks):**

- (none: no `On review` in this branch — owner.)

## Out of scope for this task

- `Edition__c` guard (task 03); `Replace_Default_Author__c` (task 04); deleting the last
  author (task 05); `BookService` and its bypass of the guard (task 07).
- `data/sample/` files and loading them (task 08); `docs/behaviour/` (task 09).
- Hiding or replacing the standard «Nuevo» button (out of scope for the branch).
