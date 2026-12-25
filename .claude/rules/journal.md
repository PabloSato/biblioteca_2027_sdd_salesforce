---
paths:
  - ".claude/journal/**"
  - ".claude/status.md"
---

# Journal & status conventions

## `Status` field (branch-level) — use EXACTLY one

Lives in `.claude/status.md` and in each branch's `NNN-plan.md` header. It describes the
state of the **branch as a whole**, not of a single task.

- `In definition` — Phase 1: the spec is still being written; no plan, no code.
- `In progress` — spec approved. With `Current task:` empty, Phase 2 (plan) is next; with
  `Current task:` set, tasks are being executed (Phase 3).
- `On review` — a task is implemented and its automatic checks are green, but the owner
  still has to configure something by clicks because it can't be metadata. Never used to
  have the owner check a result: the owner doesn't verify by hand in the org. **The pointer
  cannot advance while status is `On review`.** An agent arriving on a fresh session must
  stop, report what the owner still has to configure, and NOT start the next task.
- `Complete` — every task for the branch is `[x]` and committed, and the branch close
  cleanup below is done.

## Task state (task-level) — binary, in `NNN-plan.md`

Each task in the plan index is `[ ]` (not done) or `[x]` (done). There is no third
checkbox value: "waiting for feedback" is NOT done, so the box stays `[ ]` and the _branch_
status carries `On review` instead. **The agent only ticks `[x]` when the task is truly
complete** — Gate B approved AND, if the owner had to configure something by clicks, that
setup confirmed. The `[ ]` → `[x]` transition for such a task is triggered by the owner's
confirmation, never by the agent alone.

## Per-branch folder — `.claude/journal/NNN-<branch>/`

One folder per branch, `NNN` numbered monotonically across the whole project (`001-...`,
`002-...`; never reset the counter). A `/` in the branch name becomes `-` in the folder
name. The same `NNN` prefixes the folder and its top-level files. Contents, with their read
patterns:

- `NNN-spec.md` — Phase 1 output. The full source of truth (WHAT + observable behaviour).
  **Never read whole at execution time.** Consulted only when writing/revising the plan.
  Structure in `.claude/templates/journal/spec-template.md`.
- `NNN-plan.md` — Phase 2 index: task list, order, `[ ]`/`[x]` state, and the branch
  `Status` header. Written in Phase 2; touched at execution time ONLY at end of turn (to
  tick a box), never on start. Structure in `.claude/templates/journal/plan-template.md`.
- `tasks/NN-<slug>.md` — Phase 2 work orders, one per task, `NN` local to the branch
  (`01`, `02`, ...). Each is **self-contained**: it embeds the slice of spec it needs so an
  executor with zero conversation context can deliver it with no choices left. On start, the
  agent reads ONLY the single task the status pointer names. Structure in
  `.claude/templates/journal/task-template.md`.
- `NNN-decisions.md` — append-only `## Decisions log`. NOT read on start; consulted on
  demand, one entry at a time, only when the rationale behind a past decision is needed.
  **Write it in Spanish (Spain)**: the owner reads it. Keep API names, file paths and
  commands as they are. Structure in `.claude/templates/journal/decisions-template.md`.

## `.claude/status.md`

Snapshot of the current state of the **active branch only**. Overwrite on each update. It
is the pointer the executor reads on start: it names the active branch, the branch
`Status`, and the single current task file. Structure in
`.claude/templates/status-template.md`.

- `Current focus` describes the active branch only. No history of previous branches
  ("Previous: ..."): that lives in their journals.
- `Key decisions` carries the durable cross-task decisions the next executor of **this
  branch** must know (short form; full detail stays in the decisions log). They do not
  carry over to the next branch.

**Branch close cleanup.** When the last task of a branch closes, before its commit, so the
next branch gets a clean `status.md`:

1. Read the branch's `Key decisions` and propose to the owner, as a short list, the entries
   that still hold for any branch, each with its destination. Never `CLAUDE.md`: lessons
   are loaded only when they apply.
   - `.claude/rules/apex-lessons.md` (`paths: **/*.{cls,trigger}`): Apex and platform
     behaviour, user-facing message rules.
   - `.claude/rules/metadata-lessons.md` (`paths: force-app/**/*-meta.xml`): metadata
     (objects, fields, layouts, FlexiPages, list views, picklists).
   - `.claude/rules/data-lessons.md` (`paths: data/**`, `scripts/sample-data.js`): seed
     and sample data.
   - `.claude/instructions/sf-cli.md`: how to run `sf` commands and the gates.
   - `.claude/agents/test-writer.md` / `.claude/agents/sf-admin.md`: only lessons that
     apply to that subagent alone. Subagents do not load `.claude/rules/` by themselves
     (each definition tells its subagent which rule file to Read), so a lesson that also
     applies to the main agent goes in its rule file above, not here.
     Entries that only applied to this branch are dropped. Skip entries already present at
     their destination. If nothing is worth moving, say so and go to step 3.
2. Wait for the owner's approval; move the approved entries.
3. Empty `Current task`, `Current focus`, `Key decisions` and `Next steps`. Keep
   `Status: Complete`, `Date`, `Branch` and `Journal`: they show where the work was if the
   push fails, and Phase 1 of the next branch overwrites them.

Everything not moved stays in the branch's `NNN-decisions.md`. Before emptying, check that
each dropped entry is there, and append any that is missing.

If a new branch starts and `Key decisions` still has entries, Phase 1 runs this cleanup
before the first spec question.

## Creation order

- **Phase 1:** check that `status.md` is clean, then create the branch, the branch folder
  and `NNN-spec.md` (copied from template). Point `status.md` at the branch;
  `Status: In definition`. Fill the spec incrementally as points are settled.
- **Phase 2:** create `NNN-plan.md`, the `tasks/` folder with one `NN-<slug>.md` per task
  (all copied from templates), and an empty `NNN-decisions.md`, before any code.
- **Phase 3:** append to `NNN-decisions.md` AS decisions happen — not batched at the end.
  Move `Status` to `On review` / `Complete` per the rules above. The last task closes with
  the branch close cleanup.
