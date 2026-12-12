# Task 06 — `Book_Author__c.Unique_Key__c`: system-maintained key and backfill of existing links

Branch: feat/book-edition
Depends on: none
Next: 07
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

Add the field `Book_Author__c.Unique_Key__c` («Clave única», Unique), have the existing
`BookAuthorHandler` fill it on every save (tests first), and fill it on the Libro-Autor
records already in the org, without changing the visible behaviour.

## Context (spec slice)

- Existing `Book_Author__c` («Libro-Autor»): `Book__c` master-detail to `Book__c`
  (no reparenting), `Author__c` lookup to `Author__c` (required, Restrict), `Role__c`
  picklist (required, default `Author`). Name auto number `LA-{0000}`.
- Existing `BookAuthorTrigger` (before insert, before update) →
  `BookAuthorHandler.enforceOneLinkPerAuthorAndBook(Trigger.new, Trigger.oldMap)`. Today the
  handler: a record is **checked** if `Book__c` and `Author__c` are non-null and it is an
  insert or its `Author__c` changed; pair key = `String.valueOf(Book__c) + '|' +
String.valueOf(Author__c)`; within the batch the first checked record wins, later ones get
  `addError` on `Author__c` «Este autor ya está en este libro.»; then one user-mode query
  `SELECT Book__c, Author__c FROM Book_Author__c WHERE Book__c IN :bookIds AND Author__c IN :authorIds AND Id NOT IN :checkedIds`
  and the same error on matches. There is no key field today.
- Spec (owner decision): the pattern of `Room__c` / `Bookcase__c` / `Shelf__c` — a Unique
  text field `Unique_Key__c` filled by the before insert/update trigger. **Extend** the
  existing `BookAuthorTrigger` / `BookAuthorHandler`; no new classes. Key: master-detail
  parent Id, `|`, other side's Id (book|author). Recomputed if the author changes. Any value
  typed by hand or via API is overwritten with the computed key. The message stays «Este
  autor ya está en este libro.» on Autor. The Unique flag is only a safety net
  (`DUPLICATE_VALUE`).
- Visible behaviour does **not** change: message, field, first-in-batch wins, changing only
  the role does not re-check.
- Existing links in the org (no key) are filled with their key by a one-off update, so a
  duplicate of an old link is also caught by the Unique flag. The command is announced and
  approved by the owner. If any book–author pair is already duplicated in the org (it should
  not be: the current handler prevents it), the executor STOPS and tells the owner; it
  deletes or changes nothing on its own.
- `LibraryManager`: `Book_Author__c.Unique_Key__c` read-only. No layout shows it.

### Plan decision (owner-approved in Phase 2)

The duplicate check against the database keeps the existing pair query (by `Book__c` and
`Author__c`) unchanged instead of querying `Unique_Key__c`: it gives the same result and
keeps working for links saved before the backfill. Only the key computation is added.

### Project rules that apply

- Apex names: no new classes; tests go into the existing `BookAuthorTriggerTest`. Only
  `test-writer` writes tests. ≥ 90 % per class, red → green.
- `sf-admin verdict (task 01): yes` in `status.md` → sf-admin writes the field.
- Bulk DML on every record of an object: here the owner asks for it (backfill of all links
  without key). Per `.claude/rules/apex-safe-defaults.md`, end the Gate B reply with the
  `**⚠️ Warning:**` line naming the backfill script.

## Work order

### 1. Field — sf-admin

Read `sf-admin verdict (task 01): …` in `.claude/status.md`. `yes` → Agent tool,
`subagent_type: sf-admin`, exactly this assignment (verbatim); other value or missing →
STOP and ask. Compare the file with the assignment; differences at Gate B; wrong → STOP.

> Create `force-app/main/default/objects/Book_Author__c/fields/Unique_Key__c.field-meta.xml`,
> identical to `force-app/main/default/objects/Room__c/fields/Unique_Key__c.field-meta.xml`
> (label «Clave única», Text, length 100, unique true, caseSensitive true, externalId false,
> required false, trackTrending false). Nothing else. Report the file you created.

### 2. Permission set `LibraryManager` (before the tests)

Why here (re-planning, 2026-12-12; confirmed in task 02): tests run before a new optional
field had a field permission failed with `CANNOT_INSERT_UPDATE_ACTIVATE_ENTITY` «fields
being inaccessible». So the access goes in before the red.

`fieldPermissions` `Book_Author__c.Unique_Key__c`: editable `false`, readable `true`, in
alphabetical position. Do not touch other entries.

### 3. Tests first — `test-writer`

No stub needed. Invoke `@agent-test-writer` with this task file path. It adds methods to the
existing `BookAuthorTriggerTest` (keeps every existing method unchanged) and returns the
red. STOP and report (do not fix, do not ask `test-writer` to change the tests, do not
change field permissions) if: it stops; the red is missing; any failure is not an
assertion failure, for example `fields being inaccessible` (in particular in
`manualUniqueKeyIsOverwritten`, which writes `Unique_Key__c` while `LibraryManager` grants
it read-only).

- `uniqueKeyIsBookPipeAuthor`: stored `Unique_Key__c` = 18-char book Id + `|` + 18-char
  author Id.
- `manualUniqueKeyIsOverwritten`: insert with `Unique_Key__c = 'manual'` → stored key is the
  computed one; then update only `Unique_Key__c = 'otro'` → still the computed one.
- `uniqueKeyRecomputedWhenAuthorChanges`: A1 in B; change author to A2 → key B|A2.
- `bulkUniqueKeysAreSet`: 200 links (one book, 200 authors) → each stored key is book|its
  author.

How to write the updates (lesson from task 04): `Book_Author__c.Book__c` is a
master-detail without reparenting. Every update in these tests is built as
`new Book_Author__c(Id = …, <only the field being changed> = …)`, as the existing methods
do; never update a record that carries `Book__c` (it gives «fields being inaccessible» or
`SObjectException` «Field is not writeable», which is not a valid red).

Expected red (before the handler fills the key). Rule: without the new code, nothing
writes `Unique_Key__c`, so it stays `null` or keeps the typed value.

| Test                                   | At red            | Why                        |
| -------------------------------------- | ----------------- | -------------------------- |
| `uniqueKeyIsBookPipeAuthor`            | red, on assertion | stored key is `null`       |
| `manualUniqueKeyIsOverwritten`         | red, on assertion | stored key is `'manual'`   |
| `uniqueKeyRecomputedWhenAuthorChanges` | red, on assertion | stored key is `null`       |
| `bulkUniqueKeysAreSet`                 | red, on assertion | every stored key is `null` |

No test is expected to pass at red. Existing methods must stay green. Any other result →
STOP.

### 4. Implementation

In `force-app/main/default/classes/BookAuthorHandler.cls`, method
`enforceOneLinkPerAuthorAndBook` (name and signature unchanged): before anything else, for
**every** record of `newRecords`, set `Unique_Key__c` = `pairKey(record)` when `Book__c` and
`Author__c` are both non-null, otherwise `null` (always overwrite). Everything else in the
class stays exactly as it is (checked-record rule, batch check, pair query, message).
`BookAuthorTrigger` unchanged.

### 5. Deploy

`sf project deploy start --source-dir force-app --target-org biblioteca` (owner approves).

### 6. Backfill of existing links (after the deploy; announce each command, owner approves)

1. Duplicates check:
   `sf data query --query "SELECT Book__c, Author__c, COUNT(Id) total FROM Book_Author__c GROUP BY Book__c, Author__c HAVING COUNT(Id) > 1" --target-org biblioteca`
   → must return 0 rows. Any row → STOP and show it to the owner; change nothing.
2. Count links without key:
   `sf data query --query "SELECT COUNT() FROM Book_Author__c WHERE Unique_Key__c = null" --target-org biblioteca`
   → note N. N = 0 → skip to 5. N > 10000 → STOP and report.
3. Write `<scratchpad>/backfill-book-author-key.apex` (`<scratchpad>` = this session's
   scratchpad directory; not committed) with exactly:

   ```apex
   List<Book_Author__c> links = [
     SELECT Id FROM Book_Author__c WHERE Unique_Key__c = null WITH USER_MODE LIMIT 10000
   ];
   update as user links;
   System.debug(LoggingLevel.INFO, 'Libro-Autor actualizados: ' + links.size());
   ```

4. Run `sf apex run --file <scratchpad>/backfill-book-author-key.apex --target-org biblioteca`
   → must succeed and log N. A failure → STOP and report the full output.
5. Re-run the count of step 2 → 0. Then
   `sf data query --query "SELECT Name, Book__c, Author__c, Unique_Key__c FROM Book_Author__c WHERE Unique_Key__c != null ORDER BY Name LIMIT 10" --target-org biblioteca`
   → each `Unique_Key__c` equals `Book__c|Author__c` (18-char Ids).

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] sf-admin delivered the field exactly; differences listed at Gate B.
- [ ] On every insert/update, `Unique_Key__c` = book Id|author Id, manual values
      overwritten, recomputed when the author changes (single and 200).
- [ ] Existing `BookAuthorTriggerTest` methods still pass (message, field, first-in-batch,
      role-only change); the class diff only adds the key computation.
- [ ] Permission set diff shows only the new read-only entry.
- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-tests.sh` green (Apex tests in the org, ≥ 90 % per class; Jest if LWC).
- [ ] Deployed to `biblioteca` with no errors.
- [ ] Backfill: 0 duplicate pairs before; 0 links without key after; sample keys correct.
      Full output of each command pasted at Gate B.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

**Owner verification (only if the behaviour can only be seen in the org or is configured by clicks):**

Give the owner this script at Gate B (hard-reload first). The agent does not create records.

- [ ] Open a book that already had an author before this branch (any existing Libro-Autor).
      In «Autores» → New, choose that same author → «Este autor ya está en este libro.» on
      Autor.
- [ ] The Libro-Autor page and the «Autores» list do not show Clave única.

<!-- If the owner-verification list is non-empty: after Gate B, set status.md to
     `On review` and STOP. Do NOT tick this task or advance the pointer until the owner
     confirms. "No, more X" reopens THIS task — never a new one. -->

## Out of scope for this task

- Any other change to `Book_Author__c` (fields, role values, layout) or `BookAuthorTrigger`.
- Deleting or fixing duplicate links in the org (STOP instead).
- `Book_Edition__c` (task 04).
- `docs/behaviour/` (task 07).
