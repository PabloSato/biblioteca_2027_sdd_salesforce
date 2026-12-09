---
paths:
  - ".claude/journal/**/*-spec.md"
---

# Writing a good spec

How to fill `NNN-spec.md` well. This file owns only the content rules — not the flow that
produces it. Use the structure of `.claude/templates/journal/spec-template.md`.

## The bar

The spec is done when an executor with zero conversation context could build the feature
and get it right. Every requirement is written at that level or it is not written yet.

## Requirements — observable behaviour

- Describe WHAT the user observes, not HOW it is built. State each behaviour in full, at the
  level of detail that must survive into a work order.
- Two-developer test: if two developers who never saw the conversation could each deliver
  something the owner would accept, the requirement is underspecified — add detail until
  only one correct delivery is possible.
- Do NOT prescribe implementation technique unless the owner explicitly imposed one.
- Do NOT include file paths or code snippets — they go stale. Describe behaviour and
  contracts, not the code that will implement them.
- Salesforce API names (objects, fields, relationships, picklist values) ARE contract, not
  code: write them in the spec once the owner has decided them. Never invent one.

## Assumptions go to Open questions

- Whenever you fill a gap the owner did not explicitly confirm, do NOT bury the assumption
  in the requirement as if it were decided. Record it under `Open questions` so the owner
  must confirm it.
- The spec is NOT approvable while `Open questions` is non-empty. Every entry there must be
  resolved and folded into the sections above before approval.

## Scope

- `In scope` and `Out of scope` are both explicit. Out of scope is not optional filler — it
  is what stops Phase 2 from drifting into building things nobody asked for.

## Goal

- One short paragraph naming the destination in the owner's terms: the single statement
  that, if any later task contradicts it, the task is wrong.
