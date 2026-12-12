# Task 04 — Book–Author link (Libro-Autor), one link per pair, Autor delete block

Branch: feat/book-author
Depends on: 01 (`Author__c`, `AuthorTrigger`, `AuthorTriggerTest`, sf-admin verdict), 03
(`Book__c`, layouts)
Next: 05
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

Deliver `Book_Author__c` («Libro-Autor») end to end: object and fields, one link per author
and book (`BookAuthorTrigger` + `BookAuthorHandler`), the block on deleting an Autor that is
in some book, cascade delete with the book, layouts with the «Autores» / «Libros» related
lists and `LibraryManager` access.

## Context (spec slice)

- Goal of the feature: a book shows its authors and an author shows their books. Each
  Libro-Autor record says that an author took part in a book and how. A book can have
  several authors and an author can be in several books.
- `Book__c` («Libro», Name label «Título») and `Author__c` («Autor», Name «Nombre», unique)
  exist (tasks 01 and 03), with layouts `Book__c-Book Layout` and `Author__c-Author Layout`
  and `AuthorTrigger` (before insert/update → `RecordNameUniqueness`).
- `Book_Author__c`: label «Libro-Autor», plural «Libro-Autores». Object settings as the
  other objects (reports, search, Bulk API enabled; activities, history, feeds disabled);
  sharing **controlled by parent** (master-detail). No tab.

| Field (label) | API name    | Type                                                                        | Required | Other                                                                                                 |
| ------------- | ----------- | --------------------------------------------------------------------------- | -------- | ----------------------------------------------------------------------------------------------------- |
| Número        | `Name`      | Standard Name field, Auto Number, display format `LA-{0000}`, starting at 1 | —        | Set by the system (LA-0001, LA-0002…); never typed.                                                   |
| Libro         | `Book__c`   | Master-Detail to `Book__c`                                                  | Yes      | Deleting a book deletes its Libro-Autor records; authors untouched. Not changeable after creation.    |
| Autor         | `Author__c` | Lookup to `Author__c`                                                       | Yes      | Delete constraint Restrict: an author cannot be deleted while it has Libro-Autor records. Changeable. |
| Rol           | `Role__c`   | Picklist (values on the field, restricted)                                  | Yes      | Default «Autor» (`Author`). Always changeable.                                                        |

- Relationships: `Book_Author__c.Book__c` → relationship name `Book_Authors`, related list
  label «Autores» on the Libro page. `Book_Author__c.Author__c` → relationship name
  `Book_Authors`, related list label «Libros» on the Autor page.
- **Rol values**, in this order (API name English PascalCase, label Spanish Title Case);
  restricted: any other value is rejected, also via API; no new global value set:

  | Label              | API name               |
  | ------------------ | ---------------------- |
  | Autor              | `Author`               |
  | Ilustrador         | `Illustrator`          |
  | Autor e Ilustrador | `AuthorAndIllustrator` |

- **Required picklist and default:** Rol is required. New record from the UI comes
  pre-filled «Autor»; created via API without the field gets `Author`. Saving with the value
  cleared is rejected (platform check, no custom message).
- **One link per author and book:** an author can appear only once in each book, whatever
  the role. The same author in different books is allowed. Saving a Libro-Autor whose book
  and author are already linked by another record is rejected with «Este autor ya está en
  este libro.» on the Autor field. Applies on create and when the author of an existing
  record changes, from the UI or API/data loads. Within one load, the first record for a
  book–author pair is saved and the next is rejected.
- **Editing:** the book cannot be changed after creation (no reparenting; to fix it, delete
  and recreate). The author can be changed (re-checks the rule above). The role can always
  be changed.
- **Delete behaviour:** deleting a book deletes all its Libro-Autor records; the authors are
  not changed. An author in at least one Libro-Autor record cannot be deleted (UI and
  API/data loads): the user sees, never the platform's technical message, exactly «No se
  puede borrar este autor porque participa en algún libro. Quítalo de esos libros antes de
  borrarlo.». An author with no Libro-Autor records deletes normally. In branch 002 the same
  pattern (Restrict + trigger before delete with `addError`) delivered the Spanish text with
  a single error, in Apex tests and in the UI; here it must be proven again (see Definition
  of done).
- «VV.AA.» behaves like any other author (no special protection).
- Layouts: Libro page gets related list «Autores» with columns **Autor** and **Rol** (no
  Número) and a «New» button (creating from it pre-fills the book). Autor page gets related
  list «Libros» with columns **Libro** and **Rol** (no Número) and «New» (pre-fills the
  author). Libro-Autor page: Número (read-only), Libro, Autor, Rol.
- `LibraryManager`: Read, Create, Edit, Delete on `Book_Author__c`; no View All / Modify
  All; no field permission entries for `Book__c`, `Author__c`, `Role__c` (required fields).
- **sf-admin constraint (owner decision):** if the owner approved sf-admin's work in task
  01, sf-admin creates the declarative objects and fields; if not, the main agent does.
- Project rules: no `gender` (org `en_US`); messages custom, Spanish; Apex user-mode
  queries with `WHERE`, no SOQL/DML in loops; tests in bulk (200), ≥ 90 % per class; red →
  green.
- Apex names approved by the owner in Phase 2: trigger `BookAuthorTrigger`, class
  `BookAuthorHandler`, test class `BookAuthorTriggerTest`; `AuthorTrigger` gains
  `before delete` and reuses the existing `LocationHandler.blockDeleteWithChildren`
  unchanged. No other classes without asking.

## Work order

### Metadata creation rule (owner decision, branch 001)

`sf` generators where they run non-interactively (apex class/trigger); layouts by hand,
validated by deploy. Edit the existing `LibraryManager`. `Book_Author__c` does not exist in
`force-app/` today; if you find an equivalent, stop and ask.

### 1. Object and fields — who creates them

Read the line `sf-admin verdict (task 01): …` in `.claude/status.md` → Key decisions.

- `yes` → invoke the Agent tool with `subagent_type: sf-admin` and **exactly** the
  assignment below (verbatim). When it returns, read every file and compare it with the
  assignment element by element; list every difference at Gate B. If something is wrong or
  missing, STOP and report to the owner — do not fix it yourself.
- `no` → the main agent writes exactly the same files by hand.
- Line missing or any other value → STOP and ask the owner.

> Create the custom object `Book_Author__c` and its three custom fields in
> `force-app/main/default/objects/Book_Author__c/`. Nothing else: no validation rules, no
> global value set, no other objects, no layouts, tabs or permission sets.
>
> 1. `objects/Book_Author__c/Book_Author__c.object-meta.xml`: same elements and values as
>    `force-app/main/default/objects/Author__c/Author__c.object-meta.xml`, except `label`
>    «Libro-Autor», `pluralLabel` «Libro-Autores», `startsWith` Consonant,
>    `sharingModel` ControlledByParent, and `nameField`: `label` «Número», `type`
>    AutoNumber, `displayFormat` `LA-{0000}`. Do NOT add `gender`. If you believe another
>    element must change for a master-detail child, do not change it: report it.
> 2. `fields/Book__c.field-meta.xml`: `label` «Libro», `type` MasterDetail, `referenceTo`
>    `Book__c`, `relationshipName` `Book_Authors`, `relationshipLabel` «Autores»,
>    `relationshipOrder` 0, `reparentableMasterDetail` false, `writeRequiresMasterRead`
>    false, `trackTrending` false.
> 3. `fields/Author__c.field-meta.xml`: `label` «Autor», `type` Lookup, `referenceTo`
>    `Author__c`, `relationshipName` `Book_Authors`, `relationshipLabel` «Libros»,
>    `required` true, `deleteConstraint` Restrict, `trackTrending` false.
> 4. `fields/Role__c.field-meta.xml`: `label` «Rol», `type` Picklist, `required` true,
>    `trackTrending` false, `valueSet` with `restricted` true and a `valueSetDefinition`
>    (`sorted` false) holding exactly these values in this order: `Author` label «Autor»
>    `default` true; `Illustrator` label «Ilustrador» `default` false;
>    `AuthorAndIllustrator` label «Autor e Ilustrador» `default` false.
>
> Use the XML element order of the existing files in `force-app/main/default/objects/`.
> Report the files you created.

The auto number starts at 1 (the platform default for a new auto-number Name; nothing to
set). Tests check the format (`LA-` + 4 digits), not the exact number.

### 2. `BookAuthorHandler` and `BookAuthorTrigger` (TDD: test first)

`sf apex generate class --name BookAuthorHandler --output-dir force-app/main/default/classes`:
`public with sharing class BookAuthorHandler` with exactly one public static method:

```apex
public static void enforceOneLinkPerAuthorAndBook(
  List<Book_Author__c> newRecords,   // Trigger.new (before insert / before update)
  Map<Id, Book_Author__c> oldMap     // Trigger.oldMap (null on insert)
)
```

1. A record is **checked** if `Book__c` and `Author__c` are both non-null and it is an
   insert (`oldMap == null`) or its `Author__c` differs from the old record's. Records with
   a null `Book__c` or `Author__c` are skipped (the platform's required check rejects them).
2. Pair key = `String.valueOf(Book__c)` + `|` + `String.valueOf(Author__c)` (18-char Ids).
3. Within the batch: the first checked record with a key wins; each later one gets
   `addError` on `Book_Author__c.Author__c` with «Este autor ya está en este libro.».
4. Against the database: **one** query with user-mode access
   `SELECT Book__c, Author__c FROM Book_Author__c WHERE Book__c IN :bookIds AND Author__c IN :authorIds AND Id NOT IN :checkedIds`
   (ids of the checked records that already have an Id); every checked record whose key
   matches a returned row gets the same `addError`. No query when nothing is checked. No
   SOQL/DML in loops.

`sf apex generate trigger --name BookAuthorTrigger --sobject Book_Author__c --event "before insert,before update" --output-dir force-app/main/default/triggers`.
Body: one call
`BookAuthorHandler.enforceOneLinkPerAuthorAndBook(Trigger.new, Trigger.oldMap);`.

### 3. `AuthorTrigger`: add `before delete`

Add `before delete` to `force-app/main/default/triggers/AuthorTrigger.trigger`. On delete
call
`LocationHandler.blockDeleteWithChildren(Trigger.old, Book_Author__c.SObjectType, Book_Author__c.Author__c, 'No se puede borrar este autor porque participa en algún libro. Quítalo de esos libros antes de borrarlo.');`;
on insert/update keep the existing `RecordNameUniqueness.enforce(...)` call unchanged (same
`if (Trigger.isDelete) … else …` shape as `HouseTrigger`). Do NOT change `LocationHandler`.

### 4. Tests (written first, red → green)

`@IsTest private with sharing`, conventions of `HouseTriggerTest` (`Database.SaveResult` /
`Database.DeleteResult`; on rejection assert exactly one error and the exact message; for
the duplicate also that the error fields contain `Author__c`; `COUNT()` with `LIMIT 1000`).

`BookAuthorTriggerTest` (`sf apex generate class --name BookAuthorTriggerTest --output-dir force-app/main/default/classes`):

- `nameIsAutoNumber`: an inserted link has `Name` matching `LA-\d{4}`.
- `roleDefaultsToAuthor`: a link inserted without `Role__c` is stored with `Author`.
- `invalidRoleIsRejected`: `Role__c = 'Editor'` → not saved (no message assertion).
- `clearingRoleIsRejected`: update `Role__c = null` → not saved; still `Author`.
- `roleCanChange`: update `Author` → `AuthorAndIllustrator` saves.
- `twoAuthorsWithRolesInOneBook`: book B, author A1 as `Author`, A2 as `Illustrator` → both
  saved; querying `Book_Authors` from B returns both with their roles, and from each author
  returns B.
- `sameAuthorTwiceInSameBookIsRejected`: A in B (`Author`) → A in B again with
  `Illustrator` rejected with exactly «Este autor ya está en este libro.» on `Author__c`.
- `sameAuthorInDifferentBooksIsAllowed`: A in B1 and A in B2 → both saved.
- `changingAuthorToOneAlreadyInBookIsRejected`: A1 and A2 in B; change the A2 link's author
  to A1 → rejected with the message; still A2.
- `changingAuthorToNewOneSucceeds`: A1 in B; change to A3 → saved.
- `changingOnlyRoleDoesNotRecheck`: A in B; change role only → saved.
- `bookCannotBeChanged`: link in B1; update `Book__c` to B2 → not saved (no message
  assertion); still B1.
- `missingAuthorIsRejected`: link without `Author__c` → not saved.
- `deletingBookDeletesLinksNotAuthors`: B with links to A1 and A2; delete B → 0 links left
  for B, A1 and A2 still exist.
- `bulkDistinctPairsSave`: 200 authors, one book, 200 links → 200 saved.
- `bulkRejectsLaterDuplicateOnly`: 200 links, distinct authors except index 199 repeats
  index 0's author in the same book → index 0 saved, index 199 rejected with the message,
  199 stored.

`AuthorTriggerTest` (add; keep the methods from task 01):

- `deleteAuthorInSomeBookIsBlocked`: author with one link → delete fails with exactly one
  error whose message is exactly «No se puede borrar este autor porque participa en algún
  libro. Quítalo de esos libros antes de borrarlo.»; author and link still exist.
- `deleteAuthorWithoutBooksSucceeds`.
- `deleteSucceedsAfterRemovingLinks`: delete the link, then the author → succeeds.
- `bulkDeleteBlocksOnlyAuthorsInBooks`: 200 authors, a link in each even index; one delete
  with `allOrNone` false → every even index fails with exactly the Spanish message, every
  odd index is deleted (100 remain).

**If any delete test shows the platform's Restrict message instead of (or besides) the
Spanish one, STOP and report it to the owner. Do not change `deleteConstraint` or work
around it.**

### 5. Layouts

- `layouts/Book_Author__c-Book Author Layout.layout-meta.xml`: same
  structure as `Author__c-Author Layout.layout-meta.xml`, section «Información» with, in
  order: `Name` (`Readonly`), `Book__c` (`Required`), `Author__c` (`Required`), `Role__c`
  (`Required`). No related lists.
- `layouts/Book__c-Book Layout.layout-meta.xml`: add `relatedLists` with
  `<fields>Author__c</fields>`, `<fields>Role__c</fields>` and
  `<relatedList>Book_Author__c.Book__c</relatedList>`. No `excludeButtons`.
- `layouts/Author__c-Author Layout.layout-meta.xml`: add `relatedLists` with
  `<fields>Book__c</fields>`, `<fields>Role__c</fields>` and
  `<relatedList>Book_Author__c.Author__c</relatedList>`. No `excludeButtons`.

### 6. Permission set `LibraryManager`

- `objectPermissions` `Book_Author__c`: allowRead, allowCreate, allowEdit, allowDelete
  `true`; viewAllRecords, modifyAllRecords `false`.
- **No** `fieldPermissions` for `Book_Author__c.Book__c`, `Book_Author__c.Author__c`,
  `Book_Author__c.Role__c` (required fields). If the deploy behaves differently, stop and
  report.
- No `tabSettings` (no tab). Alphabetical inside the group; do not touch existing entries.

### 7. Deploy

`sf project deploy start --source-dir force-app --target-org biblioteca` (owner approves).

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] Metadata created by sf-admin or by the main agent exactly as the `sf-admin verdict`
      line says; sf-admin's report (if used) and every difference listed at Gate B.
- [ ] Name is an auto number `LA-####`; Rol defaults to `Author`, rejects `Editor` and
      rejects being cleared; the role can be changed.
- [ ] Given A in B, when A is added to B again (any role) or another link of B is changed
      to A, then it is rejected with exactly one error «Este autor ya está en este libro.»
      on `Author__c`; A in another book, a new author or a role-only change save.
- [ ] The book of a link cannot be changed; a link without author is not saved.
- [ ] Deleting a book deletes its links and leaves its authors.
- [ ] Given an author in some book, when it is deleted (single and bulk 200), then it fails
      with exactly one error whose message is exactly «No se puede borrar este autor porque
      participa en algún libro. Quítalo de esos libros antes de borrarlo.»; authors in no
      book are deleted. (This is the check that the Spanish text, not the Restrict
      message, reaches the user via API.)
- [ ] Bulk: 200 distinct pairs save; a repeated pair in one load → first saved, later
      rejected.
- [ ] `AuthorTriggerTest` methods from task 01 still pass; `RecordNameUniqueness` and
      `LocationHandler` unchanged (`git diff` empty for both).
- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-tests.sh` green (Apex tests in the org, ≥ 90 % per class; Jest if LWC).
- [ ] Deployed to `biblioteca` with no errors.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

**Owner verification (only if the behaviour can only be seen in the org or is configured by clicks):**

- [ ] On a Libro, the related list «Autores» shows columns Autor and Rol (no Número) and a
      «New» button; creating from it comes with the book pre-filled and Rol «Autor».
- [ ] A book with two authors, one as Autor and the other as Ilustrador, shows both with
      their role in «Autores»; each author shows that book with the role in «Libros»
      (columns Libro and Rol, «New» pre-fills the author).
- [ ] The Libro-Autor page shows Número (read-only), Libro, Autor, Rol; Libro cannot be
      changed on edit.
- [ ] Adding the same author twice to a book in the UI shows «Este autor ya está en este
      libro.» on Autor.
- [ ] Deleting an author that is in some book in the UI shows the Spanish message, not the
      platform's; an author in no book deletes.
- [ ] There is no Libro-Autor tab; `LibraryManager` gives access as specified.

<!-- If the owner-verification list is non-empty: after Gate B, set status.md to
     `On review` and STOP. Do NOT tick this task or advance the pointer until the owner
     confirms. "No, more X" reopens THIS task — never a new one. -->

## Out of scope for this task

- Assigning «VV.AA.» to books; any protection of «VV.AA.».
- A tab for Libro-Autor, a custom app, LWC.
- Any change to `RecordNameUniqueness`, `LocationHandler`, `Tag`, `ReadingStatus` or the
  location/catalog objects.
- `docs/behaviour/` (task 05).
