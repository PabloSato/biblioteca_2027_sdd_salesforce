---
name: start
description: Resume work after a /clear. Reads .claude/status.md and continues exactly where the branch left off — no need to re-explain context. Use at the start of any session, or when the user says "start", "go", "sigue", or "lee el status".
---

Resume the branch from its persisted state. Read `.claude/status.md` first, then route:

- **Status `In definition`** → Phase 1 isn't finished. Continue per CLAUDE.md § Phase 1
  (use the `definir` flow). Do not start over — the spec already exists, keep filling it.
- **Status `In progress`, `Current task:` empty** → spec approved, plan not written yet.
  Do Phase 2 per CLAUDE.md § Phase 2 (write plan + tasks from `NNN-spec.md`).
- **Status `In progress`, `Current task:` set** → execute that one task per CLAUDE.md
  § Phase 3. Read ONLY status + that task file (+ any triggered instruction file).
  Before Gate A, check the task is self-sufficient: list anything ambiguous, missing or
  contradictory (names, values, behaviour, acceptance criteria). If there is anything,
  report it and stop — do not fill gaps with assumptions. If there is nothing, say so
  explicitly and go to Gate A.
- **Status `On review`** → do NOT implement. The previous task awaits the owner's verdict.
  Report what needs verifying and stop. When the owner confirms it's OK, close the task
  per CLAUDE.md § Phase 3 (mark it `[x]`, update `NNN-decisions.md` and `status.md`, commit).
  If the owner reports a problem, record it in the task file and stop.
- **Status `Complete`** → the branch is done. Say so, and remind the owner to push and open
  the PR; don't invent new work.
- **No `.claude/status.md`, or no active branch** → there is no work in progress. Say so
  and suggest `/definir` to start a new feature; don't invent work.

Follow the read-set limits in CLAUDE.md § Phase 3: on an execute turn, do not read the
plan, the spec, other tasks, or the decisions log. Trust the status pointer.
