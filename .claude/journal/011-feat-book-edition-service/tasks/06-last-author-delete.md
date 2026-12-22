# Task 06 — Deleting the last author of a book

Branch: feat/book-edition-service
Depends on: 05 (`Replace_Default_Author__c`; `bulkReplaceFlag`;
`BookAuthorHandler.findDefaultAuthorId()` from 02)
Next: 07
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

Deleting the last `Book_Author__c` of a book links VV.AA. (if the deleted author is real)
or is prevented (if it is VV.AA., or if VV.AA. does not exist), also in bulk.

## Context (spec slice)

- Rule of the model: a book always has at least one author (VV.AA. if no other is given).
- If the last `Book_Author__c` of a book is deleted and its author is a real author, the
  delete happens and the system links VV.AA. to the book with role «Autor» (`Author`).
- If the only `Book_Author__c` left on the book is VV.AA.'s, its delete is prevented with
  «Un libro siempre tiene al menos un autor: no se puede quitar VV.AA. si es su único autor.»
- If the last `Book_Author__c` of a book (real author) is deleted and there is no author
  with `Code__c` = `VVAA`, the delete is prevented with «No se encuentra el autor VV.AA.
  (código VVAA). Cárgalo desde los datos semilla antes de quitar el último autor de un
  libro.»
- Both messages are **record** errors (not on a field), `FIELD_CUSTOM_VALIDATION_EXCEPTION`.
- Several `Book_Author__c` of the same book deleted at once that would leave it without
  authors (only via API or load): if all are real authors, they are deleted and the system
  links ONE VV.AA.; if VV.AA.'s link is among them, only VV.AA.'s delete is rejected (with
  the «Un libro siempre tiene…» message), the others are deleted and the book stays with
  VV.AA.
- When the book is deleted, its `Book_Author__c` are deleted in cascade and none of the
  above applies (the platform does not run triggers on cascade-deleted children).
- It is the only way an existing book could lose all authors: changing the author of a
  `Book_Author__c` leaves another author; `Book_Author__c.Book__c` is not reparentable; an
  `Author__c` with books cannot be deleted.
- Existing since tasks 02 and 05: books inserted with `Skip_Author_Guard__c = true` get one
  VV.AA. link (role `Author`); a link inserted with `Replace_Default_Author__c = true`
  deletes the VV.AA. link of its book in after insert (at that moment the book already has
  the new link, so it is not the last one and must stay allowed).
  `BookAuthorHandler.findDefaultAuthorId()` returns VV.AA.'s Id or `null`.
  `BookAuthorTrigger` events today: before insert, before update, after insert.
- Approved names: logic in `BookAuthorHandler`; tests in `BookAuthorTriggerTest`. No new
  class or trigger. User-mode queries and DML.

## Work order

### 1. Tests first — `test-writer`

No metadata, no stub. Invoke `@agent-test-writer` with this task file path. Read the test
file against `.claude/agents/test-writer.md` § Known platform traps before accepting the
red. If it stops, the red does not match the table, or a failure is not on an assertion:
STOP.

New methods in `BookAuthorTriggerTest`. Each creates VV.AA. with
`TestDataFactory.insertDefaultAuthor()` (unless stated) and books with
`Skip_Author_Guard__c = true` (each starts with one VV.AA. link). "Book with only A" =
insert link (B, A, `Replace_Default_Author__c = true`). Deletes with
`Database.delete(…, false)`; on rejection exactly one error,
`StatusCode.FIELD_CUSTOM_VALIDATION_EXCEPTION`, empty `getFields()`, exact message.

- `deleteLastRealAuthorLinksDefaultAuthor`: book with only A; delete the A link → success;
  the book has exactly one link: VV.AA., role `Author`.
- `deleteOnlyDefaultAuthorIsBlocked`: book with only VV.AA.; delete that link → rejected
  with «Un libro siempre tiene al menos un autor: no se puede quitar VV.AA. si es su único
  autor.»; the link still exists.
- `deleteLastAuthorWithoutDefaultAuthorIsBlocked`: book with only A; then delete the VV.AA.
  `Author__c` record (no longer linked, so allowed); delete the A link → rejected with
  «No se encuentra el autor VV.AA. (código VVAA). Cárgalo desde los datos semilla antes de
  quitar el último autor de un libro.»; the A link still exists.
- `deleteDefaultAuthorWithOtherAuthorsSucceeds`: book with VV.AA. and A; delete VV.AA.'s link
  → success; links = only A.
- `deleteAllRealAuthorsAtOnceLinksOneDefaultAuthor`: book with only A, then add C without
  flag (links A, C); delete both in one call → both succeed; links = exactly one, VV.AA.,
  role `Author`.
- `deleteAllAuthorsIncludingDefaultRejectsOnlyDefault`: book with VV.AA., A and C (no
  flags); delete the three in one call → A and C succeed; VV.AA. rejected with the «Un
  libro siempre tiene…» message; links = only VV.AA.
- `bulkDeleteLastAuthorsLinksDefaultAuthorPerBook`: 200 books, each with only A (one author
  A; the 200 flagged links inserted in ONE insert, so the setup also runs the replacement
  path of task 05 with 200 records); delete the 200 A links in one call → 200 succeed;
  exactly 200 links remain, all VV.AA., one per book, role `Author`. This is the
  trigger's only 200-record test.

**Expected red:**

| Test                                                 | At red                | Why (without the new code, what does the platform do?)                                                      |
| ---------------------------------------------------- | --------------------- | ----------------------------------------------------------------------------------------------------------- |
| `deleteLastRealAuthorLinksDefaultAuthor`             | red on assertion      | The delete happens and nothing adds VV.AA.: 0 links.                                                        |
| `deleteOnlyDefaultAuthorIsBlocked`                   | red on assertion      | The delete succeeds.                                                                                        |
| `deleteLastAuthorWithoutDefaultAuthorIsBlocked`      | red on assertion      | The delete succeeds.                                                                                        |
| `deleteDefaultAuthorWithOtherAuthorsSucceeds`        | expected to pass      | Plain delete; A remains. Negative guard: fails if the implementation blocks a delete that leaves an author. |
| `deleteAllRealAuthorsAtOnceLinksOneDefaultAuthor`    | red on assertion      | 0 links remain.                                                                                             |
| `deleteAllAuthorsIncludingDefaultRejectsOnlyDefault` | red on assertion      | All three deleted.                                                                                          |
| `bulkDeleteLastAuthorsLinksDefaultAuthorPerBook`     | red on assertion      | 0 links remain.                                                                                             |
| Deleting the book skips the rule                     | not tested — platform | Master-detail cascade; the platform does not run triggers on cascade-deleted children.                      |

#### Existing tests to adjust (owner-approved exception in `test-writer.md`)

Only this change. Nothing else changes in existing methods:

- Remove `BookAuthorTriggerTest.bulkReplaceFlag` (rule: one 200-record test per trigger;
  `bulkDeleteLastAuthorsLinksDefaultAuthorPerBook` replaces it and its setup inserts 200
  flagged links in one load).

Every other existing test must still pass at red. If an existing test fails after the
implementation: STOP and report to the owner.

### 2. Implementation

- `BookAuthorTrigger`: add `before delete` and `after delete`.
- `BookAuthorHandler`, before delete: per book of `Trigger.old`, count its links that are
  not being deleted (one user-mode query). Book with 0 left: if VV.AA.'s link is among the
  deleted ones, `addError` with the «Un libro siempre tiene…» message on that link only;
  otherwise, if `findDefaultAuthorId()` is `null`, `addError` with the «No se encuentra el
  autor VV.AA. … quitar el último autor de un libro.» message on every deleted link of
  that book.
- After delete: for the books of `Trigger.old` that now have 0 links (one user-mode query),
  insert one VV.AA. link each, `Role__c` = `Author` (user-mode DML).

### 3. Deploy

`sf project deploy start --source-dir force-app --target-org biblioteca` (owner approves).

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] Red matches the table (6 red on assertion, 1 expected to pass); then all green.
- [ ] Existing tests changed only as § «Existing tests to adjust» says.
- [ ] Given a book whose last real author is deleted (single, several at once, bulk 200),
      then exactly one VV.AA. link with role `Author` is added per book; deleting VV.AA.
      when it is the only author is rejected with the exact record error (only that link,
      also in a mixed delete); without VV.AA. the delete of the last author is rejected
      with the exact message.
- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-red.sh` green (the task's test classes, in the org). The full
      suite, with coverage ≥ 90 % per class, runs in the pre-commit.
- [ ] Deployed to `biblioteca` with no errors.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

**Owner verification (only if the behaviour can only be seen in the org or is configured by clicks):**

- (none: no `On review` in this branch — owner.)

## Out of scope for this task

- Restoring `Book_Author__c` from the recycle bin (no rule in the spec).
- Copies and editions (task 07); `BookService` (task 08); `data/sample/` (task 09);
  `docs/behaviour/` (task 10).
