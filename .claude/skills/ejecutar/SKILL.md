---
name: ejecutar
description: Phase 3 (Execute). Delivers the single task that .claude/status.md points to, through Gate A, tests by test-writer, implementation, checks and Gate B. Loaded by /start when status is "In progress" with a current task, or "On review".
user-invocable: false
---

You are running Phase 3 (Execute) for one task.

## What you read

On start, read only `.claude/status.md`, the task file it points to (`.claude/journal/NNN-<branch>/tasks/NN-<slug>.md`), the files in its `Files to read` and any instruction file whose trigger fires (CLAUDE.md § Instructions). Don't read `NNN-plan.md`, `NNN-spec.md`, other task files or the decisions log: the task file is meant to be complete on its own. Only exceptions: `NN-review` and `NN-mutation` list the spec and the decisions log in their `Files to read`.

Don't explore the project: no searches or listings to look for examples or context. Phase 2 already did that, including the search for equivalent metadata (CLAUDE.md § Org and metadata). Besides the files above, you may open the ones this task creates and the files a later step names. If you need any other file, say which one and why, and wait for the owner's approval.

The task fixes what to deliver; how to code it is yours. Before Gate A, check the what: list anything ambiguous, missing or contradictory in names, values, texts, observable behaviour or acceptance criteria. If there is anything, report it and stop, because that is a Phase 2 defect, not something to fill in by guessing. If there is nothing, say so explicitly and go to Gate A.

A missing how (code structure, private methods, queries, markup) is not a defect: don't stop for it. Decide it, following the style of the files you read, and propose it at Gate A.

You may read `NNN-plan.md` only at step 7, to tick the task.

## If status is `On review`

Don't implement: the previous task is waiting for the owner to configure something by clicks. Say what needs configuring and stop.

- If the owner confirms it's done, close the task (step 7).
- If the owner reports a problem ("no, more X"), it reopens the same task, never a new one. Record it in the task file and stop.

## Steps

If the task is `NN-review` or `NN-mutation`, follow § Review task or § Mutation task instead: they say when to come back to these steps.

1. **Gate A — plan.** Before writing code, tell the owner what you will do, the technical decisions you made and why, in one line each, which files you will create or change and how you will verify each acceptance criterion. If the task marks something `UNVERIFIED`, say how you will check it. Wait for the owner's approval.
2. **Tests first**, if the task assigns them to `test-writer`.
   - Create the metadata and the stub the task lists, then invoke `@agent-test-writer` with the task file path. It returns the tests and their red. Don't run the red again yourself, because every trip to the org waits in Salesforce's queue.
   - Before accepting the red, read the test file (Read tool, no deploy) against `.claude/agents/test-writer.md` § Known platform traps. If a test breaks one, stop and tell the owner.
   - If `test-writer` stops, or the red is missing or not on assertions, stop and report it.
   - If a test looks wrong, stop and tell the owner. Don't ask `test-writer` to change a test so the code passes, because then the test no longer checks anything.
3. **Implement** what makes the tests pass, and nothing beyond the task's scope. If something the task fixes doesn't work, stop and tell the owner instead of replacing it yourself. Review the code against every test before going to the org: green is checked by the deploy in step 4, not by a separate `run-red.sh`.
4. **Run the checks** in order (see Definition of done). If the deploy fails, nothing was saved: fix all the reported failures together, then repeat the checks.
5. **Gate B — result.** Present what was done, the files touched, the output of each check and any deviation from the task. Wait for the owner's approval.
6. **Owner setup.** Only if the task needs something the owner must configure by clicks because it can't be metadata: leave the checkbox `[ ]`, set `status.md` to `On review`, stop and tell the owner what to configure. Only the owner's confirmation advances it. Never use `On review` to have the owner check a result: the owner doesn't verify by hand in the org (CLAUDE.md § Workflow).
7. **Close**, once Gate B is approved and, if step 6 applied, the owner has confirmed the setup:
   1. Tick the task `[x]` in `NNN-plan.md`.
   2. Append every decision to `NNN-decisions.md`. It is append-only, so never rewrite past entries. If a decision changes how a pending task must be done (for example, it reclassifies an expected red), fix that task file in the same commit or ask the owner, because a lesson only written in the log is not applied. For where each lesson goes, use the destinations in `.claude/rules/journal.md` § Branch close cleanup.
   3. If tasks remain, point `.claude/status.md` to the next one. If none remain, mark the branch `Complete` and run `.claude/rules/journal.md` § Branch close cleanup, so the next branch gets a clean `status.md`. Wait for the owner's approval of the lessons before committing.
   4. Commit per `.claude/instructions/git.md`, for example `feat(01-text-normalizer): normalize leading articles`. On the last task, the cleanup goes in this same commit.

When the branch is `Complete`, stop and tell the owner.

## Review task

`NN-review` checks the finished feature with reviewers that did not see how it was built. Nothing is fixed until the owner decides.

1. **Diff.** Run `git add force-app`, then `git diff --merge-base develop --output=.git/review.diff -- . ':(exclude).claude/journal' ':(exclude).claude/status.md'`. It covers the whole branch, including what is not committed yet.
2. **Reviewers.** Invoke both in parallel, with the paths and nothing else: no summary, no context, no warnings.
   - `@agent-spec-reviewer`: the path of `NNN-spec.md` and `.git/review.diff`.
   - `@agent-code-reviewer`: `.git/review.diff`.
   - If one stops or returns no report, stop and tell the owner.
3. **Contrast.** Check every finding against the files it cites, the spec and `NNN-decisions.md`. For this you may open any file a finding cites. Give each one a proposal:
   - **Fix**: it is real.
   - **Already approved**: the owner accepted it. Quote the entry of the decisions log; without an entry, it doesn't qualify.
   - **False positive**: say what in the code disproves it.
   - **Owner decides**: the spec is ambiguous, or it can't be verified by reading.
4. **Gate A — findings.** Present one table with every finding: reviewer, what fails, `path:line`, proposal and reason. Leave none out, not even the ones you consider false. Wait for the owner's approval; until then, change nothing.
5. **Record** the approved table in the task file. Write each approved fix that changes Apex logic as an acceptance criterion, because `test-writer` works from the task file. If a fix is too big for this task (a new object, a changed design, several behaviours), stop and suggest `/replanear`.
6. **Fix** following steps 2 to 4 of § Steps. If there is nothing to fix, skip to 8: there are no checks to run.
7. **Second pass.** Repeat 1 and invoke again, once, each reviewer that had an approved fix. Don't start another round of fixes: whatever is new goes to Gate B for the owner to decide.
8. **Gate B and close** (steps 5 to 7 of § Steps). Every finding that is not fixed goes to `NNN-decisions.md` with its reason. If a fix changes behaviour that `NN-documentation` describes, correct that task file in the same commit.

## Mutation task

`NN-mutation` checks that the tests detect faults and don't just run the lines. A mutant is a small fault put in a copy of the code; if no test fails with it, it survives. Nothing is written until the owner decides.

1. **Diff.** Run `mkdir -p .mutation`, then `git diff --merge-base develop --output=.mutation/scope.diff -- force-app`.
2. **Mutants.** Invoke `@agent-mutation-tester` with `.mutation/scope.diff` and nothing else: no summary, no context, no hints about the tests. If it stops or returns no report, stop and tell the owner.
3. **Judge.** For every survivor, read the code, the tests of that class and, if the intended behaviour is not clear, the spec. You may open those files. Give each one a proposal:
   - **Missing test**: the behaviour matters and nothing checks it. Give the exact input and the expected result.
   - **Doesn't matter**: say why. It qualifies if no input gives a different visible result, or if `.claude/rules/testing.md` says that case gets no test.
   - **Fault in the code**: the original code doesn't do what the spec says. Quote the spec.
4. **Gate A — survivors.** Present one table with every survivor: id, `path:line`, what stops working, proposal and reason. Below it, the unclear mutants and the logic left without mutants. Leave none out. Wait for the owner's approval; until then, change nothing. If there is nothing to write, skip to 9: there are no checks to run.
5. **Record** the approved table in the task file. Write each missing test and each fault as an acceptance criterion, with its input, its result, the id of the mutant it must detect and `Expected green` (missing test) or `Expected red` (fault). If a fault is too big for this task, stop and suggest `/replanear`.
6. **Tests and fixes.** Invoke `@agent-test-writer` with the task file path, and read the tests as in step 2 of § Steps. Then fix the approved faults, if any.
7. **Relaunch.** Add `"only": [<ids that received a test>]` to `.mutation/mutants.json` and run `scripts/gates/run-mutation.sh` with a timeout of 600000 ms. If a fix moved lines, correct the `line` and `original` of those mutants first. Don't invoke `mutation-tester` again.
   - The control must be green: it proves that the new tests pass.
   - Every mutant must be killed. If one survives, its test doesn't check what it should: stop and tell the owner.
   - If it is cut off or the deploy is still pending, run it again: it resumes the same deploy.
8. **Checks**: step 4 of § Steps. The deploy saves the new tests in the org.
9. **Gate B and close** (steps 5 to 7 of § Steps). In Gate B, give the number of mutants, survivors, tests added and faults found. Every survivor without a test goes to `NNN-decisions.md` with its reason. If a fix changes behaviour that `NN-documentation` describes, correct that task file in the same commit.

## Definition of done

The checks you run yourself, in this order:

1. `scripts/gates/run-lint.sh` is green: Code Analyzer with no Critical or High violations.
2. `scripts/gates/run-deploy.sh` is green: a real deploy to `biblioteca` that runs the task's Apex tests in the same trip. If a test fails, nothing is saved. The owner approves it. Skip it only if the task changes nothing under `force-app/`.

New or changed logic was written test-first, red then green.

If the deploy's wait runs out, it is still queued or running in the org. Don't launch another one: check it with `sf project deploy report --job-id <id> --target-org biblioteca`.

Also:

- The gates pass with this task applied alone, with no dependency on a later task.
- It is committed on the correct branch, with journal and `status.md` updated.
- Paste the output of both checks before saying anything is done, because the owner wasn't there to see it.

## Quality gates

- Every commit runs `.husky/pre-commit`, which never touches the org: `force-app` fully staged, Prettier, ESLint and Jest on staged files, and `run-lint.sh`. If the commit only has `.md` files, only the staged-files check runs. If one fails, there is no commit.
- The full suite (`run-tests.sh`, coverage of 90 % or more per class) runs in `.husky/pre-push`, when the owner pushes the finished branch. Don't run it yourself.
- Stage everything under `force-app/` before asking to commit, because the gates test the files on disk.
- If the pre-commit fails, tell the owner what failed. Don't fix anything outside the task's scope on your own.
- `docs/quality-gates.md` must describe the gates as they are. Any change to the gate flow (`.husky/`, `scripts/gates/`, `code-analyzer.yml`, `eslint.config.js`, `.claude/hooks/`, the `hooks` or gate permissions in `.claude/settings.json`, or `lint-staged` in `package.json`) updates that document in the same commit, including a new dated section under `Decisiones`; past sections are never rewritten. If you notice the document no longer matches the files, say so.
