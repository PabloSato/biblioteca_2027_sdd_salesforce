# Task NN — <title>

Branch: <git-branch>
Depends on: <NN | none>
Next: <NN | none>
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

<One line: what this task delivers.>

## Context (spec slice)

<!-- The slice of the spec this task needs, embedded IN FULL. The executor reads ONLY this
     file — it must never need to open spec.md. Copy the relevant observable behaviour
     verbatim; do not summarise it into a title. -->

## Work order

<!-- WHAT to build, at full specificity: the owner's described behaviour, complete, with
     nothing left to the executor's choice. If two developers who never saw the spec could
     each deliver something different and both plausible, this section is underspecified —
     add detail until only one correct delivery is possible.
     Do NOT prescribe implementation technique unless the spec explicitly required one. -->

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] <checkable behaviour: given / when / then, one per acceptance criterion>
- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-deploy.sh` green: deployed to `biblioteca` with the task's Apex tests passing. Remove this line if the task changes nothing under `force-app/`.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

**Owner verification (only if the behaviour can only be seen in the org or is configured by clicks):**

- [ ] <what the owner confirms in the org, in the browser>

<!-- If the owner-verification list is non-empty: after Gate B, set status.md to
     `On review` and STOP. Do NOT tick this task or advance the pointer until the owner
     confirms. "No, more X" reopens THIS task — never a new one. -->

## Out of scope for this task

<!-- Explicit, so the executor doesn't wander into adjacent work. -->

- <what this task must not touch>
