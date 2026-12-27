# `sf` CLI and gates — lessons

Durable lessons on running `sf` commands and the gates, moved from `status.md` (branches
001–010). How to run the gates themselves is in `.claude/instructions/gates.md`.

- `sf schema generate tab --directory` must end in `/tabs`; tab icon names live in the
  `sf` plugin source (`plugin-sobject/.../schema/generate/tab.js`).
- Retrieve-to-verify: `--output-dir` fails outside the project; use
  `--target-metadata-dir <scratchpad>/<dir> --unzip` instead, and never copy retrieved
  files into the project. Deploy warnings `<Name>__gvs ... not found in the local project`
  are harmless.
- `guard-bash.py` blocks any shell command whose text mentions a test class name (even a
  heredoc into the journal): read or write files that name tests with Read/Edit/Write.
- Never stop `scripts/gates/run-tests.sh` (or a deploy) once launched: killing the `sf` CLI
  does NOT cancel the validation in the org, and orphans queue up one behind another
  (branch 007). If one must be cancelled, the owner does it in Deployment Status.
- A deploy stuck in «Waiting for the org to respond» can be `Pending` in the org without
  showing in Deployment Status. Check it with
  `sf project deploy report --job-id <id> --target-org biblioteca` and cancel it with
  `sf project deploy cancel --job-id <id> --target-org biblioteca` (owner approves).
  Do not relaunch before cancelling: the new one queues behind it (branch 011). A real
  deploy runs no tests; only `run-red.sh` (dry-run) does.
- `run-red.sh` can exit 1 with `Status: Failed` while all its tests pass: the dry-run lists
  org coverage warnings below 75 % for classes whose tests did not run. Read the
  `Test Results Summary` (Passing / Failing), not the exit code. Never launch it twice in a
  row: the runs queue behind each other in the org (branch 011).
- `eslint.config.js` carries `settings.jest.version` (read from `jest/package.json`):
  without it Code Analyzer fails with `Unable to detect Jest version` on any LWC JS, because
  it swaps in its own `eslint-plugin-jest`. Detail in `docs/quality-gates.md` — branch 016.
- `run-deploy.sh` deploys only the changed `force-app` files and runs the changed tests
  plus `<Class>Test` of each changed class: a class covered only by a test with another
  name fails the 75 % per-class coverage unless that test changes too (branch 012).
- A `cd` (or `&&` with one) leaves the shell, and the subagents that inherit it, outside `/app/workspace`: `scripts/gates/*` is then not found and `test-writer` cannot run the red. Never use them; work with paths from `/app/workspace` — branch 022.
- `run-deploy.sh` does not print the coverage percentage of a class: the pre-push measures it
  (≥ 90 % per class). Do not report a coverage figure after the deploy — branch 020.
