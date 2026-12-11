# Task 03 — Libro: «Universo propio» with help text, and the effective universe labelled «Universo»

Branch: feat/book-saga-universe
Depends on: 01 (`Book__c.Universe__c`), 02 (`Book__c.Effective_Universe__c`)
Next: 04
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

Relabel two `Book__c` fields so the Libro page reads clearly: the editable lookup
`Universe__c` becomes «Universo propio» with a help text, and the formula
`Effective_Universe__c` becomes «Universo».

## Context (spec slice)

- Task 01 delivered `Book__c.Universe__c`: lookup to `Universe__c`, label «Universo»,
  relationship `Books` with relationship label «Libros», delete constraint Restrict, no
  help text. Only for books without saga: `BookHandler` rejects a book with saga and own
  universe with «Un libro de una saga toma el universo de su saga: deja vacío el universo
  del libro.» on `Universe__c`.
- Task 02 delivered `Book__c.Effective_Universe__c`: text formula with HYPERLINK, label
  «Universo efectivo», no help text. Saga's universe if the book has a saga (empty if the
  saga has none), else the book's own universe, else empty; link opens with `_self`.
- Task 02 also added the section «Saga y universo» to `Book__c-Book Layout` with, in this
  order: `Saga__c` (Edit), `Saga_Number__c` (Edit), `Universe__c` (Edit),
  `Effective_Universe__c` (Readonly).
- **Owner decision (re-planning, 2026-12-11):** having «Universo» and «Universo efectivo»
  side by side was confusing. Both fields stay (the logic needs both), only their labels
  change:
  - `Universe__c` → label **«Universo propio»**, help text exactly
    **`Solo para libros sin saga: un libro de una saga toma el universo de su saga`**
    (verbatim: no final full stop).
  - `Effective_Universe__c` → label **«Universo»**, no help text.
  - API names, types, formula, lookup target, relationship name and relationship label
    («Libros»), delete constraint, required flags, layout (fields and order), permission
    set and Apex do **not** change. The error message on `Universe__c` does not change; it
    now shows under the field «Universo propio».
- A Lightning record page with conditional fields (one single «Universo» depending on
  whether the book has a saga) is out of this branch: the owner will do it later together
  with the pages of the other objects.
- No Apex changes, so no tests for `test-writer`.

## Work order

### 1. Fields — by `sf-admin`

The owner approved `sf-admin` for declarative metadata (status.md → Key decisions:
`sf-admin verdict (task 01): yes`). Invoke the Agent tool with `subagent_type: sf-admin`
and **exactly** the assignment below (verbatim). When it returns, read both files and
compare them with the assignment element by element; list every difference at Gate B. If
something is wrong or missing, STOP and report to the owner — do not fix it yourself.

> On the existing object `Book__c` in `force-app/main/default/objects/Book__c/fields/`,
> change two existing fields. Nothing else: no other fields, objects, layouts or
> permission sets.
>
> 1. In `Universe__c.field-meta.xml`: change `label` from «Universo» to «Universo propio»,
>    and add `inlineHelpText` with exactly
>    `Solo para libros sin saga: un libro de una saga toma el universo de su saga` (no
>    final full stop), placed right after `deleteConstraint` and before `label` (standard
>    `CustomField` element order). Do not touch any other element (`deleteConstraint`,
>    `referenceTo`, `relationshipLabel`, `relationshipName`, `required`, `trackTrending`,
>    `type` stay as they are).
> 2. In `Effective_Universe__c.field-meta.xml`: change only `label` from «Universo
>    efectivo» to «Universo». Do not touch any other element (the `formula` stays
>    byte-for-byte identical); do not add `inlineHelpText`.
>
> Report the files you modified.

### 2. Deploy

`sf project deploy start --source-dir force-app --target-org biblioteca` (owner approves).
If the deploy rejects the two fields sharing or swapping the label «Universo», STOP and
report the exact error to the owner; do not rename anything else.

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] `git diff` of `Universe__c.field-meta.xml` shows only the new `label` «Universo
      propio» and the added `inlineHelpText` with the exact text, in the stated position.
- [ ] `git diff` of `Effective_Universe__c.field-meta.xml` shows only the `label` change to
      «Universo»; formula unchanged; no `inlineHelpText`.
- [ ] No other file under `force-app/` changed (`git status`); `sf-admin` report and every
      difference listed at Gate B.
- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-tests.sh` green (Apex tests in the org, ≥ 90 % per class; Jest if LWC).
- [ ] Deployed to `biblioteca` with no errors.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

**Owner verification (only if the behaviour can only be seen in the org or is configured by clicks):**

Before verifying, hard-reload the page (Cmd + Shift + R): Lightning caches labels.

- [ ] On a Libro, the section «Saga y universo» shows, in this order: Saga, Nº en la saga,
      Universo propio (editable), Universo (read only, the universe name as a link). No
      field is called «Universo efectivo» any more.
- [ ] «Universo propio» shows the help icon with exactly «Solo para libros sin saga: un
      libro de una saga toma el universo de su saga»; «Universo» has no help icon.
- [ ] «Universo» still shows the right value: the saga's universe for a book with saga, the
      own universe for a book without saga, empty with neither.
- [ ] Saving a book with a saga and a «Universo propio» shows «Un libro de una saga toma el
      universo de su saga: deja vacío el universo del libro.» under «Universo propio».

<!-- If the owner-verification list is non-empty: after Gate B, set status.md to
     `On review` and STOP. Do NOT tick this task or advance the pointer until the owner
     confirms. "No, more X" reopens THIS task — never a new one. -->

## Out of scope for this task

- Any change to the formula, the save rules, `BookHandler` / `BookTrigger` or the tests.
- The layout `Book__c-Book Layout` (fields and order stay as they are), the permission set
  `LibraryManager`, any other field label.
- A Lightning record page / Dynamic Forms for Libro (owner: later, with the other objects).
- Delete blocks and «Libros» related lists on Saga / Universo (task 04).
- `docs/behaviour/` (task 05).
