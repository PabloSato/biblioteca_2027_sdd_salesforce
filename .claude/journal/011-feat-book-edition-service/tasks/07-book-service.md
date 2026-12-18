# Task 07 — `BookService`: `createBook` and `createEdition`

Branch: feat/book-edition-service
Depends on: 02 (book guard, `findDefaultAuthorId()`), 03 (edition guard), 05 (last-author
rules), 06 (`CopyTrigger`)
Next: 08
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

Apex service `BookService` with `createBook` (book + authors + optional edition block with
one copy) and `createEdition` (edition block with one copy over existing books). It never
throws, and it bypasses the insert guards of tasks 02 and 03 for its own inserts only.

## Context (spec slice)

### General shape

- Each call creates a single book (`createBook`) or a single edition (`createEdition`).
- The service never throws: it always returns a result saying what was created and, for
  what was not, why (with the message of the rule that failed, e.g. «El título es
  obligatorio.»).
- If the book itself cannot be saved, nothing is created (no book, no links, no edition
  block) and the result says why.
- The service only receives Ids of catalogue records that already exist (saga, universe,
  collection, authors, shelf). It creates no catalogues.
- DML in user mode; permissions come from `LibraryManager`.
- In this branch the service is only called from Apex (no UI).

### `createBook` contract

- Receives:
  - Book: `Name`, `Subtitle__c`, `Synopsis__c`, `Tags__c`, `Is_Comic__c`,
    `Reading_Status__c`, `Saga__c`, `Saga_Number__c`, `Universe__c` (not the computed
    `Effective_Universe__c`, `Unique_Key__c`).
  - Authors: list (may be empty) of pairs `Author__c` Id + participation (`Role__c`:
    `Author`, `Illustrator`, `AuthorAndIllustrator`). A pair without participation is saved
    with `Author` (the field default).
  - Optional edition block: edition fields `Name`, `ISBN__c`, `Pages__c`,
    `Edition_Type__c`, `Languages__c`, `Collection__c`, `Collection_Number__c`,
    `Cover_URL__c` (not `Cover__c`, formula); and the shelf Id (`Shelf__c`) for the copy
    (the copy has no other fields: its number is automatic).
- Returns: the book Id if created, otherwise the list of error messages (several are
  possible, on different fields); the authors that failed, each with its author Id, its
  participation and the message (e.g. «Este autor ya está en este libro.»); whether VV.AA.
  was linked; if an edition block was requested: the edition and copy Ids, or the list of
  messages why it was not created.
- Behaviour: creates the book, its `Book_Author__c` (each with its `Role__c`) and,
  optionally, the edition block with one copy; the books of that edition are only the new
  book. If the edition block fails, the book and its author links stay; nothing of the
  block stays (no edition, no Libro-Edición, no copy). Author links are saved separately:
  if one fails, the others stay, and the service returns which failed and why. If no
  author link is saved (none passed, or all failed), the service links the book to VV.AA.
  (role `Author`). If at least one real author is saved, the book gets no VV.AA.
- VV.AA. not available: if the service needs VV.AA. (no author saved) and there is no
  author with `Code__c` = `VVAA`, or its link cannot be saved, the book is not created
  (book + VV.AA. link are atomic). Returned message: «No se encuentra el autor VV.AA.
  (código VVAA). Cárgalo desde los datos semilla antes de crear libros.» In that case the
  result still lists the failed authors (owner, Phase 2).

### `createEdition` contract

- Receives: the same edition fields as the `createBook` block, the list of `Book__c` Ids
  and the shelf Id. Creates the block (edition + one `Book_Edition__c` per book + one copy)
  all or nothing.
- Returns: the edition and copy Ids, or the list of error messages.

### Wrong inputs

- `createEdition` with an empty book list: nothing created; message «Indica al menos un
  libro para la edición.»
- `createEdition`, or the `createBook` block, without a shelf: nothing of the block is
  created; message «Indica la balda donde está la copia.»
- The same book twice in `createEdition`'s list: the block fails with the existing message
  «Este libro ya está en esta edición.» (not silently fixed).
- An Id that does not exist (book, shelf, saga, universe, collection, author): not checked
  separately; the platform's message is returned as is. If it is an author's, that link
  counts as failed and the others go on.

### Guards (tasks 02 and 03)

- `BookTrigger` rejects a `Book__c` insert without `Skip_Author_Guard__c = true`
  («Los libros solo se pueden crear con el alta de libros, no directamente.»); with the
  flag it links VV.AA. in after insert. `EditionTrigger` rejects an `Edition__c` insert
  without `Skip_Copy_Guard__c = true`. The spec: the triggers let the insert through when
  **the service marks it**. The service does NOT use the skip flags.

### Existing pieces to reuse

- `BookAuthorHandler.findDefaultAuthorId()` → VV.AA.'s Id or `null`.
- Existing rule messages that reach the service through `Database.SaveResult`: book
  («El título es obligatorio.», saga/number/universe rules), edition («El nombre es
  obligatorio.», ISBN format/unique, pages, collection number), `Book_Author__c`
  («Este autor ya está en este libro.»), `Book_Edition__c` («Este libro ya está en esta
  edición.»), `Copy__c` (required `Edition__c`, `Shelf__c`).
- `Reading_Status__c` is required with default `Pending`; `Languages__c` defaults to
  `Spanish`; `Is_Comic__c` defaults to `false`: the platform applies them when the field
  is not set on insert.

### Approved names and signatures (owner, Phase 2)

```apex
public with sharing class BookService {
  public class BookResult {
    public Id bookId;
    public List<String> errors = new List<String>();
    public List<AuthorFailure> authorFailures = new List<AuthorFailure>();
    public Boolean defaultAuthorLinked = false;
    public EditionResult edition;
  }
  public class EditionResult {
    public Id editionId;
    public Id copyId;
    public List<String> errors = new List<String>();
  }
  public class AuthorFailure {
    public Id authorId;
    public String role;
    public String message;
  }
  public static BookResult createBook(Book__c book, List<Book_Author__c> authors, Edition__c edition, Id shelfId)
  public static EditionResult createEdition(Edition__c edition, List<Id> bookIds, Id shelfId)
}
```

Test class: `BookServiceTest`. No other new class.

## Work order

### 1. Stub

`sf apex generate class --name BookService --output-dir force-app/main/default/classes`
(announce it), then write exactly the signatures above. `createBook` returns
`new BookResult()`; `createEdition` returns `new EditionResult()`. No other logic.

### 2. Tests first — `test-writer`

Invoke `@agent-test-writer` with this task file path. Read the test file against
`.claude/agents/test-writer.md` § Known platform traps before accepting the red. If it
stops, the red does not match the table, or a failure is not on an assertion: STOP.

Contract for `BookServiceTest`: call `BookService` directly (the stub exists). Unless
stated, each method creates VV.AA. with `TestDataFactory.insertDefaultAuthor()`, a
location chain (house → room → bookcase → shelf) and the authors it needs. Input records
are built in memory, never inserted by the test (`new Book__c(Name = …)`,
`new Book_Author__c(Author__c = …, Role__c = …)`, `new Edition__c(Name = …, Pages__c = 300, Edition_Type__c = 'Pocket')`).
Books the test needs to exist beforehand (for `createEdition`) are inserted with
`Skip_Author_Guard__c = true`. Before reading `result.edition.<field>`, assert
`result.edition` is not null (so a missing block fails on an assertion, not on a null
pointer). "Not a single X" = `COUNT()` of X is 0.

`createBook`:

- `createBookWithAuthorsCreatesBookAndLinks`: book `Name` 'Libro', `Subtitle__c`
  'Subtítulo'; authors A (`Author`) and B (`Illustrator`); no edition → `bookId` not null;
  `errors` empty; `authorFailures` empty; `defaultAuthorLinked` false; `edition` null;
  stored book has that `Name`, `Subtitle__c` and `Skip_Author_Guard__c` false; links = A
  `Author`, B `Illustrator`; no VV.AA. link.
- `authorWithoutRoleGetsAuthor`: one author A with `Role__c` null → link A saved with
  `Author`.
- `failedAuthorDoesNotStopOthers`: authors A, A again (`Illustrator`) and C → book created;
  links A and C saved; `authorFailures` has one entry: `authorId` A, `role`
  `Illustrator`, `message` «Este autor ya está en este libro.»; `defaultAuthorLinked`
  false.
- `noAuthorsLinksDefaultAuthor`: empty author list → book created; `defaultAuthorLinked`
  true; exactly one link: VV.AA., `Author`.
- `allAuthorsFailLinksDefaultAuthor`: one author A with `Role__c` 'Editor' → book created;
  one `authorFailures` entry for A with role 'Editor' and a non-blank message;
  `defaultAuthorLinked` true; exactly one link: VV.AA.
- `noDefaultAuthorAndNoAuthorSavedCreatesNothing`: NO VV.AA.; empty author list → `bookId`
  null; `errors` equals [«No se encuentra el autor VV.AA. (código VVAA). Cárgalo desde los
  datos semilla antes de crear libros.»]; not a single `Book__c` or `Book_Author__c`.
- `noDefaultAuthorAndAllAuthorsFailReturnsFailures`: NO VV.AA.; one author A with role
  'Editor' → `bookId` null; `errors` equals [the same message]; `authorFailures` has one
  entry for A; not a single `Book__c`.
- `noDefaultAuthorButRealAuthorSavedCreatesBook`: NO VV.AA.; author A → book created;
  `defaultAuthorLinked` false; links = only A.
- `invalidBookCreatesNothing`: book `Name` ' ', author A, edition block with a valid
  edition and shelf → `bookId` null; `errors` contains «El título es obligatorio.»;
  `edition` null; not a single `Book__c`, `Book_Author__c`, `Edition__c`,
  `Book_Edition__c` or `Copy__c`.
- `bookWithSeveralErrorsReturnsAll`: book `Name` '' and `Saga_Number__c` 3 without saga
  → `bookId` null; `errors` contains «El título es obligatorio.» and «El número en la saga
  solo se puede indicar si el libro pertenece a una saga.»
- `createBookWithEditionBlock`: author A; edition `Name` 'Edición' with shelf S → book
  created; `edition.editionId` and `edition.copyId` not null; `edition.errors` empty; one
  `Book_Edition__c` (book, edition); the copy has that edition and S; stored edition has
  `Skip_Copy_Guard__c` false and `Languages__c` 'Spanish'.
- `failedEditionBlockKeepsBookAndAuthors`: author A; edition with `ISBN__c` 'abc' and
  shelf S → book created with link A; `edition.editionId` and `edition.copyId` null;
  `edition.errors` contains «El ISBN debe tener 10 caracteres (9 dígitos y un dígito o una
  X al final) o 13 dígitos, sin guiones ni espacios.»; not a single `Edition__c`,
  `Book_Edition__c` or `Copy__c`.
- `editionBlockWithoutShelfCreatesNoBlock`: author A; valid edition; shelf null → book
  created; `edition.errors` equals [«Indica la balda donde está la copia.»]; not a single
  `Edition__c`.
- `nonexistentAuthorIdCountsAsFailure`: author X inserted and then deleted; authors X and A
  → book created; link A saved; one `authorFailures` entry with `authorId` X and a
  non-blank message.
- `guardStillAppliesAfterServiceCall`: `createBook` with author A → `bookId` not null;
  then a direct `Database.insert(new Book__c(Name = 'Directo'), false)` → rejected with
  «Los libros solo se pueden crear con el alta de libros, no directamente.»

`createEdition` (books B1, B2 inserted beforehand with `Skip_Author_Guard__c = true`):

- `createEditionForExistingBooks`: valid edition, [B1, B2], shelf S → `editionId` and
  `copyId` not null; `errors` empty; two `Book_Edition__c` (B1, B2) for that edition; one
  copy with that edition and S.
- `createEditionWithoutBooksCreatesNothing`: [] → `errors` equals [«Indica al menos un
  libro para la edición.»]; with `null` → the same; not a single `Edition__c`.
- `createEditionWithoutShelfCreatesNothing`: [B1], shelf null → `errors` equals [«Indica la
  balda donde está la copia.»]; not a single `Edition__c`.
- `sameBookTwiceFailsWholeBlock`: [B1, B1], shelf S → `editionId` and `copyId` null;
  `errors` contains «Este libro ya está en esta edición.»; not a single `Edition__c`,
  `Book_Edition__c` or `Copy__c`.
- `invalidEditionCreatesNothing`: edition `Name` ' ', [B1], S → `errors` contains «El
  nombre es obligatorio.»; not a single `Edition__c`, `Book_Edition__c` or `Copy__c`.
- `nonexistentShelfCreatesNothing`: shelf inserted then deleted; [B1] → `errors` not empty;
  not a single `Edition__c`, `Book_Edition__c` or `Copy__c`.
- `nonexistentBookCreatesNothing`: [Id of a book inserted then deleted] with S → `errors`
  not empty; not a single `Edition__c`, `Book_Edition__c` or `Copy__c`.

Never throws:

- `nullArgumentsDoNotThrow`: `createBook(null, null, null, null)` returns a result with
  `bookId` null and `errors` containing «El título es obligatorio.»;
  `createEdition(null, null, null)` returns `errors` equal to [«Indica al menos un libro
  para la edición.», «Indica la balda donde está la copia.»]. No exception escapes.

**Expected red** (stub returns empty results):

| Test                                              | At red           | Why (with the stub, what happens?) |
| ------------------------------------------------- | ---------------- | ---------------------------------- |
| `createBookWithAuthorsCreatesBookAndLinks`        | red on assertion | `bookId` null.                     |
| `authorWithoutRoleGetsAuthor`                     | red on assertion | No link saved.                     |
| `failedAuthorDoesNotStopOthers`                   | red on assertion | `bookId` null; no failures listed. |
| `noAuthorsLinksDefaultAuthor`                     | red on assertion | `bookId` null.                     |
| `allAuthorsFailLinksDefaultAuthor`                | red on assertion | `bookId` null.                     |
| `noDefaultAuthorAndNoAuthorSavedCreatesNothing`   | red on assertion | `errors` empty.                    |
| `noDefaultAuthorAndAllAuthorsFailReturnsFailures` | red on assertion | `errors` empty.                    |
| `noDefaultAuthorButRealAuthorSavedCreatesBook`    | red on assertion | `bookId` null.                     |
| `invalidBookCreatesNothing`                       | red on assertion | `errors` empty.                    |
| `bookWithSeveralErrorsReturnsAll`                 | red on assertion | `errors` empty.                    |
| `createBookWithEditionBlock`                      | red on assertion | `bookId` null / `edition` null.    |
| `failedEditionBlockKeepsBookAndAuthors`           | red on assertion | `bookId` null.                     |
| `editionBlockWithoutShelfCreatesNoBlock`          | red on assertion | `bookId` null.                     |
| `nonexistentAuthorIdCountsAsFailure`              | red on assertion | `bookId` null.                     |
| `guardStillAppliesAfterServiceCall`               | red on assertion | `bookId` null.                     |
| `createEditionForExistingBooks`                   | red on assertion | `editionId` null.                  |
| `createEditionWithoutBooksCreatesNothing`         | red on assertion | `errors` empty.                    |
| `createEditionWithoutShelfCreatesNothing`         | red on assertion | `errors` empty.                    |
| `sameBookTwiceFailsWholeBlock`                    | red on assertion | `errors` empty.                    |
| `invalidEditionCreatesNothing`                    | red on assertion | `errors` empty.                    |
| `nonexistentShelfCreatesNothing`                  | red on assertion | `errors` empty.                    |
| `nonexistentBookCreatesNothing`                   | red on assertion | `errors` empty.                    |
| `nullArgumentsDoNotThrow`                         | red on assertion | `errors` empty.                    |

Every existing test must still pass at red.

### 3. Implementation

- Guard bypass: `BookHandler` and `EditionHandler` each get a
  `public static Boolean serviceInsertInProgress = false;`. Their insert guard does not
  reject while it is `true`, and `BookHandler`'s after insert does not link VV.AA. for
  books that did not carry the skip flag (unchanged). `BookService` sets it to `true`
  right before its own `Book__c` / `Edition__c` insert and back to `false` right after, in
  a `finally`.
- `createBook`:
  1. Savepoint. Build a new `Book__c` copying only the contract fields that are not null
     from `book` (`book` null → empty book). Insert it (`Database.insert(…, false,
AccessLevel.USER_MODE)`). Failure → `errors` = the messages of the `SaveResult`, in
     order; return (no links, no block; `edition` stays null).
  2. Authors (`null` list → empty; `null` entries skipped): one new `Book_Author__c` per
     entry with the new book, its `Author__c` and its `Role__c`, or `Author` if blank.
     Insert all in one `Database.insert(…, false, AccessLevel.USER_MODE)`. Each failure →
     `AuthorFailure` with `authorId`, the `role` attempted and `message` = its error
     messages joined with a space, in input order.
  3. No link saved → `findDefaultAuthorId()`; insert the VV.AA. link (role `Author`). If
     there is no VV.AA. or the link fails → roll back to the savepoint; `bookId` null;
     `errors` = [«No se encuentra el autor VV.AA. (código VVAA). Cárgalo desde los datos
     semilla antes de crear libros.»]; keep `authorFailures`; return. Otherwise
     `defaultAuthorLinked` = true.
  4. `bookId` = the new Id. If `edition` is not null → `edition` result = the block with
     [new book Id] and `shelfId`.
- Block (shared by both operations): books empty/null → message «Indica al menos un libro
  para la edición.»; shelf null → «Indica la balda donde está la copia.» (both if both;
  in that order); with any of them, create nothing and return. Otherwise savepoint; insert
  a new `Edition__c` with only the contract fields that are not null; then one
  `Book_Edition__c` per book Id (input order, one DML); then one `Copy__c` (edition,
  shelf). Any failure → `errors` = all messages of the failed step, in order; roll back to
  the block's savepoint; `editionId`/`copyId` null.
- `createEdition` = the block with `bookIds` and `shelfId`.
- Never throws: each public method catches any `Exception`, rolls back to its first
  savepoint and returns `errors` = [the exception's message] with no Ids.
- If coverage of `BookService` stays under 90 % with these tests: STOP and report (do not
  add tests yourself).

### 4. Deploy

`sf project deploy start --source-dir force-app --target-org biblioteca` (owner approves).

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] Red matches the table (23 red on assertion); then all green.
- [ ] Every contract case above holds: book + links + optional block; failed authors listed
      and not blocking; VV.AA. only when no author saved; no VV.AA. → nothing created;
      block all-or-nothing; wrong inputs return their messages; no exception escapes;
      direct inserts still rejected after a service call.
- [ ] `BookService` uses no skip flag; flags of created records stored `false`.
- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-tests.sh` green (Apex tests in the org, ≥ 90 % per class; Jest if LWC).
- [ ] Deployed to `biblioteca` with no errors.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

**Owner verification (only if the behaviour can only be seen in the org or is configured by clicks):**

- (none: no `On review` in this branch — owner.)

## Out of scope for this task

- Any UI (LWC, flow, action) calling the service; replacing the «Nuevo» button.
- Creating catalogues or copies outside the block.
- `data/sample/` (task 08); `docs/behaviour/` (task 09).
