---
name: replanear
description: Re-do the plan for a feature whose tasks collide, fail the gates, or were sliced wrong. Audits the spec first (the broken plan may be a symptom of a broken spec), fixes the spec by interviewing the owner if needed, then rebuilds the plan preserving already-done tasks.
disable-model-invocation: true
---

You are re-doing Phase 2 (Plan) for a feature that already exists. A broken plan can be a symptom of a broken spec, so diagnose before you rebuild. The spec stays valid unless you find otherwise.

Unlike Phase 3, you may read the spec, the plan, all task files, `force-app/` and the org (read-only), because this is a planning phase.

## Step 1 — Audit the spec

Read `NNN-spec.md` and judge it against `.claude/rules/spec-writing.md`. Look for:

- ambiguity (a requirement two developers could deliver differently),
- internal contradictions,
- clashes with the current metadata or code.

A clash with what exists is not automatically a spec error: it may be an intended change, since metadata is current state, not intention. That is the owner's call, not yours.

If the spec is sound, go to Step 3.

## Step 2 — Fix the spec, only if Step 1 found problems

Resolve it here, without sending the owner to another session. Interview the owner with the same mechanics as the `definir` skill (§ Interrogate and § Metadata is current state, not intention): one question at a time, each with your recommended answer. If the owner's intent contradicts what exists, the intent is the truth and what exists is legacy, so ask instead of reconciling silently.

Fold every resolution back into `NNN-spec.md` per `spec-writing.md`. This step isn't done while any ambiguity or unconfirmed assumption remains.

## Step 3 — Rebuild the plan

Once the spec is sound, rebuild the plan with the `planear` skill.

Preserve work already done. Tasks already `[x]` in `NNN-plan.md` are committed and deployed, so don't rewrite, reorder or delete them. Re-plan only the current and pending tasks, consistent with what already exists. Rewrite `NNN-plan.md` and the pending `tasks/NN-<slug>.md` files and leave the done ones untouched.

## Step 4 — Close

Close as `planear` § Close says, with one difference: `Current task:` points to the first pending task, not to `01`.
