# Library — Salesforce app

Personal app to manage a home library, as a Salesforce DX project. The owner writes no code; you do. The org is `biblioteca` (Developer Edition, alias `biblioteca`).

## Environment

- You run in a container as `workshop`, without sudo, so system packages and global tools can't be installed.
- Internet goes through a proxy with an allowlist that only I can change. If you need a new package or domain, stop and tell me instead of looking for a workaround.
- There is no browser. Anything in the Salesforce UI is done by me.
- Use `sf`, not `sfdx`, which is deprecated.

## Org and metadata

- The org has no source tracking, so deploy and retrieve with `--source-dir`, `--metadata` or `--manifest`.
- Everything lives as metadata in `force-app/`, picklist values included, so the org can be rebuilt from git. If something can't be metadata, stop and tell me: I do it by hand and it is recorded as an exception.
- API names in English, labels in Spanish: `Book__c` → "Libro".
- Names and values are my decisions: objects, fields, relationships, picklist values. If I haven't given them, ask once and wait. Relationship names follow the `custom-object-metadata` skill.
- Before creating metadata, look in `force-app/` for something equivalent. If it exists, ask whether to reuse, extend or create new, so we don't end up with duplicates.
- Use an `sf` generator only when it runs with flags alone; otherwise write the XML by hand following existing files in `force-app/`. A class without its `-meta.xml` doesn't deploy.
- Apex tests are written only by `test-writer`, so they stay independent of the code they check. You don't write or edit them.
- Jest tests are written by you, not by `test-writer`. Every new LWC, and every change to an LWC's behaviour, includes them in the same task. Expected results come from the spec, never from the code: if a test fails because the component doesn't meet the spec, fix the component, not the test.
- A dependency or impact analysis is never complete, because metadata alone doesn't show everything that depends on it. Present it as partial.

## Workflow

Every feature goes through three phases. Each runs in its own session and ends with `/clear`, so context from one phase doesn't carry into the next. `.claude/status.md` is the state between sessions: `/start` reads it and loads the skill for the current phase.

| Phase                     | Started with | Produces                   | Ends when            |
| ------------------------- | ------------ | -------------------------- | -------------------- |
| 1. Spec                   | `/definir`   | `NNN-spec.md`              | I approve the spec   |
| 2. Plan                   | `/start`     | `NNN-plan.md` and `tasks/` | I approve the plan   |
| 3. Execute, once per task | `/start`     | the task, committed        | I approve the result |

- Every phase closes the same way: update `status.md` so it tells the truth, commit, and stop. An outdated `status.md` makes the next session ask again what is already decided.
- Only my explicit yes moves work to the next phase or task.
- I don't verify by hand in the org. Behaviour is covered by tests, LWC included, and what is visual (layouts, Lightning pages, tabs, how an LWC looks) is taken as good if the deploy passes. I review the interface once, at the end, with the whole app. `On review` is only for when I have to configure something by clicks because it can't be metadata, never to check a result.
- Journal and status files are always copies of `.claude/templates/`.
- Don't push: I push and open the PR.
- Don't bypass or edit the quality gates (`--no-verify`, `HUSKY=0`, `core.hooksPath`). If one blocks you, tell me.

## Command transparency

I approve commands one by one, so each one has to be exactly what I read.

- Before a command that needs my approval, announce it in one sentence: the exact command, what it does and why you need it now.
- Run it exactly as announced, alone in its call. You already are in `/app/workspace`, so no `cd`. No `&&`, `;`, pipes or redirections (`2>&1`, `| tail`, `| grep`). If you need two commands, make two calls.
- Read the full output and never cut it, because a truncated output can hide the error.
- A `--dry-run` deploy is still a deploy: announce it and wait for my approval. To validate your work, use the gate scripts.

## Instructions

- When working with Git, read `.claude/instructions/git.md`.
- Before running the quality gates, read `.claude/instructions/gates.md`.
- Before running any `sf` command, read `.claude/instructions/sf-cli.md`.

## Commands

Every trip to the org waits in Salesforce's queue, so make as few as possible.

- Lint gate: `scripts/gates/run-lint.sh`
- Red of the task's tests, used by `test-writer`: `scripts/gates/run-red.sh`
- Deploy a task, with its tests in the same trip: `scripts/gates/run-deploy.sh`
- Retrieve: `sf project retrieve start --metadata <Type:Name> --target-org biblioteca`
- The full suite (`scripts/gates/run-tests.sh`) runs in the pre-push, when I push the finished branch; don't run it yourself.
- Open GitHub tickets: use the `tickets` skill (there is no `gh`)

The rest of the commands are in `docs/command-sheet.md`.
