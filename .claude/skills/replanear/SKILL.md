---
name: replanear
description: Re-do the plan for a feature whose tasks collide, fail the gates, or were sliced wrong. Audits the spec first (the broken plan may be a symptom of a broken spec), fixes the spec by interviewing the owner if needed, then rebuilds the plan preserving already-done tasks.
disable-model-invocation: true
---

You are re-doing **Phase 2 (Plan)** for a feature that already exists. A broken plan can be
a symptom of a broken spec, so you **diagnose before you rebuild**. The spec stays valid
unless you find otherwise. Invoked manually only — never auto-triggered.

Unlike a Phase 3 executor, you MAY read the spec, the plan, all task files, `force-app/`
and the org (read-only) — this is a planning phase, not an execution turn.

## Step 1 — Audit the spec

Read `NNN-spec.md` and judge it against `.claude/rules/spec-writing.md`. Look for:

- ambiguity (a requirement two developers could deliver differently),
- internal contradictions,
- clashes with the current metadata or code.

A clash with what exists is **NOT automatically a spec error** — it may be an intended
change (metadata is current state, not intention). Never decide that yourself.

If the spec is sound, go to Step 3.

## Step 2 — Fix the spec (only if Step 1 found problems)

Do NOT hand this back to the owner as a separate session — resolve it here. Interview the
owner using the **same mechanics as the `definir` skill** (§ Interrogate and § Metadata is
current state, not intention): one question at a time, each with your recommended answer,
and the hard rule — if the owner's intent contradicts what exists, the intent is the truth
and what exists is legacy; ASK, never silently reconcile.

Fold every resolution back into `NNN-spec.md` per `spec-writing.md`. You are not done with
this step while any ambiguity or unconfirmed assumption remains.

## Step 3 — Rebuild the plan

Only once the spec is sound. Rebuild per **CLAUDE.md § Phase 2**, applying the vertical-slice
rule: each task cuts through every layer a behaviour touches (metadata + Apex + tests + LWC)
and passes the gates on its own — never a "metadata task" + "Apex task" + "test task" split.

**Preserve work already done.** Tasks already `[x]` in `NNN-plan.md` are committed and
deployed: do not rewrite, reorder, or delete them. Re-plan only the current and pending
tasks forward, so the new plan is consistent with what already exists. Rewrite
`NNN-plan.md` and the pending `tasks/NN-<slug>.md` files; leave the done ones untouched.

## Step 4 — Close

Close exactly as CLAUDE.md § Phase 2 specifies: present the rebuilt plan, wait for the
owner's affirmative reply, then update `status.md` (`Current task:` → the first pending
task) and commit. Then the owner can `/clear` and resume Phase 3.
