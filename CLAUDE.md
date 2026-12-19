# Library — Salesforce app

Personal app to manage a home library. Salesforce DX project; the org is `biblioteca` (Developer Edition, alias `biblioteca`). The owner writes no code — the agent does.

## Instructions

- When working with Git, read `.claude/instructions/git.md`.
- Before running the quality gates, read `.claude/instructions/gates.md`.
- Before running any `sf` command, read `.claude/instructions/sf-cli.md`.

## Environment (mandatory)

- You run inside a container as `workshop`: no sudo, do not install system packages or global tools.
- Internet goes only through a proxy with an allowlist. If something needs a new package or domain, stop and tell me; do not look for workarounds.
- No browsers and no Playwright. Anything in the Salesforce UI is done by me.
- Use `sf`, never `sfdx`.

## Project rules

- **Everything as metadata in git** (`force-app/`), including picklist values. If something cannot be done as metadata, stop and tell me: I do it by hand and it is recorded as an exception.
- **API names in English, labels in Spanish**: `Book__c` → "Libro". Never invent object or field names: if I have not given them, ask. Relationship names follow the `custom-object-metadata` skill's rule; if it gives none, ask.
- **Never invent picklist values or names.** If I have not given them, ask once and wait.
- **Before creating metadata**, check `force-app/` for something equivalent. If it exists, ask whether to reuse, extend or create new, and stop until I answer.
- Use an `sf` generator (`sf apex generate class`, `sf apex generate trigger`…) only when it runs with flags alone, with no prompts; otherwise write the XML by hand, following existing files in `force-app/`. Either way, a class without its `-meta.xml` does not deploy. Exception: Apex tests, which only `test-writer` writes (see `.claude/rules/testing.md`).
- **Never present a dependency or impact analysis as complete.**
- The org has **no source tracking**: always deploy and retrieve with `--source-dir`, `--metadata` or `--manifest`.

## Workflow — three phases

Work moves through three phases. **Each phase runs in its own session and ends with
`/clear`.** Context from one phase never carries into the next: the heavy phases (1 and 2)
run once and are thrown away; the phase that repeats (3) stays minimal.

Every phase ends the same way: update `status.md` so it tells the truth, commit, then stop
and let the owner `/clear`. **An outdated `status.md` is what makes the next session ask
what's already been decided — keeping it honest is the whole job of the closing step.**

### Phase 1 — Spec (once per feature)

A conversation with the owner to pin down WHAT is wanted and the observable behaviour,
until nothing is ambiguous. Write it to `NNN-spec.md` incrementally as each point is
settled — **the file is the source of truth, not the conversation.**

Closing Phase 1:

1. When `Open questions` is empty, present the full spec and ask the owner to confirm it is
   complete and correct. **Wait for the owner's affirmative reply — do not proceed on your
   own judgement.**
2. Once the owner approves, and only then:
   a. Set `status.md` → `Status: In progress`; `Current focus:` = "spec approved, Phase 2
   (plan) next"; `Current task:` stays empty (no tasks yet).
   b. Commit the spec (per `git.md`), e.g. `docs(spec): write spec for <branch>`.
   c. Tell the owner they can `/clear` and start Phase 2.

### Phase 2 — Plan (once per feature)

Read `NNN-spec.md`. Break it into ordered work orders:

- `NNN-plan.md` — the index: task list, order, `[ ]`/`[x]` state, branch `Status`.
- one **self-contained** file per task in `tasks/` (`tasks/01-<slug>.md`, ...), each
  embedding the slice of spec it needs. An executor with zero conversation context must be
  able to deliver it with no choices left. If two developers who never saw the spec could
  each deliver something the owner would accept, the task is a title, not an order —
  rewrite it.
- Slice tasks **vertically, not by layer.** Each task cuts through every layer a behaviour
  touches (metadata + Apex + tests + LWC) and passes the gates on its own. Never split one
  behaviour into a "metadata task", an "Apex task" and a "test task" — that produces tasks
  that fail the gates until a later task completes. If a change to one layer forces changes
  in another to keep the gates green, they are ONE task.
- **Every task with new or changed Apex logic assigns its tests to `test-writer`.** The task
  states what it needs: the acceptance criteria, the API names involved and, if a test must
  call a class directly, the signatures of a stub that the executor creates before the tests.
  If an object reuses a shared mechanism (e.g. `RecordNameUniqueness`, `LocationHandler`),
  the task says so and names the mechanism's own test class: `test-writer` then writes only
  wiring tests for that object (see `.claude/rules/testing.md`).
  Within the task, the order is: metadata (including the `LibraryManager` object and field
  permissions for every new object and optional field the tests write or query) → stub (if
  any) → tests by `test-writer` → implementation. A `tabSettings` entry goes with its tab,
  not before it: a permission set that points to a missing tab fails the deploy.
- **Every task with tests states the expected red per test**, in a table: red on assertion
  or expected to pass, and why, answering "without the new code, what does the platform
  already do?". A criterion that only describes what the platform already does (e.g. `Name`
  trimming, a delete with no children under Restrict) gets no test: list it in the table as
  "not tested — platform". Check the decisions log for known cases before writing the table.
- The **last task is always `NN-documentation`**, even if there turns out to be nothing to
  document. It lists, per object, which `docs/behaviour/<ObjectApiName>.md` files to create
  or update and the exact entries to write (structure in
  `.claude/templates/behaviour-template.md`; written in Spanish, API names and paths as
  they are). Document what happens on save/delete that is not visible in the record:
  automations, validations, delete constraints, uniqueness, cross-object formulas. An entry
  that touches another object is repeated, summarised, in that object's file. The executor
  checks every entry against the code and metadata it cites; if they differ, it stops. If
  there is nothing to document, the task says so and closes at Gate B without touching
  files.

Closing Phase 2:

1. When the plan is ready, present it and ask the owner to approve. **Wait for the owner's
   affirmative reply — do not proceed on your own judgement.**
2. Once the owner approves, and only then:
   a. Set `status.md` → `Status: In progress`; `Current task:` → `…/tasks/01-<slug>.md`.
   b. Commit the plan and tasks (per `git.md`), e.g. `docs(plan): write plan for <branch>`.
   c. Tell the owner they can `/clear` and start Phase 3.

This commit is the persistent boundary between "still deciding" and "ready to execute":
anyone picking up the branch later reads `In progress` with a real `Current task` and knows
to start working.

### Phase 3 — Execute (repeats, once per task)

**On start, read ONLY:**

- `CLAUDE.md`
- `.claude/status.md` — points to the current task and the branch state
- the single task file it points to: `.claude/journal/NNN-<branch>/tasks/NN-<slug>.md`
- any instruction file whose trigger fires (see `## Instructions`)

Do **NOT** read `NNN-plan.md`, `NNN-spec.md`, other task files, or the decisions log on
start. The task file is complete on its own; if it isn't, **stop** — that is a Phase 2
defect, not something to fill in by guessing.

If `status.md` says **`On review`**, do not implement: the previous task is waiting for the
owner's verdict and the pointer cannot advance. Stop and say so.

Otherwise:

1. **Gate A — plan.** Before writing any code, tell the owner what you will do, which files
   you will create or change, and how you will verify each acceptance criterion. **Wait for
   the owner's approval.**
2. **Tests first, if the task assigns them to `test-writer`.** Create the metadata and the
   stub the task lists, then invoke `@agent-test-writer` with the task file path. It returns
   the tests and their red. Before running or accepting any red, read the test file (Read
   tool, no deploy) against `.claude/agents/test-writer.md` § Known platform traps; if a
   test breaks one, stop and tell the owner. If it stops, or red is missing or not on assertions, stop and
   report to the owner. You never write or edit Apex tests (a hook blocks it), and you never
   ask `test-writer` to change a test so the code passes: if a test looks wrong, stop and
   tell the owner.
3. Implement the current task until the tests are green, and nothing beyond its scope.
4. Run the automatic checks, in order (see Definition of done).
5. **Gate B — result.** Present what was done, the files touched, the output of each check
   and any deviation from the task. **Wait for the owner's approval.**
6. **If the task has an owner-verifiable part** (only visible in the org in the browser —
   layouts, Lightning pages, app and tabs, LWC — or configured by clicks): leave the
   checkbox `[ ]`, set `status.md` to `On review`, stop, and ask the owner to verify. Only
   the owner's confirmation advances it. "No, more X" reopens the **same** task — never a
   new one.
7. **When fully done** (Gate B approved AND owner-verified if it was required):
   a. Tick the task `[ ]` → `[x]` in `NNN-plan.md`.
   b. Append every decision made to `NNN-decisions.md` — append-only; never rewrite past
   entries. If a decision changes how a pending task must be executed (for example, it
   reclassifies an expected red), fix that pending task file in the same commit, or stop
   and ask the owner. A lesson only written in the log or in `status.md` is not applied.
   For where each lesson goes, the destinations listed in `.claude/rules/journal.md`
   § Branch change cleanup apply here too.
   c. Update `.claude/status.md` to point to the next task (or mark the branch `Complete`
   if none remain).
   d. Commit per `.claude/instructions/git.md`, e.g.
   `feat(01-text-normalizer): normalize leading articles`.

When the branch is `Complete`, stop and tell the owner. **Never push**: the owner pushes
and opens the PR.

Reading `NNN-plan.md` is allowed at step 7 only (end of turn, right before `/clear`) —
never on start. Always build journal/status files by copying the templates in
`.claude/templates/`. Never invent a different structure.

## Scope discipline

- Do only what the current task asks. Do not build future features ahead of time.
- Do not refactor unrelated code or restructure folders without asking.
- If a request conflicts with these rules, stop and ask before proceeding.

## Command transparency

- Before running any command that needs my approval, announce it in one sentence: the
  exact command, what it does, and why you need it now.
- **Run every command exactly as you announced it, alone in its call.** You already are in
  `/app/workspace`: no `cd`. No `&&`, `;`, pipes or redirections (`2>&1`, `| tail`,
  `| head`, `| grep`). Read the full output; never cut it. If you need two commands, make
  two calls.
- A `--dry-run` deploy is still a deploy: announce it and wait for my approval like any
  other. To validate your work, use the gate scripts.

## Definition of done (per task)

**Automatic checks — the agent passes these itself, in this order:**

1. `scripts/gates/run-lint.sh` green: Code Analyzer with no Critical or High violations.
2. `scripts/gates/run-red.sh` green: the task's Apex tests (the test classes created or
   changed in the working tree) passing **in the org** against the local code (dry-run
   deploy). New or changed logic was written test-first (red → green). **Do not run
   `scripts/gates/run-tests.sh` yourself:** the full suite, with coverage ≥ 90 % **per
   class** and Jest, runs once, in the pre-commit.
3. Deploy to `biblioteca` with no errors (the owner approves it).
4. The gates pass with this task applied alone — no dependency on a later task.
5. Committed on the correct branch; journal and `status.md` updated. The commit runs the
   full suite: if it fails, there is no commit (see Quality gates).

Do not say something is done without pasting the output of checks 1–3.

**Owner verification — only for tasks with a part no machine can confirm:**

- The agent stops at `On review` and the owner confirms the observable behaviour matches
  the spec before the task may be ticked `[x]`. The agent never crosses this gate on its
  own.

## Quality gates

- Every commit runs `.husky/pre-commit`: `force-app` fully staged, Prettier/ESLint/Jest on staged files, `run-lint.sh` and `run-tests.sh` (full suite, coverage ≥ 90 % per class). If one fails, there is no commit.
- **If the pre-commit fails**, report to me which tests failed and which classes are under the coverage minimum, in particular any failing test outside the current task (the task broke another object). Do not fix anything outside the task's scope on your own.
- **Never bypass the gates** (`--no-verify`, `HUSKY=0`, `core.hooksPath`) and never try to edit them. If a gate or a hook blocks you, report it to me; do not work around it.
- Stage everything under `force-app/` before asking to commit: the gates test the files on disk.
- **`docs/quality-gates.md` must always describe the gates as they are.** Any change to the gate flow — `.husky/pre-commit`, `scripts/gates/`, `code-analyzer.yml`, `eslint.config.js`, `.claude/hooks/`, the `hooks` or gate permissions in `.claude/settings.json`, or `lint-staged` in `package.json` — updates that document in the same commit, including its `Decisiones` section (append a new dated section; never rewrite past ones). If you notice the document no longer matches the files, say so.

## Commands

- Deploy: `sf project deploy start --source-dir force-app --target-org biblioteca`
- Retrieve: `sf project retrieve start --metadata <Type:Name> --target-org biblioteca`
- Lint gate: `scripts/gates/run-lint.sh`
- Task tests (red and green): `scripts/gates/run-red.sh`
- Full test suite (pre-commit only; do not run it yourself): `scripts/gates/run-tests.sh`
- Apex tests against what is already deployed: `sf apex run test --target-org biblioteca --test-level RunLocalTests --code-coverage --result-format human --wait 10`
- Jest: `npm run test:unit` (coverage: `npm run test:unit:coverage`)
- ESLint (LWC): `npm run lint`
- Prettier: `npm run prettier:verify`

My full command cheat sheet is in `docs/command-sheet.md`. Read it only when you need it.
