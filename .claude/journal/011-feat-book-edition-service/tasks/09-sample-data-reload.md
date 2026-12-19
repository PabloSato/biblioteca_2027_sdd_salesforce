# Task 09 — Sample data with the new rules: files, load, clean check, reload

Branch: feat/book-edition-service
Depends on: 01–08 (all deployed; org sample data cleaned in task 01; VV.AA. has
`Code__c` = `VVAA` in the org)
Next: 10
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

Update `data/sample/` so the sample load works with the guards, check that
`scripts/sample-data.js load` and `clean` work with the new rules, and leave the org with
the sample data loaded. No Apex.

## Context (spec slice)

- The sample files that create books and editions carry the skip checkboxes `true`
  (`Skip_Author_Guard__c` on books, `Skip_Copy_Guard__c` on editions), and the sample
  `Book_Author__c` carry `Replace_Default_Author__c` `true`: every sample book ends with
  only its real authors, as today; a sample book without `Book_Author__c` in the files ends
  with VV.AA.
- Load and clean (`scripts/sample-data.js load` / `clean`) keep working with the new rules.
- Reload order (spec): (1) `clean` before deploying anything — done in task 01; (2) deploy
  — done; (3) `Code__c` = `VVAA` on VV.AA. — done in task 01; (4) `load` with the updated
  files — this task. At the end of the branch the org has the sample data loaded with the
  new rules.
- Acceptance (feature-level): the sample data was cleaned and loaded again with the new
  rules; each sample book has its real authors (or VV.AA. if it had none) and no skip
  checkbox or replacement flag is `true` (checked with queries).
- Accepted exception: an edition created with `Skip_Copy_Guard__c` whose copy fails stays
  without a copy; the load script stops and says so, and `clean` leaves the org clean.
- Rules now in the org: a book inserted with the flag gets VV.AA. (role `Author`); a
  `Book_Author__c` inserted with `Replace_Default_Author__c` removes VV.AA. from its book;
  deleting the last real author of a book adds VV.AA.; deleting the last copy of an
  edition deletes the edition and its `Book_Edition__c`.
- Today's files: `Book__c.json` 5 books (`BookRef1`–`BookRef5`), `Book_Author__c.json` 5
  links (one per book, all `Role__c` `Author`), `Edition__c.json` 3 editions
  (`EditionRef1`–`EditionRef3`), `Copy__c.json` 3 copies, `Book_Edition__c.json` 4 links.
  `sample-plan.json` loads, in order: House, Room, Bookcase, Shelf, Author, Universe, Saga,
  Book, Book_Author, Collection, Edition, Book_Edition, Copy, then the 7 list objects. The
  script imports one object per `sf data import tree --files` call, resolves `@Ref` values
  itself and records the Ids in the git-ignored `data/sample/loaded-ids.json`. `clean`
  deletes in reverse order, one record at a time, and first queries which Ids still exist
  (Ids already gone are counted as «ya no existían», not as errors).
- Expected with the new rules (analysis, not a promise): `load` works with only the JSON
  changes; `clean` deletes the copies (their editions and Libro-Edición go with them, then
  appear as «ya no existían»), the Libro-Autor (each book gets VV.AA. when its last real
  author goes; VV.AA. links are deleted with the books in cascade) and the rest. If the
  run shows otherwise: STOP and report; do NOT change `scripts/sample-data.js` without the
  owner's approval.
- Both commands take more than 2 minutes: run them in the background (`run_in_background`)
  and wait for the notification. Never kill them once launched.

## Work order

No Apex and no tests: no task for `test-writer`.

### 1. Files

- `data/sample/Book__c.json`: add `"Skip_Author_Guard__c": true` as the last field of each
  of the 5 records.
- `data/sample/Edition__c.json`: add `"Skip_Copy_Guard__c": true` as the last field of each
  of the 3 records.
- `data/sample/Book_Author__c.json`: add `"Replace_Default_Author__c": true` as the last
  field of each of the 5 records.
- Nothing else changes. `npm run prettier:verify` must pass.

### 2. Load (spec step 4)

`data/sample/loaded-ids.json` must not exist (task 01 removed it); if it exists, STOP.
Announce and, with the owner's approval, run in the background:
`node scripts/sample-data.js load`. It must end with «Datos de ejemplo cargados: N
registros.» Any failure: STOP and report the full output.

### 3. Check (queries, each announced, alone in its call)

1. `sf data query --query "SELECT COUNT() FROM Book__c WHERE Skip_Author_Guard__c = true" --target-org biblioteca` → 0.
2. `sf data query --query "SELECT COUNT() FROM Edition__c WHERE Skip_Copy_Guard__c = true" --target-org biblioteca` → 0.
3. `sf data query --query "SELECT COUNT() FROM Book_Author__c WHERE Replace_Default_Author__c = true" --target-org biblioteca` → 0.
4. `sf data query --query "SELECT Book__r.Name, Author__r.Name, Author__r.Code__c, Role__c FROM Book_Author__c WHERE Book__c IN (<the 5 sample book Ids from loaded-ids.json>)" --target-org biblioteca`
   → exactly the 5 links of `Book_Author__c.json` (each book with its real author, role
   `Author`), and no row with `Code__c` `VVAA`.
5. `sf data query --query "SELECT Edition__c, COUNT(Id) FROM Copy__c WHERE Edition__c IN (<the 3 sample edition Ids>) GROUP BY Edition__c" --target-org biblioteca`
   → 3 rows, each with at least 1 copy.

### 4. Clean check, then reload

1. With the owner's approval, run in the background `node scripts/sample-data.js clean`.
   It must end with «Datos de ejemplo borrados: …» and remove `loaded-ids.json`. Any
   failure: STOP and report.
2. Check no sample record is left: for each of `Book__c`, `Edition__c`, `Copy__c`,
   `Book_Author__c`, run `SELECT COUNT() FROM <object> WHERE Id IN (<that object's Ids
recorded before the clean>)` → 0 (keep a copy of `loaded-ids.json` in the scratchpad
   before cleaning, to have the Ids).
3. With the owner's approval, run `node scripts/sample-data.js load` again and repeat the
   five checks of § 3 with the new Ids.

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] The three JSON files changed exactly as § 1 says; Prettier passes;
      `scripts/sample-data.js` unchanged.
- [ ] First load succeeded; the five checks of § 3 pass (outputs pasted at Gate B).
- [ ] Clean succeeded with the new rules; no sample record left.
- [ ] Second load succeeded; the five checks pass again. The org ends with the sample data
      loaded.
- [ ] `scripts/gates/run-lint.sh` green.
- [ ] No Apex test changed: `scripts/gates/run-red.sh` does not apply. The full suite,
      with coverage ≥ 90 % per class, runs in the pre-commit.
- [ ] Deployed to `biblioteca` with no errors (nothing new to deploy: run the deploy only
      if `force-app/` changed; otherwise state it at Gate B).
- [ ] Gates pass with this task applied alone (no dependency on a later task).

**Owner verification (only if the behaviour can only be seen in the org or is configured by clicks):**

- (none: checked by queries; no `On review` in this branch — owner.)

## Out of scope for this task

- Changing `scripts/sample-data.js` or `sample-plan.json` (only with the owner's approval
  after a STOP).
- Seed data (`data/seed/`, task 01); any Apex; `docs/behaviour/` (task 10).
