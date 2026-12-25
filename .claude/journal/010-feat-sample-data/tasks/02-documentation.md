# Task 02 — Documentation: nothing to document in `docs/behaviour/`

Branch: feat/sample-data
Depends on: 01
Next: none
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

Confirm that branch 010 adds no save/delete behaviour to any object and close at Gate B
without touching any file under `docs/`.

## Context (spec slice)

- What gets documented in `docs/behaviour/<ObjectApiName>.md`: what happens on save/delete
  that is not visible in the record (automations, validations, delete constraints,
  uniqueness, cross-object formulas).
- Spec, «Out of scope»: any change in `force-app/` (objects, fields, validations,
  triggers, permissions).
- Branch 010 delivers only sample data files in `data/sample/`, the script
  `scripts/sample-data.js` (`load` / `clean`) and one `.gitignore` entry. The script uses
  the existing behaviour of the objects; it changes none.

## Work order

1. Check, with `git diff main --stat -- force-app` (announced, alone in its call), that
   branch 010 changed nothing under `force-app/`.
2. If the output is empty: nothing to document. Do not create or edit any file under
   `docs/`. Close at Gate B.
3. If anything under `force-app/` changed, STOP and report it to the owner: it would be a
   behaviour the plan did not foresee.

The gates still run before Gate B (they run on the commit anyway).

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] Step 1 shows no change under `force-app/`.
- [ ] No file under `docs/` changed.
- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-tests.sh` green (Apex tests in the org, ≥ 90 % per class; Jest if LWC).
- [ ] Deployed to `biblioteca` with no errors: nothing to deploy in this task (state it at
      Gate B).
- [ ] Gates pass with this task applied alone (no dependency on a later task).

**Owner verification:** none.

## Out of scope for this task

- Any file under `force-app/`, `docs/`, `data/` or `scripts/`.
