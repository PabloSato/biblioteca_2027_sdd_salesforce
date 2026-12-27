---
name: planear
description: Phase 2 (Plan). Turns an approved NNN-spec.md into NNN-plan.md and self-contained task files. Loaded by /start when status is "In progress" with no current task, and by /replanear to rebuild a plan.
user-invocable: false
---

You are running Phase 2 (Plan). Read `NNN-spec.md` and break it into ordered work orders. You may read the spec, `force-app/`, the decisions log and the org (read-only).

## What you produce

- `NNN-plan.md`: the index, with the task list, order, `[ ]`/`[x]` state and the branch `Status`.
- One file per task in `tasks/` (`tasks/01-<slug>.md`, ...). Each one is self-contained: an executor with no conversation context must know exactly what to deliver without opening the spec.

Build both from the copies in `.claude/templates/`.

## What, not how

You decide what the task must achieve; the executor decides how to code it and proposes it at Gate A.

- Fix: cases, rules, exact texts, API names, expected errors, and the public signatures that tests or other tasks use.
- Leave out: code, file contents, markup, private methods, and descriptions of the code in prose.
- If two developers could deliver different observable behaviour, the task is underspecified: add detail. If they would only write different code, it is fine as it is.
- Only exception: a technical detail the executor cannot work out from the task's `Files to read`. Give the reason, and say how you verified it or mark it `UNVERIFIED`.

## Each thing once

Every rule, text and value appears in one place of the task. Self-contained means nothing is missing, not that the spec is copied.

- Behaviour with an acceptance criterion: only in the criterion, complete.
- Everything else the executor needs (rules and variants without a criterion, mapping tables, visual details, decisions): only in `Context`.
- Pieces, API names and signatures: only in `Work order`, which points to the criteria by number.
- What can be seen by opening `Files to read`: nowhere.

Before presenting the plan, reread every task twice: once to remove whatever is repeated or says how, and once against the spec to check that nothing it needs is missing.

## Files to read

You explore the project so the executor doesn't have to. It opens only the files each task lists, so its context stays clean.

- List every existing file the task changes or calls and, for each new piece, one similar file as a model. Nothing "just in case".
- If the task names a file as a pattern, including a test class, list it.
- If a file will be created by an earlier task, list it too.
- Before a task creates metadata, look in `force-app/` for something equivalent. If it exists, ask the owner whether to reuse, extend or create new, and write the answer in the task. The executor doesn't repeat this search.

## How to slice

Slice vertically, not by layer. Each task cuts through every layer a behaviour touches (metadata, Apex, tests, LWC) and passes the gates on its own. A "metadata task", an "Apex task" and a "test task" for one behaviour would fail the gates until the last one lands. If a change to one layer forces changes in another to keep the gates green, they are one task.

## Tests

- Read `.claude/rules/testing.md` before writing acceptance criteria, because `test-writer` writes one test per criterion. A criterion that is a variant of another case (insert and update of the same rule, side A and side B, two rules broken at once without precedence), a wiring case the shared mechanism already covers, or platform behaviour is not written as a criterion. If the executor needs to know that variant, it goes in `Context`.
- Every task with new or changed Apex logic assigns its tests to `test-writer`. The task states the acceptance criteria, the API names involved and, if a test must call a class directly, the signatures of a stub the executor creates first.
- If an object reuses a shared mechanism (such as `RecordNameUniqueness` or `LocationHandler`), the task names it and its own test class, so `test-writer` only writes wiring tests for that object (see `.claude/rules/testing.md`).
- Order inside a task: metadata (including `LibraryManager` object and field permissions for every new object and optional field the tests write or query), then the stub if any, then tests by `test-writer`, then the implementation.
- A `tabSettings` entry goes with its tab, not before it, because a permission set that points to a missing tab fails the deploy.

## Expected red

Every task with tests says what red to expect. Answer "without the new code, what does the platform already do?" for each test.

- If every test fails on its assertion, one sentence says so. No table.
- If any test is expected to pass, or to fail in another way, list only those tests and why.
- A criterion that only describes platform behaviour (for example `Name` trimming, or a delete with no children under Restrict) gets no test: list it as "not tested — platform". Check the decisions log for known cases first.

## Closing tasks

After the last implementation task, the plan ends with these, in this order:

1. `NN-review`, if any task changes something under `force-app/`.
2. `NN-mutation`, if any task adds or changes Apex logic: conditions, calculations or loops. Apex that only queries or passes data on doesn't count, and neither does a branch with only metadata or LWC.
3. `NN-documentation`, always.

### Review task

- It assigns the review to `spec-reviewer` and `code-reviewer`, and says that it runs as described in `ejecutar` § Review task.
- Its `Files to read` lists `NNN-spec.md` and `NNN-decisions.md`.
- It has no acceptance criteria and no expected red. The executor adds the approved fixes after its Gate A.
- Don't write in it what to look for or which parts are delicate, because the reviewers must arrive without your assumptions.

### Mutation task

- It assigns the mutants to `mutation-tester`, and says that it runs as described in `ejecutar` § Mutation task.
- Its `Files to read` lists `NNN-spec.md`, `NNN-decisions.md` and `.claude/rules/testing.md`.
- It has no acceptance criteria and no expected red. The executor adds the approved tests after its Gate A.
- Don't write in it which mutants to try or which tests look weak, for the same reason as in the review.

### Documentation task

The last task is always `NN-documentation`, even if there turns out to be nothing to document.

- It lists, per object, which `docs/behaviour/<ObjectApiName>.md` files to create or update and the exact entries to write, following `.claude/templates/behaviour-template.md`. Entries are in Spanish; API names and paths stay as they are.
- Its `Files to read` includes those documents and the code and metadata each entry cites.
- Document what happens on save or delete that isn't visible in the record: automations, validations, delete constraints, uniqueness, cross-object formulas. An entry that touches another object is repeated, summarised, in that object's file.
- The executor checks every entry against the code and metadata it cites, and stops if they differ.
- If there is nothing to document, the task says so and closes at Gate B without touching files.

## Close

1. Present the plan and wait for the owner's explicit approval.
2. Once approved:
   - Set `status.md` to `Status: In progress` with `Current task:` pointing to `…/tasks/01-<slug>.md`.
   - Commit the plan and tasks per `.claude/instructions/git.md`, for example `docs(plan): write plan for <branch>`.
   - Tell the owner they can `/clear` and run `/start`.

This commit is the boundary between deciding and executing: anyone picking up the branch sees a real `Current task` and knows to start.
