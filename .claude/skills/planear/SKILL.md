---
name: planear
description: Phase 2 (Plan). Turns an approved NNN-spec.md into NNN-plan.md and self-contained task files. Loaded by /start when status is "In progress" with no current task, and by /replanear to rebuild a plan.
user-invocable: false
---

You are running Phase 2 (Plan). Read `NNN-spec.md` and break it into ordered work orders. You may read the spec, `force-app/`, the decisions log and the org (read-only).

## What you produce

- `NNN-plan.md`: the index, with the task list, order, `[ ]`/`[x]` state and the branch `Status`.
- One file per task in `tasks/` (`tasks/01-<slug>.md`, ...), each embedding the slice of spec it needs. An executor with no conversation context must know exactly what to deliver without opening the spec.

Build both from the copies in `.claude/templates/`.

## What, not how

You decide what the task must achieve; the executor decides how to code it and proposes it at Gate A.

- Fix: cases, rules, exact texts, API names, expected errors, and the public signatures that tests or other tasks use.
- Leave out: code, file contents, markup, private methods, and descriptions of the code in prose.
- If two developers could deliver different observable behaviour, the task is underspecified: add detail. If they would only write different code, it is fine as it is.
- Only exception: a technical detail the executor cannot work out from the task's `Files to read`. Give the reason, and say how you verified it or mark it `UNVERIFIED`.
- State each thing once. The work order refers to the spec slice instead of repeating it.

Before presenting the plan, reread every task and remove whatever breaks these rules.

## Files to read

You explore the project so the executor doesn't have to. It opens only the files each task lists, so its context stays clean.

- List every existing file the task changes or calls and, for each new piece, one similar file as a model. Nothing "just in case".
- If a file will be created by an earlier task, list it too.
- Before a task creates metadata, look in `force-app/` for something equivalent. If it exists, ask the owner whether to reuse, extend or create new, and write the answer in the task. The executor doesn't repeat this search.

## How to slice

Slice vertically, not by layer. Each task cuts through every layer a behaviour touches (metadata, Apex, tests, LWC) and passes the gates on its own. A "metadata task", an "Apex task" and a "test task" for one behaviour would fail the gates until the last one lands. If a change to one layer forces changes in another to keep the gates green, they are one task.

## Tests

- Read `.claude/rules/testing.md` before writing acceptance criteria, because `test-writer` writes one test per criterion. A criterion that is a variant of another case (insert and update of the same rule, side A and side B, two rules broken at once without precedence), a wiring case the shared mechanism already covers, or platform behaviour is not written as a criterion.
- Every task with new or changed Apex logic assigns its tests to `test-writer`. The task states the acceptance criteria, the API names involved and, if a test must call a class directly, the signatures of a stub the executor creates first.
- If an object reuses a shared mechanism (such as `RecordNameUniqueness` or `LocationHandler`), the task names it and its own test class, so `test-writer` only writes wiring tests for that object (see `.claude/rules/testing.md`).
- Order inside a task: metadata (including `LibraryManager` object and field permissions for every new object and optional field the tests write or query), then the stub if any, then tests by `test-writer`, then the implementation.
- A `tabSettings` entry goes with its tab, not before it, because a permission set that points to a missing tab fails the deploy.

## Expected red

Every task with tests has a table with the expected red per test: red on assertion, or expected to pass, and why. Answer "without the new code, what does the platform already do?". A criterion that only describes platform behaviour (for example `Name` trimming, or a delete with no children under Restrict) gets no test: list it as "not tested — platform". Check the decisions log for known cases first.

## Documentation task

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
