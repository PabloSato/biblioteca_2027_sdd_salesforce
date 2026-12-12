# Task 01 — Book saga, number in saga and own universe: fields, save rules and uniqueness

Branch: feat/book-saga-universe
Depends on: none
Next: 02
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

Add to `Book__c` the fields Saga, Nº en la saga, Universo and Clave única, enforce every
save rule between them (including the number unique inside its saga) in `BookTrigger` →
`BookHandler`, with tests first, and give `LibraryManager` access to the new fields.

## Context (spec slice)

- Goal of the feature: each book (`Book__c`) can belong to a saga, with its position in it,
  or, if it has no saga, to an own universe. Data stays consistent: number required and
  unique inside the saga, no own universe when there is a saga.
- Existing (do not change): `Saga__c` («Saga», has lookup `Universe__c`), `Universe__c`
  («Universo»). `Book__c` («Libro»): `BookTrigger` (before insert, before update) calls
  `BookHandler.trimAndRequireTitle(Trigger.new)` (title trimmed, blank → «El título es
  obligatorio.» on `Name`). That behaviour stays exactly as it is.
- Same pattern already used by `Room__c`, `Bookcase__c`, `Shelf__c`: a system-maintained
  `Unique_Key__c` (Text 100, Unique, case sensitive) filled by the before insert/update
  trigger, plus a check in Apex against the batch and the database so the user sees a custom
  message and never the platform's `DUPLICATE_VALUE`.

### New fields on `Book__c`

| Label         | API name         | Type                                     | Other                                                                                              |
| ------------- | ---------------- | ---------------------------------------- | -------------------------------------------------------------------------------------------------- |
| Saga          | `Saga__c`        | Lookup to `Saga__c`, optional            | Relationship `Books`, label «Libros». Delete constraint **Restrict**.                              |
| Nº en la saga | `Saga_Number__c` | Number(6,2): 4 integer digits, 2 decimal | Position in the saga; gaps and decimals allowed (1, 2, 2.5, 7).                                    |
| Universo      | `Universe__c`    | Lookup to `Universe__c`, optional        | Relationship `Books`, label «Libros». Delete constraint **Restrict**. Only for books without saga. |
| Clave única   | `Unique_Key__c`  | Text(100), Unique, case sensitive        | Maintained by the system. Identical definition to `Room__c.Unique_Key__c`.                         |

The Restrict delete constraint is only a safety net: the custom delete messages for saga
and universe arrive in task 03, not here.

### Save rules (create and edit, UI and API/data loads)

Each error goes on the field shown. If a book breaks several rules at once, **all** its
errors are shown together, not only the first.

> **Amended in Phase 3 (owner-approved, 2026-12-11):** Salesforce keeps only **one error
> per field** (the last `addError` on a field overwrites the earlier one). So: errors on
> **different** fields are still all shown together; on the **same** field only one is
> raised, the one the user must fix first:
>
> - Without saga, only «El número en la saga solo se puede indicar si el libro pertenece a
>   una saga.» — the negative rule applies only to books **with** saga.
> - A negative number is **not** checked for uniqueness (only «no puede ser negativo»).
>
> And: the platform does **not** round Nº en la saga to 2 decimals when saving from Apex
> (2.555 was stored as 2.555). The handler rounds it itself (HALF_UP, 2 decimals) before
> the rules and the key, so the stored number and the key always agree.

| Rule                                                                                        | Error field      | Exact message                                                                         |
| ------------------------------------------------------------------------------------------- | ---------------- | ------------------------------------------------------------------------------------- |
| With saga, Nº en la saga is required.                                                       | `Saga_Number__c` | «Si el libro pertenece a una saga, indica su número en la saga.»                      |
| Without saga, Nº en la saga must be empty.                                                  | `Saga_Number__c` | «El número en la saga solo se puede indicar si el libro pertenece a una saga.»        |
| With saga, the book cannot have an own universe, even if its saga has no universe.          | `Universe__c`    | «Un libro de una saga toma el universo de su saga: deja vacío el universo del libro.» |
| Nº en la saga cannot be negative (0 is allowed).                                            | `Saga_Number__c` | «El número en la saga no puede ser negativo.»                                         |
| Two books of the same saga cannot have the same Nº en la saga; in different sagas they can. | `Saga_Number__c` | «Ya existe un libro con ese número en esta saga.»                                     |

- Mechanism (approved by the owner): all rules are `addError` on the field in the
  `Book__c` handler (trigger before insert/update). No validation rules. Expected error in
  tests: `StatusCode.FIELD_CUSTOM_VALIDATION_EXCEPTION` on that field, with the exact
  message.
- Values of Nº en la saga: 0 and decimals are allowed (0, 0.5, 1, 2.5, 7). With more than 2
  decimals the handler rounds on save (2.555 → 2.56, HALF_UP) without a custom error, and
  the key uses the rounded value (amended: see the note above).
- Uniqueness: before saving, the handler computes `Unique_Key__c` and checks whether
  another book already has the same key, in the org or in the same batch. In one batch with
  two books of the same saga and the same number, the first is saved and the next rejected.
  **Never `DUPLICATE_VALUE`** in the normal flow: the Unique flag of `Unique_Key__c` is only
  a safety net (e.g. two simultaneous saves).
- `Unique_Key__c` format: 18-char Id of the saga, `|`, and Nº en la saga with a dot as
  decimal separator and always 2 decimals, whatever the user's language or locale
  (2.5 → `a0B5g00000AbCdEFGH|2.50`; 0 → `…|0.00`; 7 → `…|7.00`). Empty if the book has no
  saga. Recomputed on every save (create or edit), so any value written by hand or loaded
  by API is always overwritten; if the save fails, the book is not saved and the key does
  not change.

### Permissions (`LibraryManager`, «Gestor de Biblioteca»)

- `Book__c.Saga__c`, `Book__c.Saga_Number__c`, `Book__c.Universe__c`: read and edit.
- `Book__c.Unique_Key__c`: read only (like the `Unique_Key__c` of `Room__c`, `Bookcase__c`,
  `Shelf__c`).
- Object permissions of `Book__c`, `Saga__c`, `Universe__c` do not change.

### Project rules that apply

- Messages custom, in Spanish, non-technical. Apex `with sharing`; queries with `WHERE` and
  user mode; no SOQL/DML in loops. Tests in bulk (200), ≥ 90 % per class, red → green.
- Apex names (owner-approved): no new classes or triggers in this task. `BookHandler` gains
  one public method; tests go into the existing `BookTriggerTest`.

## Work order

### 1. Fields — created by `sf-admin`

The owner approved `sf-admin` for declarative metadata (status.md → Key decisions:
`sf-admin verdict (task 01): yes`). Invoke the Agent tool with `subagent_type: sf-admin`
and **exactly** the assignment below (verbatim). When it returns, read every file and
compare it with the assignment element by element; list every difference at Gate B. If
something is wrong or missing, STOP and report to the owner — do not fix it yourself.

> Create four custom fields on the existing object `Book__c` in
> `force-app/main/default/objects/Book__c/fields/`. Nothing else: do not modify the object
> file or any existing field; no validation rules, layouts, permission sets or other
> objects.
>
> 1. `Saga__c.field-meta.xml`: `label` «Saga», `type` Lookup, `referenceTo` `Saga__c`,
>    `relationshipName` `Books`, `relationshipLabel` «Libros», `required` false,
>    `deleteConstraint` Restrict, `trackTrending` false.
> 2. `Saga_Number__c.field-meta.xml`: `label` «Nº en la saga», `type` Number, `precision`
>    6, `scale` 2, `required` false, `unique` false, `externalId` false, `trackTrending`
>    false.
> 3. `Universe__c.field-meta.xml`: `label` «Universo», `type` Lookup, `referenceTo`
>    `Universe__c`, `relationshipName` `Books`, `relationshipLabel` «Libros», `required`
>    false, `deleteConstraint` Restrict, `trackTrending` false.
> 4. `Unique_Key__c.field-meta.xml`: identical content to
>    `force-app/main/default/objects/Room__c/fields/Unique_Key__c.field-meta.xml` (label
>    «Clave única», Text, length 100, `unique` true, `caseSensitive` true, `required`
>    false, `externalId` false, `trackTrending` false).
>
> Use the XML element order of the existing files in `force-app/main/default/objects/`
> (e.g. `Bookcase__c/fields/Room__c.field-meta.xml` for the lookups). Report the files you
> created.

### 2. Permission set `LibraryManager`

Edit `force-app/main/default/permissionsets/LibraryManager.permissionset-meta.xml`:

- `fieldPermissions` `Book__c.Saga__c`, `Book__c.Saga_Number__c`, `Book__c.Universe__c`:
  readable `true`, editable `true`.
- `fieldPermissions` `Book__c.Unique_Key__c`: readable `true`, editable `false`.
- Alphabetical inside the `fieldPermissions` group; do not touch existing entries or object
  permissions.

### 3. Deploy the metadata (so `test-writer` can compile)

`sf project deploy start --source-dir force-app --target-org biblioteca` (owner approves).

### 4. Tests first — `test-writer`

Invoke `@agent-test-writer` (Agent tool, `subagent_type: test-writer`) with this task file
path. It adds methods to the existing `force-app/main/default/classes/BookTriggerTest.cls`
(keeps every existing method unchanged) and returns the red. No stub is needed: tests work
through DML on `Book__c`. If it stops, or the red is missing or not on assertions, STOP and
report to the owner.

Contract for `test-writer` (conventions of the existing `BookTriggerTest`:
`Database.SaveResult` with `allOrNone` false; on rejection assert the exact number of
errors, each error's `StatusCode` (`FIELD_CUSTOM_VALIDATION_EXCEPTION`), exact message and
that its fields contain the field named; `COUNT()` with `LIMIT 1000`). Build sagas as
`new Saga__c(Name = …)` and universes as `new Universe__c(Name = …)` (names unique per
object). Methods, one per criterion:

- `sagaWithoutNumberIsRejected`: book with `Saga__c` and no `Saga_Number__c` → exactly one
  error «Si el libro pertenece a una saga, indica su número en la saga.» on
  `Saga_Number__c`; not saved.
- `numberWithoutSagaIsRejected`: book without saga and `Saga_Number__c = 1` → exactly one
  error «El número en la saga solo se puede indicar si el libro pertenece a una saga.» on
  `Saga_Number__c`.
- `sagaBookWithOwnUniverseIsRejected`: (a) saga that has a universe, book with that saga,
  number 1 and `Universe__c` set → exactly one error «Un libro de una saga toma el universo
  de su saga: deja vacío el universo del libro.» on `Universe__c`; (b) same with a saga
  **without** universe → same error.
- `negativeNumberIsRejected`: saga, number -1 → exactly one error «El número en la saga no
  puede ser negativo.» on `Saga_Number__c`.
- `zeroAndDecimalsAreAllowed`: four books in the same saga with numbers 0, 0.5, 2.5 and 7 →
  all saved.
- `bookWithoutSagaSaves`: a book with only an own universe and a book with neither saga,
  number nor universe → both saved, `Unique_Key__c` null in both.
- `severalBrokenRulesShowAllErrors`: (a) book with saga, no number and own universe →
  exactly two errors: «Si el libro pertenece a una saga, indica su número en la saga.» on
  `Saga_Number__c` and «Un libro de una saga toma el universo de su saga: deja vacío el
  universo del libro.» on `Universe__c`; (b) book without saga and number -1 → exactly
  **one** error on `Saga_Number__c`: «El número en la saga solo se puede indicar si el libro
  pertenece a una saga.» (amended: one error per field). Assert the set of messages, not
  their order.
- `negativeNumberIsNotCheckedForDuplicates` (added in amendment): in one batch, two books
  in saga S, both with number -1 → both rejected, each with exactly one error «El número en
  la saga no puede ser negativo.» on `Saga_Number__c` (`FIELD_CUSTOM_VALIDATION_EXCEPTION`);
  none stored.
- `uniqueKeyHasAgreedFormat`: in saga S, numbers 2.5, 0 and 7 → stored `Unique_Key__c` is
  exactly `String.valueOf(S.Id) + '|2.50'`, `… + '|0.00'`, `… + '|7.00'` (18-char Id).
- `uniqueKeyUsesRoundedNumber`: saga S, number 2.555 → stored `Saga_Number__c` is 2.56 and
  `Unique_Key__c` is `S.Id + '|2.56'`.
- `uniqueKeyIsAlwaysOverwritten`: (a) insert in saga S with number 1 and
  `Unique_Key__c = 'manual'` → stored `S.Id + '|1.00'`; (b) update that book setting
  `Unique_Key__c = 'otro'` and nothing else → stored `S.Id + '|1.00'`; (c) insert a book
  without saga with `Unique_Key__c = 'manual'` → stored null.
- `uniqueKeyFollowsChanges`: book in S1 with number 1; update number to 3 → key
  `S1.Id + '|3.00'`; update saga to S2 → key `S2.Id + '|3.00'`; update saga and number to
  null → saved, key null.
- `failedSaveKeepsKey`: book in S with number 1; update it with number 2 **and**
  `Universe__c` set → rejected; stored number still 1 and key still `S.Id + '|1.00'`.
- `sameNumberInSameSagaIsRejected`: book A in S with number 1; insert book B in S with
  number 1 → exactly one error «Ya existe un libro con ese número en esta saga.» on
  `Saga_Number__c` with `StatusCode.FIELD_CUSTOM_VALIDATION_EXCEPTION` (explicitly assert
  it is **not** `DUPLICATE_VALUE`); only A stored in S.
- `changingToTakenNumberIsRejected`: A (S, 1) and B (S, 2); update B's number to 1 →
  rejected with the same message and status code; B still 2.
- `sameNumberInDifferentSagasIsAllowed`: S1 number 1 and S2 number 1 → both saved.
- `editingBookWithoutChangingNumberSaves`: book in S with number 1; update only its `Name`
  → saved; key unchanged.
- `bulkDistinctNumbersSave`: 200 books in one saga with numbers 1…200 → 200 saved, each key
  `S.Id + '|N.00'`.
- `bulkRejectsLaterDuplicateOnly`: 200 books in one saga with numbers 1…200 except index
  199 repeats index 0's number → index 0 saved, index 199 rejected with exactly one error
  «Ya existe un libro con ese número en esta saga.» on `Saga_Number__c`
  (`FIELD_CUSTOM_VALIDATION_EXCEPTION`); 199 stored.
- `bulkRejectsOnlyBrokenRules`: 200 books; even indexes with saga S and no number, odd
  indexes with saga S and number = index → the 100 even ones rejected with the «indica su
  número» message, the 100 odd ones saved.

### 5. Implementation (until green)

In `force-app/main/default/classes/BookHandler.cls` add exactly one public static method
(private helpers allowed; `trimAndRequireTitle` unchanged):

```apex
public static void enforceSagaRules(
  List<Book__c> newRecords,   // Trigger.new (before insert / before update)
  Map<Id, Book__c> oldMap     // Trigger.oldMap (null on insert)
)
```

For each record, in this order (every rule is evaluated; one rule failing does not skip
the others):

0. (amended) `Saga_Number__c` not null → `Saga_Number__c = Saga_Number__c.setScale(2, System.RoundingMode.HALF_UP)`.
1. `Saga__c` not null and `Saga_Number__c` null → `addError` on `Book__c.Saga_Number__c`
   «Si el libro pertenece a una saga, indica su número en la saga.».
2. `Saga__c` null and `Saga_Number__c` not null → `addError` on `Saga_Number__c` «El número
   en la saga solo se puede indicar si el libro pertenece a una saga.».
3. `Saga__c` not null and `Universe__c` not null → `addError` on `Book__c.Universe__c` «Un
   libro de una saga toma el universo de su saga: deja vacío el universo del libro.».
4. (amended) `Saga__c` not null, `Saga_Number__c` not null and `< 0` → `addError` on `Saga_Number__c` «El número en la
   saga no puede ser negativo.».
5. Key: if `Saga__c` and `Saga_Number__c` are both not null →
   `String.valueOf(Saga__c) + '|' + Saga_Number__c.setScale(2, System.RoundingMode.HALF_UP).toPlainString()`;
   otherwise `null`. Always assign it to `Unique_Key__c` (overwrites whatever came in).
6. A record is **checked** for uniqueness if its key is not null, its `Saga_Number__c` is
   not negative (amended), and it is an insert (`oldMap == null`) or its key differs from
   the old record's `Unique_Key__c`. Apart from the negative number, checking does not
   depend on rules 1–4.
7. Within the batch: the first checked record with a key wins; each later one gets
   `addError` on `Saga_Number__c` «Ya existe un libro con ese número en esta saga.».
8. Against the database: **one** user-mode query
   `SELECT Unique_Key__c FROM Book__c WHERE Unique_Key__c IN :keys AND Id NOT IN :checkedIds WITH USER_MODE`
   (`keys` = keys of the batch winners; `checkedIds` = Ids of the checked records that
   already have one); every winner whose key matches a returned row gets the same
   `addError`. No query when nothing is checked. No SOQL/DML in loops.

`force-app/main/default/triggers/BookTrigger.trigger`: keep the events; body becomes, in
this order, `BookHandler.trimAndRequireTitle(Trigger.new);` and
`BookHandler.enforceSagaRules(Trigger.new, Trigger.oldMap);`.

**If a test shows the stored rounded number and the key disagree (e.g. stored 2.56, key
`…|2.55`), or a duplicate surfaces as `DUPLICATE_VALUE`, STOP and report to the owner.** Do
not change the tests.

### 6. Deploy

`sf project deploy start --source-dir force-app --target-org biblioteca` (owner approves).

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] Fields created by `sf-admin` exactly as assigned; its report and every difference
      listed at Gate B.
- [ ] Given a book with saga and no number / no saga and a number / saga and own universe
      (saga with or without universe) / a negative number, then it is rejected with
      exactly the message of that rule on its field (`FIELD_CUSTOM_VALIDATION_EXCEPTION`);
      0 and decimals save.
- [ ] Given a book breaking several rules, then all its errors are returned together (one
      per field — amended; see Save rules).
- [ ] `Unique_Key__c` is `<18-char saga Id>|<number with 2 decimals>`, null without saga,
      uses the rounded number, is overwritten on every save, and does not change when the
      save fails.
- [ ] Given two books of the same saga with the same number (insert or update), then the
      second is rejected with «Ya existe un libro con ese número en esta saga.» on
      `Saga_Number__c`, never `DUPLICATE_VALUE`; different numbers or different sagas save;
      editing a book without changing its number saves.
- [ ] Bulk (200): distinct numbers save; a repeated number → first saved, later rejected;
      only the books breaking a rule are rejected.
- [ ] Existing `BookTriggerTest` methods still pass; `trimAndRequireTitle` unchanged.
- [ ] `LibraryManager` has the four field permissions as specified (file diff shown).
- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-tests.sh` green (Apex tests in the org, ≥ 90 % per class; Jest if LWC).
- [ ] Deployed to `biblioteca` with no errors.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

**Owner verification (only if the behaviour can only be seen in the org or is configured by clicks):**

- None. The fields are not on the layout until task 02; everything here is proven by the
  Apex tests. The task closes at Gate B.

## Out of scope for this task

- `Effective_Universe__c`, the Libro layout, the `Is_Comic__c` label (task 02).
- Delete blocks on `Saga__c` / `Universe__c` and the «Libros» related lists (task 03).
- Any change to `Saga__c`, `Universe__c`, `LocationHandler`, `RecordNameUniqueness`.
- Checks on restore from the recycle bin (known limitation, documented in task 04).
- `docs/behaviour/` (task 04).
