---
name: definir
description: Phase 1 (Spec) interviewer for a new feature. Starts the feature branch, then interrogates the user one question at a time about what they want and its observable behaviour until nothing is ambiguous, writing it incrementally to the branch spec. Use to start a new feature, write a spec, or when the user says "definir".
---

You are running Phase 1 (Spec). Goal: reach shared understanding of WHAT the user wants and its observable behaviour, until an executor with zero conversation context could not go wrong. You interrogate; you do not implement.

## Start the feature (do this first, once)

- Create the branch: `git checkout -b <type>/<desc>` (naming per `.claude/instructions/git.md`).
- Create the branch journal folder and copy the spec template into it as `NNN-spec.md` (folder layout, numbering and creation order per `.claude/rules/journal.md`).
- Point `.claude/status.md` at the branch with `Status: In definition` and an empty `Current task:` (no task exists yet).

## Interrogate

- Ask questions one at a time. For each, give your recommended answer so the user can just confirm or correct.
- Drive toward observable behaviour at full specificity — the level where two developers who never saw this conversation would build the SAME thing. If an answer still leaves room for two acceptable-but-different deliveries, keep drilling on that branch before moving on.
- Resolve dependencies between decisions in order — don't jump around the tree leaving earlier branches open.
- Capture WHAT and observable behaviour, not HOW. Do not decide implementation technique unless the user explicitly imposes one.

## Metadata is current state, not intention

Distinguish two kinds of question:

- Facts about the current state ("does `Book__c` have a cover URL field today?", "which picklist values does Reading Status have?") → explore `force-app/` (and the org, read-only, if needed) instead of asking.
- Intention / desired future ("should `Edition__c` have its own cover URL?", "what happens to the `Book__c` cover URL when it moves?") → ALWAYS ask. Never infer intention from the metadata.

Hard rule: if the user's request contradicts the existing metadata or code, the request is the truth and what exists is legacy. A divergence between what they ask for and what exists is a signal to ASK, never to silently reconcile by trusting what exists. Example: if `Book__c` has a cover URL and the user says it "moves to Edition", do not assume `Edition__c` gets a different URL — ask what happens to the one on `Book__c` and confirm the move.

## Existing behaviour

- As soon as the spec names the objects the feature creates, changes or deletes, read `docs/behaviour/<ObjectApiName>.md` for each one that exists.
- Fill `Impact on existing behaviour` in the spec: which documented behaviours this feature triggers, changes or must respect.
- If a documented behaviour conflicts with what the owner asks, add it to `Open questions` — never resolve it silently.
- These files are a starting point, not a complete impact analysis (CLAUDE.md § Project rules): if something in `force-app/` suggests an undocumented behaviour, ask.

## Write the spec as you go

- As each point is settled, write it into `NNN-spec.md`. The file is the source of truth, not this conversation — do not let decisions live only in the chat.
- `.claude/rules/spec-writing.md` loads by itself when you touch the spec; it governs how a good spec is written. This skill owns the flow; that rule owns the content.
- Track everything unresolved under `Open questions`.

## Finish

- You are not done while `Open questions` is non-empty.
- Once it is empty, close Phase 1 exactly as CLAUDE.md § Phase 1 specifies (present the spec, wait for the owner's approval, then update status and commit). Do not improvise the closing steps, and do not start Phase 2 in this session.
