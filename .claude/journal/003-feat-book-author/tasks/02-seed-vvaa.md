# Task 02 — Seed author «VV.AA.»

Branch: feat/book-author
Depends on: 01 (`Author__c` and `AuthorTrigger` deployed to `biblioteca`)
Next: 03
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

Put the «VV.AA.» author in the repo as seed data under `data/seed/` and load it into
`biblioteca` with `sf data import tree`.

## Context (spec slice)

- A record of `Author__c` (Autor) named «VV.AA.» (varios autores) exists, for books of
  collective or unknown authorship. Nothing assigns it in this cycle.
- «VV.AA.» is **seed data** the app needs — not configuration and not sample data. It is NOT
  a manual exception to "everything as metadata" (that rule covers configuration).
- It lives in the repo as a data file and is loaded into the org with `sf data import tree`,
  only with the owner's approval of the exact command.
- Seed data lives under `data/seed/` at the repo root. `data/sample/` is reserved for future
  sample data and is **NOT created** in this cycle. Seed and sample never share a file or
  folder.
- Loading the seed file into an org where «VV.AA.» already exists fails with «Ya existe un
  autor con ese nombre.» — expected, it prevents duplicates.
- No special protection of «VV.AA.» (against rename or delete): it behaves like any other
  author.
- `Author__c` exists since task 01: Name trimmed, required, unique (ignoring case, accents,
  edge spaces); fields `Alias__c`, `Biography__c` (both optional).

## Work order

1. Create `data/seed/Author__c.json` with exactly this content (the folder `data/` does not
   exist yet; create only `data/seed/`):

   ```json
   {
     "records": [
       {
         "attributes": { "type": "Author__c", "referenceId": "AuthorVVAA" },
         "Name": "VV.AA."
       }
     ]
   }
   ```

   No `Alias__c`, no `Biography__c`, no other record.

2. Before loading, check whether «VV.AA.» already exists:
   `sf data query --query "SELECT Id, Name FROM Author__c WHERE Name = 'VV.AA.'" --target-org biblioteca`.
   If it returns a record, STOP and report to the owner (do not load, do not delete).
3. Load (owner approves the exact command first):
   `sf data import tree --files data/seed/Author__c.json --target-org biblioteca`.
   If it fails, STOP and paste the output to the owner; do not retry with changes.
4. Verify with the query of step 2: exactly one record, Name `VV.AA.`.
5. Stage `data/seed/Author__c.json` (Prettier may reformat it on commit; the content must
   stay equivalent).

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] `data/seed/Author__c.json` exists with exactly the record above; `data/sample/` does
      not exist.
- [ ] Before the load, the query returned 0 records; the import command (approved by the
      owner) succeeded; after it, the query returns exactly one `Author__c` with Name
      `VV.AA.` (output pasted at Gate B).
- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-tests.sh` green (Apex tests in the org, ≥ 90 % per class; Jest if LWC).
- [ ] Deploy: not applicable — no changes under `force-app/`; stated as such at Gate B.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

**Owner verification (only if the behaviour can only be seen in the org or is configured by clicks):**

- None. The task closes at Gate B (the query output proves the record exists).

## Out of scope for this task

- Any change under `force-app/`; any protection of «VV.AA.»; assigning it to books.
- `data/sample/` or any sample record.
- A plan file (`--plan`) or any script around the import.
