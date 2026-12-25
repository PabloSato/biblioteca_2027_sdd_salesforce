# Task 01 — VV.AA. locatable by code (`Author__c.Code__c`), sample data cleaned first

Branch: feat/book-edition-service
Depends on: none
Next: 02
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

Clean the org's sample data with the current code, then add `Author__c.Code__c`
(«Código»), give the VV.AA. author `Code__c` = `VVAA` in the seed file and in the org, and
deploy. No Apex.

## Context (spec slice)

- The sample data must be reloaded in this branch, in this order, each step with the
  owner's approval: (1) `clean` **before deploying anything of this branch**, with the
  current code; (2) deploy; (3) `Code__c` = `VVAA` on the VV.AA. record; (4) `load` with
  the updated files (step 4 is task 08, not this task).
- New field `Code__c` on `Author__c`: label «Código», text of 20 characters, External ID,
  unique case-insensitive, optional. NOT on the `Author__c` page layout; it HAS field
  permission in `LibraryManager`.
- The VV.AA. author has `Code__c` = `VVAA`, both in the seed file
  `data/seed/Author__c.json` and on the record that already exists in the org. The org
  record gets it with `sf data update record`, after deploying `Code__c` and with owner
  approval.
- Later tasks (and `BookService`) find VV.AA. by `Code__c` = `VVAA`, never by an Id written
  in code.
- Current seed file `data/seed/Author__c.json`:
  `{"records":[{"attributes":{"type":"Author__c","referenceId":"AuthorVVAA"},"Name":"VV.AA."}]}`
  (2-space JSON formatting).
- Sample data: `node scripts/sample-data.js clean` removes the records listed in the
  git-ignored `data/sample/loaded-ids.json` and deletes that file when it finishes. It takes
  more than 2 minutes: run it in the background (`run_in_background`) and wait for its
  notification. Never kill it once launched.
- sf-admin writes the field and its permission (owner decision: custom fields and their
  `LibraryManager` permissions go to sf-admin; the field generator is interactive, so the
  XML is hand-written at the standard path and validated by deploy).
- Model files: `force-app/main/default/objects/Author__c/fields/Alias__c.field-meta.xml`
  (text field style, 4-space indent).

## Work order

No Apex and no tests: no task here for `test-writer`. Nothing to ask the owner: every name
and value is below.

### 0. Clean the sample data (spec step 1) — before ANY deploy of this branch

1. Check that `data/sample/loaded-ids.json` exists (Read or `ls`). If it does not exist,
   STOP and tell the owner (the org state is not what the plan expects).
2. Announce and, with the owner's approval, run in the background, alone:
   `node scripts/sample-data.js clean`. Wait for the notification and read the full output.
3. It must end with «Datos de ejemplo borrados: … Fichero de Ids eliminado.» and
   `data/sample/loaded-ids.json` must no longer exist. Any other ending: STOP and report.

### 1. Field and permission — sf-admin

Invoke the Agent tool with `subagent_type: sf-admin` and exactly the assignment below
(verbatim). Compare the files with the assignment element by
element and list differences at Gate B; if wrong or missing, STOP and report.

> Create one custom field and its permission in `LibraryManager`. Nothing else: no layouts,
> no other fields, no change to any `.object-meta.xml`.
>
> 1. `force-app/main/default/objects/Author__c/fields/Code__c.field-meta.xml`, same style
>    as `Alias__c.field-meta.xml` in that folder, with exactly these elements in this
>    order: `fullName` `Code__c`, `caseSensitive` `false`, `description`
>    `Código fijo para encontrar un autor especial desde el código (VVAA es VV.AA.).`,
>    `externalId` `true`, `label` `Código`, `length` `20`, `required` `false`,
>    `trackTrending` `false`, `type` `Text`, `unique` `true`.
> 2. `force-app/main/default/permissionsets/LibraryManager.permissionset-meta.xml`: add one
>    `fieldPermissions` block for `Author__c.Code__c` with `editable` `true`, `readable`
>    `true`, at its alphabetical place among the existing `fieldPermissions` blocks.
>    Nothing else in the file changes.
>
> Do not deploy.

### 2. Seed file — main agent

`data/seed/Author__c.json`: add `"Code__c": "VVAA"` to the VV.AA. record, right after
`"Name": "VV.AA."`. Nothing else changes. Run `npm run prettier:verify`; if the file is
reported, fix its formatting only.

### 3. Gates and deploy

Gates per `.claude/instructions/gates.md`; then
`sf project deploy start --source-dir force-app --target-org biblioteca` (owner approves).

### 4. VV.AA. in the org (spec step 3)

1. Announce and run:
   `sf data query --query "SELECT Id, Name, Code__c FROM Author__c WHERE Name = 'VV.AA.'" --target-org biblioteca`.
   Exactly one record expected, with `Code__c` empty. Zero or several records, or
   `Code__c` already set: STOP and report.
2. Announce and, with the owner's approval, run:
   `sf data update record --sobject Author__c --record-id <Id from step 1> --values "Code__c=VVAA" --target-org biblioteca`.
3. Re-run the query of step 1: `Code__c` must be `VVAA`.

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] Sample data cleaned before any deploy: `clean` output ends with «Datos de ejemplo
      borrados: …», `data/sample/loaded-ids.json` no longer exists.
- [ ] sf-admin assignment delivered exactly (one field file, one permission block);
      differences listed at Gate B.
- [ ] `Code__c` is not in `force-app/main/default/layouts/Author__c-Author Layout.layout-meta.xml`
      (`git diff` of the layouts folder is empty).
- [ ] `data/seed/Author__c.json` has `"Code__c": "VVAA"` on VV.AA.; Prettier passes.
- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-tests.sh` green (Apex tests in the org, ≥ 90 % per class; Jest if LWC).
- [ ] Deployed to `biblioteca` with no errors.
- [ ] Query shows exactly one VV.AA. with `Code__c` = `VVAA` (output pasted at Gate B).
- [ ] Gates pass with this task applied alone (no dependency on a later task).

**Owner verification (only if the behaviour can only be seen in the org or is configured by clicks):**

- (none: checked by deploy and query; no `On review` in this branch — owner.)

## Out of scope for this task

- Any Apex, trigger or test; any other field (`Skip_Author_Guard__c`,
  `Skip_Copy_Guard__c`, `Replace_Default_Author__c` are later tasks).
- `data/sample/` files and `node scripts/sample-data.js load` (task 08).
- Layouts, list views, `docs/behaviour/` (task 09).
