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
