# Quality gates

Run the gates exactly like this, from `/app/workspace`, one command per call:

    scripts/gates/run-lint.sh
    scripts/gates/run-red.sh
    scripts/gates/run-deploy.sh

- `run-red.sh` is only for the red of the task's tests. `run-deploy.sh` is a real deploy that also checks the green: it needs the owner's approval.
- Never run `run-tests.sh`: the full suite runs in the pre-push, when the owner pushes the finished branch.
- Nothing before or after: no `cd`, no `./`, no `2>&1`, no pipes (`| tail`, `| head`), no redirections, no `;` or `&&`.
- Any other command that mentions `scripts/gates` is blocked by the `guard-bash.py` hook. If it blocks you, you deviated from this file: stop and report it. Do not look for a workaround.
- Never modify anything under `scripts/gates/`, and never touch it through the shell; to read a gate, use the Read tool.
