# Task 05 — «Sustituir VV.AA.» flag on Libro-Autor

Branch: feat/book-edition-service
Depends on: 02 (books inserted with `Skip_Author_Guard__c` get VV.AA.;
`BookAuthorHandler.findDefaultAuthorId()`; `TestDataFactory.insertDefaultAuthor()`),
04 (trimmed tests: `BookAuthorTriggerTest` keeps `bulkRejectsLaterDuplicateOnly` as its
only 200-record test)
Next: 06
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

A `Book_Author__c` created with `Replace_Default_Author__c` = `true` removes the VV.AA. link
of its book and stays in its place; the flag never stays `true`.

## Context (spec slice)

- Replacement flag on `Book_Author__c` (owner's option A): a `Book_Author__c` created with
  the checkbox `true` removes the link with VV.AA. of its book and stays in its place. With
  the checkbox `false` (default), the link is added next to VV.AA. (anthology case). It is
  transient: `false` by default, and the system sets it back to `false` before saving.
  - API name `Replace_Default_Author__c`, label «Sustituir VV.AA.»; NOT on any page layout;
    HAS field permission in `LibraryManager`.
  - If the book has no link with VV.AA., or the author of the new `Book_Author__c` is VV.AA.
    itself, the flag does nothing: the link is saved normally and without error.
  - VV.AA. is only removed if the new `Book_Author__c` is saved. If it fails (repeated
    author, invalid role…), VV.AA. stays.
- VV.AA. can coexist with real authors in the same book. Adding a real author to a book
  that has VV.AA. does not remove VV.AA. (without the flag).
- VV.AA. = the `Author__c` with `Code__c` = `VVAA`; find it with the existing
  `BookAuthorHandler.findDefaultAuthorId()` (task 02). If it does not exist, the flag does
  nothing and raises no error.
- On update the flag does nothing except being reset to `false` (the rule speaks of a
  `Book_Author__c` «que se crea»).
- Existing: `BookAuthorTrigger` (before insert, before update) →
  `BookAuthorHandler.enforceOneLinkPerAuthorAndBook(Trigger.new, Trigger.oldMap)`
  («Este autor ya está en este libro.» on `Author__c`). Since task 02, a book inserted with
  `Skip_Author_Guard__c = true` gets one VV.AA. link (role `Author`) automatically; tests
  create VV.AA. with `TestDataFactory.insertDefaultAuthor()`.
- `Book_Author__c.Role__c`: restricted picklist `Author` (default) / `Illustrator` /
  `AuthorAndIllustrator`.
- Approved names: logic in `BookAuthorHandler`; tests in `BookAuthorTriggerTest`. No new
  class or trigger. Deleting the VV.AA. link uses user-mode DML.
- sf-admin writes the field and its permission (owner decision: custom fields and their
  `LibraryManager` permissions go to sf-admin; XML hand-written, validated by deploy).

## Work order

### 1. Field and permission — sf-admin

Invoke the Agent tool with `subagent_type: sf-admin` and exactly this assignment
(verbatim). Compare element by element; list differences at Gate B.

> Create one custom field and its permission in `LibraryManager`. Nothing else: no
> layouts, no other fields, no change to any `.object-meta.xml`.
>
> 1. `force-app/main/default/objects/Book_Author__c/fields/Replace_Default_Author__c.field-meta.xml`,
>    same style as `force-app/main/default/objects/Book__c/fields/Is_Comic__c.field-meta.xml`,
>    with exactly these elements in this order: `fullName` `Replace_Default_Author__c`,
>    `defaultValue` `false`,
>    `description` `Al crear el Libro-Autor, quita a VV.AA. del libro y deja a este autor en su lugar. El sistema lo vuelve a poner a falso al guardar.`,
>    `label` `Sustituir VV.AA.`, `trackTrending` `false`, `type` `Checkbox`.
> 2. `force-app/main/default/permissionsets/LibraryManager.permissionset-meta.xml`: add one
>    `fieldPermissions` block for `Book_Author__c.Replace_Default_Author__c` with
>    `editable` `true`, `readable` `true`, at its alphabetical place. Nothing else changes.
>
> Do not deploy.

### 2. Tests first — `test-writer`

No stub. Invoke `@agent-test-writer` with this task file path. Read the test file against
`.claude/agents/test-writer.md` § Known platform traps before accepting the red. If it
stops, the red does not match the table, or a failure is not on an assertion: STOP.

New methods in `BookAuthorTriggerTest` (every method creates VV.AA. with
`TestDataFactory.insertDefaultAuthor()` and inserts books with
`Skip_Author_Guard__c = true`, so each new book starts with one VV.AA. link). "Links of the
book" = the `Book_Author__c` with that `Book__c`, re-queried.

- `replaceFlagRemovesDefaultAuthor`: book B; insert link (B, author A, flag `true`) →
  saved; links of B = only A; the A link has the flag `false`.
- `withoutFlagDefaultAuthorStays`: book B; insert link (B, A) without the flag → links of B
  = VV.AA. and A.
- `updateClearsReplaceFlagAndKeepsLinks`: book B; insert link (B, A) without the flag;
  update `new Book_Author__c(Id = link.Id, Replace_Default_Author__c = true)` → saved; flag
  re-queried `false`; links of B = VV.AA. and A.
- `replaceFlagWithoutDefaultAuthorLinkDoesNothing`: book B; insert (B, A, flag `true`) →
  B has only A; then insert (B, C, flag `true`) → saved without error; links of B = A and
  C.
- `replaceFlagOnDefaultAuthorItselfDoesNothing`: book B; insert (B, A, flag `true`) → B
  has only A; then insert (B, VV.AA., flag `true`) → saved without error; links of B = A
  and VV.AA.
- `failedLinkKeepsDefaultAuthor`: book B; insert (B, A) without flag; then insert
  (B, A, flag `true`) with `Database.insert(…, false)` → rejected with «Este autor ya está
  en este libro.»; links of B = VV.AA. and A.
- `twoFlaggedLinksInOneInsertRemoveDefaultAuthorOnce`: book B; insert (B, A, flag) and
  (B, C, flag) in one `Database.insert(…, false)` → both saved without error; links of B =
  A and C.
- `bulkReplaceFlag`: 200 books (flag); one author A; 200 links (book i, A, flag `true`) in
  one insert → all saved; no `Book_Author__c` with VV.AA. remains; 200 links with A; none
  has the flag `true`.

**Expected red:**

| Test                                                | At red           | Why (without the new code, what does the platform do?)                          |
| --------------------------------------------------- | ---------------- | ------------------------------------------------------------------------------- |
| `replaceFlagRemovesDefaultAuthor`                   | red on assertion | VV.AA. stays; the flag is stored `true`.                                        |
| `withoutFlagDefaultAuthorStays`                     | expected to pass | Without the flag nothing removes VV.AA. today either.                           |
| `updateClearsReplaceFlagAndKeepsLinks`              | red on assertion | The update stores `true`.                                                       |
| `replaceFlagWithoutDefaultAuthorLinkDoesNothing`    | red on assertion | Its first step (B has only A) fails: VV.AA. is not removed.                     |
| `replaceFlagOnDefaultAuthorItselfDoesNothing`       | red on assertion | Its first step (B has only A) fails: VV.AA. is not removed.                     |
| `failedLinkKeepsDefaultAuthor`                      | expected to pass | Nothing removes VV.AA.; the duplicate is already rejected by the existing rule. |
| `twoFlaggedLinksInOneInsertRemoveDefaultAuthorOnce` | red on assertion | VV.AA. stays.                                                                   |
| `bulkReplaceFlag`                                   | red on assertion | 200 VV.AA. links remain; flags stored `true`.                                   |

`withoutFlagDefaultAuthorStays` and `failedLinkKeepsDefaultAuthor` pass at red on purpose.
They are negative guards: they fail if the implementation removes VV.AA. without the flag,
or before the new link is saved.

`bulkReplaceFlag` is the trigger's only 200-record test from this task on (rule: one per
trigger).

#### Existing tests to adjust (owner-approved exception in `test-writer.md`)

Only this change. Nothing else changes in existing methods:

- `BookAuthorTriggerTest.bulkRejectsLaterDuplicateOnly`: 200 → 3 records (rule: logic
  inside one load is tested with 2–3 records; `bulkReplaceFlag` is now the 200 test).
  Keep its name, helpers, messages and assertion style. Change only the number of records,
  the index of the duplicate and the expected count:
  - one book (with the skip flag) and two authors A0, A1;
  - 3 links in one `Database.insert(…, false)`: `[0]` (book, A0), `[1]` (book, A1),
    `[2]` (book, A0);
  - `[0]` and `[1]` saved; `[2]` rejected with the same duplicate assertion the method
    uses today;
  - the count the method asserts is the links with A0 or A1 (VV.AA. excluded, as today): 2.

Every other existing test must still pass at red.

### 3. Implementation

- `BookAuthorHandler`: before insert AND before update, `Replace_Default_Author__c = false`
  on every record. After insert: for the links that were inserted with the flag `true`
  (same carry-over note as task 02: `Trigger.new` keeps its order between before and after
  insert of a batch; a partial-save retry re-runs before insert on the survivors) and
  whose `Author__c` is not VV.AA., delete the VV.AA. link of their books, once per book, in
  one user-mode DML. If `findDefaultAuthorId()` is `null`, do nothing.
- `BookAuthorTrigger`: events `before insert, before update, after insert`; the existing
  call stays first and unchanged.

### 4. Deploy

`sf project deploy start --source-dir force-app --target-org biblioteca` (owner approves).

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] Red matches the table (6 red on assertion, 2 expected to pass); then all green.
- [ ] Given a book with VV.AA., when a link is created with the flag, then only the new
      author remains (single, two in one insert, bulk 200) and the flag is stored `false`;
      without the flag, VV.AA. stays; on update the flag is reset and nothing else changes;
      no VV.AA. link or new author VV.AA. → saved without error; failed link → VV.AA. stays.
- [ ] Existing tests changed only as § «Existing tests to adjust» says.
- [ ] `Replace_Default_Author__c` not in any layout (`git diff` of `layouts/` empty).
- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-red.sh` green (the task's test classes, in the org). The full
      suite, with coverage ≥ 90 % per class, runs in the pre-commit.
- [ ] Deployed to `biblioteca` with no errors.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

**Owner verification (only if the behaviour can only be seen in the org or is configured by clicks):**

- (none: no `On review` in this branch — owner.)

## Out of scope for this task

- Deleting the last author of a book (task 06).
- `BookService` (task 08); `data/sample/` (task 09); `docs/behaviour/` (task 10).
