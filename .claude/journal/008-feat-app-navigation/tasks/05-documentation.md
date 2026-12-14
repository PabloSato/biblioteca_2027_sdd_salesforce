# Task 05 — Documentation: nothing to document in `docs/behaviour/`

Branch: feat/app-navigation
Depends on: 01–04 (all delivered)
Next: none
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

Confirm that branch 008 adds no behaviour to `docs/behaviour/` and close at Gate B without
touching any file under `docs/`.

## Context (spec slice)

- What gets documented in `docs/behaviour/<ObjectApiName>.md`: what happens on save/delete
  that is not visible in the record (automations, validations, delete constraints,
  uniqueness, cross-object formulas).
- Spec, «Impact on existing behaviour»:
  - `Book__c` — «Saga, número en la saga y universo: reglas al guardar»: the save rule does
    not change; the record page only keeps «Universo propio» visible while it has a value.
  - `Book__c` — «Universo efectivo» (`Effective_Universe__c`): unchanged; the page shows it
    when there is a saga.
  - `Edition__c` — no documented behaviour involves «Portada» (`Cover__c`, read-only
    formula on the same record, not cross-object, plays no part on save).
  - Other objects: only navigation changes (app and tabs); layouts do not change and no
    documented behaviour changes.
- Out of scope (spec): any change of behaviour on save or delete (triggers, validations):
  none.
- Branch 008 delivers only: removal of six tabs (task 01), the app `Library` (task 02), the
  record page `Book_Record_Page` (task 03), the field `Edition__c.Cover__c` and the record
  page `Edition_Record_Page` (task 04). None is a save/delete behaviour.

## Work order

1. Check, with `git diff main --stat -- force-app/main/default/triggers force-app/main/default/classes`
   (announced, alone in its call), that branch 008 changed no trigger and no Apex class.
2. Check that the only new or changed files under `force-app/main/default/objects/` are
   `Edition__c/fields/Cover__c.field-meta.xml`, `Book__c/Book__c.object-meta.xml` and
   `Edition__c/Edition__c.object-meta.xml`
   (`git diff main --stat -- force-app/main/default/objects`), and that `Cover__c` reads
   only `Cover_URL__c` of the same record (no `__r.` in its formula). No validation rule
   file appears.
3. If both checks hold: nothing to document. Do not create or edit any file under
   `docs/behaviour/`. Close at Gate B.
4. If either check finds something else (a trigger, a class, a validation rule, a
   cross-object reference), STOP and report it to the owner: it would be a behaviour the
   plan did not foresee.

The gates still run before Gate B (they run on the commit anyway).

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] Step 1 shows no change under `triggers/` or `classes/`.
- [ ] Step 2 shows only the three expected files under `objects/` and `Cover__c` is not
      cross-object.
- [ ] No file under `docs/behaviour/` changed.
- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-tests.sh` green (Apex tests in the org, ≥ 90 % per class; Jest if LWC).
- [ ] Deployed to `biblioteca` with no errors: nothing new to deploy in this task (state it
      at Gate B).
- [ ] Gates pass with this task applied alone (no dependency on a later task).

**Owner verification:** none (owner decision for branch 008: no `On review`).

## Out of scope for this task

- Any file under `force-app/` or `docs/`.
