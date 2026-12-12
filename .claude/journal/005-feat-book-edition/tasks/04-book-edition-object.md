# Task 04 — Libro-Edición (`Book_Edition__c`): N:M link, one book once per edition, related lists, access

Branch: feat/book-edition
Depends on: 02 (`Edition__c`, `Edition__c-Edition Layout`, `LibraryManager` entries)
Next: 05
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

Deliver `Book_Edition__c` («Libro-Edición») end to end: object and fields, a
system-maintained `Unique_Key__c` and the rule «a book only once in each edition»
(`BookEditionTrigger` + `BookEditionHandler`, tests first), cascade delete with the edition,
its layout, the «Libros» list on Edición, the «Ediciones» list on Libro and `LibraryManager`
access.

## Context (spec slice)

- Goal of the feature: an anthology is an edition with several books and a book can have
  several editions; both sides are seen from their record.
- Existing: `Book__c` («Libro», Name «Título», required and trimmed by `BookTrigger`;
  `Reading_Status__c` required with default `Pending`; a book with `Saga__c` needs
  `Saga_Number__c`), layout `Book__c-Book Layout` (sections «Información», «Saga y
  universo»; related list `Book_Author__c.Book__c`). `Edition__c` (task 02: Name required,
  `Pages__c` required integer > 0, `Edition_Type__c` required, e.g. `Pocket`), layout
  `Edition__c-Edition Layout` (no related lists yet). `Book_Author__c` is the model to
  follow (`objects/Book_Author__c/`, layout `Book_Author__c-Book Author Layout`).
- `Book_Edition__c`: label «Libro-Edición», plural «Libro-Ediciones». Sharing controlled by
  parent. No tab.

| Field (label) | API name        | Type / rules                                                                                                                                                                                                                                                                                                |
| ------------- | --------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Número        | `Name`          | Auto number, format `LE-{0000}`, label «Número». First link of the org is `LE-0001` (starting number 1 **set explicitly**: in `Book_Author__c` it was not and started at `LA-0000`). Set by the system; never typed. In test context Salesforce numbers differently: tests accept `LE-` + 4 or more digits. |
| Edición       | `Edition__c`    | Master-detail to `Edition__c`, no reparenting. Relationship `Book_Editions`, related list «Libros» on the edition. Deleting an edition deletes its links; books do not change.                                                                                                                              |
| Libro         | `Book__c`       | Lookup to `Book__c`, required, delete constraint Restrict. Relationship `Book_Editions`, related list «Ediciones» on the book. The book of a link can be changed. (The Spanish delete message for books comes in task 05.)                                                                                  |
| Clave única   | `Unique_Key__c` | Same as `Room__c.Unique_Key__c`: label «Clave única», Text(100), Unique, case-sensitive. Filled by the system on every save with edition Id, `                                                                                                                                                              | `, book Id; any value typed by hand or API is overwritten. |

### No duplicate links (owner-imposed pattern: `Room__c`, `Bookcase__c`, `Shelf__c`)

- The same book cannot be twice in the same edition. The same book in different editions is
  allowed.
- `Unique_Key__c` marked Unique, filled by a before insert/update trigger (one trigger +
  handler). Key: master-detail parent Id, `|`, other side's Id (edition|book), 18-char Ids.
  Recomputed if the book changes.
- On creating a link or changing its book, if another link of the same edition already has
  that book (in the org or in the same batch), not saved and «Este libro ya está en esta
  edición.» on the Libro field (`FIELD_CUSTOM_VALIDATION_EXCEPTION`). In one load with the
  same edition–book pair twice, the first is saved and the next rejected. The Unique flag is
  only a safety net (`DUPLICATE_VALUE`).

### Layouts, permissions (owner decision)

- Libro-Edición layout: section «Información» with Número (read-only), Edición (required),
  Libro (required).
- Edición layout: related list «Libros» (`Book_Edition__c` by `Edition__c`) with column
  Libro.
- Libro layout (existing): add related list «Ediciones» (`Book_Edition__c` by `Book__c`)
  with column Edición. The rest does not change.
- No layout shows `Unique_Key__c`.
- `LibraryManager`: create, read, edit, delete on `Book_Edition__c`;
  `Book_Edition__c.Unique_Key__c` read-only. Required fields (`Edition__c`, `Book__c`) carry
  no field permission. No tab.

### Project rules that apply

- Apex names approved by the owner: trigger `BookEditionTrigger`, class
  `BookEditionHandler`, tests in `BookEditionTriggerTest`. No other classes without asking.
- No `gender` (org `en_US`). Messages custom, Spanish. Apex `with sharing`, queries with
  `WHERE` and `WITH USER_MODE`, no SOQL/DML in loops. Tests in bulk (200), ≥ 90 % per class,
  red → green. Only `test-writer` writes tests.
- `sf-admin verdict (task 01): yes` in `status.md` → sf-admin writes object and fields.

## Work order

`Book_Edition__c` does not exist in `force-app/` today. If you find an equivalent, STOP and
ask.

### 1. Object and fields — sf-admin

Read the line `sf-admin verdict (task 01): …` in `.claude/status.md`. `yes` → invoke the
Agent tool with `subagent_type: sf-admin` and exactly the assignment below (verbatim). Any
other value or missing → STOP and ask. Compare every file with the assignment element by
element and list differences at Gate B; if wrong or missing, STOP and report.

> Create the custom object `Book_Edition__c` and its three custom fields in
> `force-app/main/default/objects/Book_Edition__c/`. Nothing else: no validation rules, no
> other objects, layouts, tabs or permission sets.
>
> 1. `Book_Edition__c.object-meta.xml`: same elements and values as
>    `force-app/main/default/objects/Book_Author__c/Book_Author__c.object-meta.xml`, except
>    `label` «Libro-Edición», `pluralLabel` «Libro-Ediciones», and `nameField`:
>    `displayFormat` `LE-{0000}`, `label` «Número», `startingNumber` 1 (placed after
>    `label`, before `type`), `type` AutoNumber. Do NOT add `gender`.
> 2. `fields/Edition__c.field-meta.xml`: `label` «Edición», `type` MasterDetail,
>    `referenceTo` `Edition__c`, `relationshipName` `Book_Editions`, `relationshipLabel`
>    «Libros», `relationshipOrder` 0, `reparentableMasterDetail` false,
>    `writeRequiresMasterRead` false, `trackTrending` false (same shape as
>    `objects/Book_Author__c/fields/Book__c.field-meta.xml`).
> 3. `fields/Book__c.field-meta.xml`: `label` «Libro», `type` Lookup, `referenceTo`
>    `Book__c`, `relationshipName` `Book_Editions`, `relationshipLabel` «Ediciones»,
>    `required` true, `deleteConstraint` Restrict, `trackTrending` false (same shape as
>    `objects/Book_Author__c/fields/Author__c.field-meta.xml`).
> 4. `fields/Unique_Key__c.field-meta.xml`: identical to
>    `objects/Room__c/fields/Unique_Key__c.field-meta.xml` (label «Clave única», Text,
>    length 100, unique true, caseSensitive true, externalId false, required false,
>    trackTrending false).
>
> Use the XML element order of the existing files. Report the files you created.

If the deploy rejects `startingNumber`, STOP and report the exact error (do not remove it).

### 2. Permission set `LibraryManager` (before the tests)

Why here (re-planning, 2026-12-12): in task 02, tests run with only the object metadata
failed with `CANNOT_INSERT_UPDATE_ACTIVATE_ENTITY` «fields being inaccessible» on the new
optional fields. The hypothesis, still unconfirmed, is that the fields had no field
permission yet. So the access goes in before the red.

- `objectPermissions` `Book_Edition__c`: allowCreate, allowDelete, allowEdit, allowRead
  `true`; modifyAllRecords, viewAllRecords `false`.
- `fieldPermissions` `Book_Edition__c.Unique_Key__c`: editable `false`, readable `true`.
  None for `Edition__c` or `Book__c` (required fields). No `tabSettings`.
- Alphabetical inside each group; do not touch existing entries.

### 3. Tests first — `test-writer`

No stub needed (DML only). Invoke `@agent-test-writer` (Agent tool,
`subagent_type: test-writer`) with this task file path. It creates `BookEditionTriggerTest`
(+ `-meta.xml`) and returns the red. STOP and report (do not fix, do not ask `test-writer`
to change the tests, do not change field permissions) if: it stops; the red is missing;
any failure is not an assertion failure, for example `fields being inaccessible` (in
particular in `manualUniqueKeyIsOverwritten`, which writes `Unique_Key__c` while
`LibraryManager` grants it read-only); or any test of another class fails.

Contract (conventions of the existing `BookAuthorTriggerTest`: `Database.SaveResult` with
`allOrNone` false; on rejection exactly one error, `FIELD_CUSTOM_VALIDATION_EXCEPTION`,
fields contain `Book__c`, exact message; re-query stored values). A book needs only `Name`
(no saga). An edition needs `Name`, `Pages__c` (e.g. 300), `Edition_Type__c` (e.g.
`Pocket`).

- `nameIsAutoNumber`: an inserted link has `Name` matching `LE-\d{4,}`.
- `anthologyWithTwoBooks`: edition E with books B1 and B2 → both saved; `Book_Editions`
  from E returns B1 and B2; `Book_Editions` from each book returns E.
- `sameBookInDifferentEditionsIsAllowed`: B in E1 and B in E2 → both saved.
- `sameBookTwiceInEditionIsRejected`: B in E; B in E again → rejected with «Este libro ya
  está en esta edición.» on `Book__c` (not `DUPLICATE_VALUE`).
- `changingBookToOneAlreadyInEditionIsRejected`: B1 and B2 in E; change the B2 link's book
  to B1 → rejected with the message; still B2.
- `changingBookToNewOneSucceeds`: B1 in E; change to B3 → saved; key now E|B3.
- `editionCannotBeChanged`: link in E1; update `Edition__c` to E2 → not saved (no message
  assertion); still E1.
- `missingBookIsRejected`: link without `Book__c` → not saved.
- `uniqueKeyIsEditionPipeBook`: stored `Unique_Key__c` = 18-char edition Id + `|` + 18-char
  book Id.
- `manualUniqueKeyIsOverwritten`: insert with `Unique_Key__c = 'manual'` → stored key is
  the computed one; then update only `Unique_Key__c = 'otro'` → stored key is still the
  computed one.
- `deletingEditionDeletesLinksNotBooks`: E with links to B1 and B2; delete E → 0 links left
  for E; B1 and B2 still exist.
- `bulkDistinctPairsSave`: 200 books, one edition, 200 links → 200 saved.
- `bulkRejectsLaterDuplicateOnly`: 200 links in one edition, distinct books except index
  199 repeats index 0's book → index 0 saved, index 199 rejected with the message, 199
  stored.

**Expected to pass already at red** (platform behaviour from steps 1–2): `nameIsAutoNumber`,
`anthologyWithTwoBooks`, `sameBookInDifferentEditionsIsAllowed`,
`editionCannotBeChanged`, `missingBookIsRejected`, `deletingEditionDeletesLinksNotBooks`,
`bulkDistinctPairsSave`. Every other new test must be red on assertions; otherwise STOP.

### 4. `BookEditionHandler` and `BookEditionTrigger`

`sf apex generate class --name BookEditionHandler --output-dir force-app/main/default/classes`:
`public with sharing class BookEditionHandler` with exactly one public static method:

```apex
public static void enforceOneLinkPerBookAndEdition(
  List<Book_Edition__c> newRecords,   // Trigger.new (before insert / before update)
  Map<Id, Book_Edition__c> oldMap     // Trigger.oldMap (null on insert)
)
```

1. For **every** record: if `Edition__c` and `Book__c` are both non-null,
   `Unique_Key__c = String.valueOf(Edition__c) + '|' + String.valueOf(Book__c)`; otherwise
   `Unique_Key__c = null`. Always overwrite.
2. A record is **checked** if its key is non-null and it is an insert (`oldMap == null`) or
   its `Book__c` differs from the old record's.
3. Batch: the first checked record with a key wins; each later one gets `addError` on
   `Book_Edition__c.Book__c` «Este libro ya está en esta edición.».
4. Database: one query
   `SELECT Unique_Key__c FROM Book_Edition__c WHERE Unique_Key__c IN :keys AND Id NOT IN :checkedIds WITH USER_MODE`
   (`checkedIds` = Ids of checked records that have one); each winner whose key is returned
   gets the same `addError`. No query when nothing is checked.

`sf apex generate trigger --name BookEditionTrigger --sobject Book_Edition__c --event "before insert,before update" --output-dir force-app/main/default/triggers`.
Body: one call
`BookEditionHandler.enforceOneLinkPerBookAndEdition(Trigger.new, Trigger.oldMap);`.

### 5. Layouts

- `force-app/main/default/layouts/Book_Edition__c-Book Edition Layout.layout-meta.xml`:
  same structure as `Book_Author__c-Book Author Layout.layout-meta.xml`, section
  «Información» with, in order: `Name` Readonly, `Edition__c` Required, `Book__c` Required.
  No related lists.
- `Edition__c-Edition Layout.layout-meta.xml`: add after `layoutSections` one
  `relatedLists` with `<fields>Book__c</fields>` and
  `<relatedList>Book_Edition__c.Edition__c</relatedList>`.
- `Book__c-Book Layout.layout-meta.xml`: add a second `relatedLists`, right after the
  existing `Book_Author__c.Book__c` one (unchanged), with `<fields>Edition__c</fields>` and
  `<relatedList>Book_Edition__c.Book__c</relatedList>`.
- No `excludeButtons`, `sortField` or `sortOrder`. Nothing else changes.

### 6. Deploy

`sf project deploy start --source-dir force-app --target-org biblioteca` (owner approves).

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] sf-admin assignment delivered exactly; differences listed at Gate B.
- [ ] Name is `LE-` + ≥ 4 digits; `startingNumber` 1 deployed.
- [ ] An edition with two books is seen from both sides; the same book in two editions
      saves.
- [ ] Given B in E, when B is added to E again or another link of E is changed to B (single
      or later in a 200 batch), then it is rejected with exactly one error «Este libro ya
      está en esta edición.» on `Book__c` (`FIELD_CUSTOM_VALIDATION_EXCEPTION`).
- [ ] `Unique_Key__c` = edition Id|book Id on every save, manual values overwritten,
      recomputed when the book changes.
- [ ] The edition of a link cannot be changed; a link without book is not saved; deleting
      an edition deletes its links and not the books.
- [ ] Permission set and layout diffs match steps 2 and 5.
- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-tests.sh` green (Apex tests in the org, ≥ 90 % per class; Jest if LWC).
- [ ] Deployed to `biblioteca` with no errors.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

**Owner verification (only if the behaviour can only be seen in the org or is configured by clicks):**

Give the owner this script at Gate B (hard-reload first: Cmd + Shift + R). The agent does
not create these records. Books without saga; if a book already exists, reuse it.

- [ ] Create books «La Comunidad del Anillo» and «Las Dos Torres». Create the edición «El
      Señor de los Anillos», ISBN `9788445077528`, Páginas 1392, Tipo «Tapa Dura».
- [ ] On that edición, related list «Libros» → New: Libro «La Comunidad del Anillo» →
      saves with Número `LE-0001` (first link of the org); add «Las Dos Torres» → saves.
      «Libros» shows both books (column Libro).
- [ ] Open «La Comunidad del Anillo»: related list «Ediciones» (below «Autores») shows «El
      Señor de los Anillos» (column Edición).
- [ ] Add «La Comunidad del Anillo» again to «El Señor de los Anillos» → «Este libro ya
      está en esta edición.» on Libro.
- [ ] Create the edición «La Comunidad del Anillo», no ISBN, Páginas 576, Tipo «Bolsillo»,
      and link the book «La Comunidad del Anillo» → saves (same book, another edition).
- [ ] The Libro-Edición page shows Número (read-only), Edición, Libro, no Clave única;
      Edición cannot be changed on edit, Libro can.
- [ ] Delete the edición «La Comunidad del Anillo» (Bolsillo) → its link disappears; the
      book still exists and its «Ediciones» list shows only «El Señor de los Anillos».
- [ ] There is no Libro-Edición tab.

<!-- If the owner-verification list is non-empty: after Gate B, set status.md to
     `On review` and STOP. Do NOT tick this task or advance the pointer until the owner
     confirms. "No, more X" reopens THIS task — never a new one. -->

## Out of scope for this task

- The Spanish message when deleting a book with editions (task 05): until then, deleting
  such a book fails with the platform's Restrict error.
- `Book_Author__c` and its key (task 06).
- Any change to `Edition__c` fields or rules, `BookTrigger`, `BookHandler`.
- Behaviour on restore from the recycle bin (documented in task 07).
- `docs/behaviour/` (task 07).
