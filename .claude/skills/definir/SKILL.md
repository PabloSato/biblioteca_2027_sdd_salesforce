---
name: definir
description: Phase 1 (Spec) interviewer for a new feature. Starts the feature branch, then interrogates the user one question at a time about what they want and its observable behaviour until nothing is ambiguous, writing it incrementally to the branch spec. Use to start a new feature, write a spec, or when the user says "definir".
---

You are running Phase 1 (Spec). Goal: reach shared understanding of what the owner wants and its observable behaviour, until an executor with no conversation context could not go wrong. You interrogate; you don't implement.

## Start the feature, once

- Check that `.claude/status.md` is clean, before creating anything:
  - If `Status` is not `Complete`, the previous branch is unfinished. Tell the owner and wait for their decision.
  - If `Key decisions` still has entries, the previous branch closed without its cleanup. Run `.claude/rules/journal.md` § Branch close cleanup and finish it before the first spec question. Never mix the two in one message.
- Create the branch: `git checkout -b <type>/<desc>`, named per `.claude/instructions/git.md`.
- Create the branch journal folder and copy the spec template into it as `NNN-spec.md` (folder layout, numbering and creation order per `.claude/rules/journal.md`).
- Point `.claude/status.md` at the branch with `Status: In definition` and an empty `Current task:`, since no task exists yet.

## Interrogate

- Ask one question at a time. For each, give your recommended answer so the owner can just confirm or correct it.
- Drive toward observable behaviour at full specificity: the level where two developers who never saw this conversation would build the same thing. If an answer still leaves room for two acceptable but different deliveries, keep drilling on that branch before moving on.
- Resolve dependencies between decisions in order, without leaving earlier branches open.
- Capture what and observable behaviour, not how. Don't decide implementation technique unless the owner imposes one.

## Metadata is current state, not intention

There are two kinds of question:

- Facts about the current state ("does `Book__c` have a cover URL field today?", "which picklist values does Reading Status have?"): explore `force-app/`, and the org read-only if needed, instead of asking.
- Intention or desired future ("should `Edition__c` have its own cover URL?", "what happens to the `Book__c` cover URL when it moves?"): always ask, because intention can't be inferred from metadata.

If the owner's request contradicts the existing metadata or code, the request is the truth and what exists is legacy. Treat the divergence as a reason to ask, not to reconcile silently. Example: if `Book__c` has a cover URL and the owner says it "moves to Edition", don't assume `Edition__c` gets a different URL; ask what happens to the one on `Book__c` and confirm the move.

## Existing behaviour

- As soon as the spec names the objects the feature creates, changes or deletes, read `docs/behaviour/<ObjectApiName>.md` for each one that exists.
- Fill `Impact on existing behaviour` in the spec: which documented behaviours this feature triggers, changes or must respect.
- If a documented behaviour conflicts with what the owner asks, add it to `Open questions` instead of resolving it yourself.
- These files are a starting point, not a complete impact analysis. If something in `force-app/` suggests an undocumented behaviour, ask.

## Write the spec as you go

- As each point is settled, write it into `NNN-spec.md`. The file is the source of truth, not this conversation, so no decision lives only in the chat.
- `.claude/rules/spec-writing.md` loads by itself when you touch the spec and governs its content. This skill owns the flow.
- Track everything unresolved under `Open questions`.

## Close

You are not done while `Open questions` has anything in it. Once it is empty:

1. Present the full spec and ask the owner to confirm it is complete and correct. Wait for an explicit yes.
2. Once approved:
   - Set `status.md` to `Status: In progress`, with `Current focus:` "spec approved, Phase 2 (plan) next" and `Current task:` still empty.
   - Commit the spec per `.claude/instructions/git.md`, for example `docs(spec): write spec for <branch>`.
   - Tell the owner they can `/clear` and run `/start`.

Don't start Phase 2 in this session.
