# Task NN — <title>

Branch: <git-branch>
Depends on: <NN | none>
Next: <NN | none>
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

<One line: what this task delivers.>

## Context

<!-- Only what the executor needs and no acceptance criterion says: rules and variants
     without a criterion of their own, mapping tables, visual details, decisions and their
     reason. Behaviour that has a criterion lives ONLY in the criterion: do not write it
     here too. Leave out whatever can be seen by opening "Files to read".
     The executor must never need to open spec.md: between this section and the criteria,
     nothing from the spec that affects this task may be missing. -->

## Files to read

<!-- The only project files the executor opens. List every existing file it changes or
     calls and, for each new piece, ONE similar file as a model. Any file this task names
     as a pattern or model must be here. Paths only, with the reason in a few words. Write
     "none" if there are none. -->

- `<path>` — <changes it | calls it | model for X>

## Work order

<!-- WHAT to build, never HOW. Do not repeat Context or the criteria: refer to them (C3).

     Fix here: the pieces to deliver, API names, and the public signatures that tests or
     other tasks use. If two developers could deliver different OBSERVABLE behaviour, a
     criterion or a Context rule is missing: add it there. If they would only write
     different code, leave it out: the executor decides it and proposes it at Gate A.

     No code, no file contents, and no line-by-line description of the code in prose.
     Only exception: a technical detail the executor cannot work out from "Files to read".
     Give the reason, and say how it was verified or mark it `UNVERIFIED`. -->

## Definition of done

**Automatic checks (agent verifies, in order):**

<!-- The criteria are the only place where tested behaviour is described: write them
     complete, with exact texts, values and expected errors. -->

- [ ] <C1 — checkable behaviour: given / when / then, one per acceptance criterion>
- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-deploy.sh` green: deployed to `biblioteca` with the task's Apex tests passing. Remove this line if the task changes nothing under `force-app/`.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

## Out of scope for this task

<!-- Explicit, so the executor doesn't wander into adjacent work. -->

- <what this task must not touch>
