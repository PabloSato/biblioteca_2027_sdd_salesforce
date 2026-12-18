# Task 04 — Documentation: nothing to document for the `All` list views

Branch: feat/sample-data
Depends on: 03
Next: none
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

Confirm that the branch 010 extension (list views `All`) adds no save/delete behaviour to
any object and close at Gate B without touching any file under `docs/`.

## Context (spec slice)

- What gets documented in `docs/behaviour/<ObjectApiName>.md`: what happens on save/delete
  that is not visible in the record (automations, validations, delete constraints,
  uniqueness, cross-object formulas).
- Task 03 added only 12 list views, one per object with a tab, each at
  `force-app/main/default/objects/<Object>/listViews/All.listView-meta.xml`, for `Author__c`,
  `Book__c`, `Book_List__c`, `Bookcase__c`, `Collection__c`, `Copy__c`, `Edition__c`,
  `House__c`, `Room__c`, `Saga__c`, `Shelf__c`, `Universe__c`. A list view only changes how
  records are listed in the UI; it changes nothing on save or delete.
- Tasks 01–02 changed nothing under `force-app/`.
- The project's reference branch is `develop` (owner, branch 010 task 02).

## Work order

1. Check, with `git diff develop --stat -- force-app` (announced, alone in its call), what
   branch 010 changed under `force-app/`.
2. If the output lists exactly the 12 `listViews/All.listView-meta.xml` files above and
   nothing else: nothing to document. Do not create or edit any file under `docs/`. Close
   at Gate B.
3. If anything else under `force-app/` changed, STOP and report it to the owner: it would
   be a behaviour the plan did not foresee.

The gates still run before Gate B (they run on the commit anyway).

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] Step 1 shows only the 12 list view files under `force-app/`.
- [ ] No file under `docs/` changed.
- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-tests.sh` green (Apex tests in the org, ≥ 90 % per class; Jest if LWC).
- [ ] Deployed to `biblioteca` with no errors: nothing to deploy in this task (state it at
      Gate B).
- [ ] Gates pass with this task applied alone (no dependency on a later task).

**Owner verification:** none.

## Out of scope for this task

- Any file under `force-app/`, `docs/`, `data/` or `scripts/`.
