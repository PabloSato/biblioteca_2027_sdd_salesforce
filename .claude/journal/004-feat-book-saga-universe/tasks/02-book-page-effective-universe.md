# Task 02 — Effective universe, «Saga y universo» section on the Libro page, «Cómic» label

Branch: feat/book-saga-universe
Depends on: 01 (`Book__c.Saga__c`, `Saga_Number__c`, `Universe__c`)
Next: 03
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

Add the formula field «Universo efectivo» to `Book__c`, show the saga/universe fields on
the Libro page in a new section «Saga y universo», relabel `Is_Comic__c` to «Cómic», and
give `LibraryManager` read access to the formula.

## Context (spec slice)

- Task 01 delivered on `Book__c`: `Saga__c` (lookup «Saga»), `Saga_Number__c` («Nº en la
  saga», Number 6,2), `Universe__c` (lookup «Universo», only for books without saga) and
  the system key `Unique_Key__c` («Clave única»), with the save rules in `BookTrigger` →
  `BookHandler`. `Saga__c` has a lookup `Universe__c` («Universo»).
- **Universo efectivo** (`Effective_Universe__c`) — text formula with HYPERLINK showing the
  universe name and linking to its record. If the book has a saga: the saga's universe
  (empty if the saga has no universe). If it has no saga: the book's own universe. If there
  is none: empty. The visible text is only the universe name; the link goes to the universe
  record and opens in the same tab (`_self`), like clicking a lookup. Being a formula, it
  always reflects the current state: if the saga's universe or the universe's name
  changes, the book shows it changed without being edited.
- **`Is_Comic__c` label:** changes from «Es cómic» to «Cómic» (with accent). API name, type
  (checkbox) and default (unchecked) do not change; it stays where it is in the layout.
- **Libro page:** new section **«Saga y universo»**, one column, right below the
  «Información» section, with these fields in this order: Saga (editable), Nº en la saga
  (editable), Universo (editable), Universo efectivo (read only). None is required in the
  layout: the number's requirement comes from the save rules. `Unique_Key__c` does not
  appear in the layout (as in `Room__c`). The rest of the layout does not change.
- **Permissions (`LibraryManager`):** `Book__c.Effective_Universe__c` read only. Object
  permissions do not change.
- No Apex changes in this task (formula, label, layout and permissions only), so there are
  no Apex tests for `test-writer`.

## Work order

### 1. Fields — by `sf-admin`

The owner approved `sf-admin` for declarative metadata (status.md → Key decisions:
`sf-admin verdict (task 01): yes`). Invoke the Agent tool with `subagent_type: sf-admin`
and **exactly** the assignment below (verbatim). When it returns, read every file and
compare it with the assignment element by element; list every difference at Gate B. If
something is wrong or missing, STOP and report to the owner — do not fix it yourself.

> On the existing object `Book__c` in `force-app/main/default/objects/Book__c/fields/`:
> create one formula field and change one label. Nothing else: no other fields, objects,
> layouts or permission sets.
>
> 1. Create `Effective_Universe__c.field-meta.xml`: `label` «Universo efectivo», `type`
>    Text, `formulaTreatBlanksAs` BlankAsBlank, `externalId` false, `required` false,
>    `unique` false, `trackTrending` false, and `formula` exactly (XML-escape `&` and `"`
>    as needed):
>
>    ```
>    IF(
>      NOT(ISBLANK(Saga__c)),
>      IF(
>        ISBLANK(Saga__r.Universe__c),
>        "",
>        HYPERLINK("/" & Saga__r.Universe__c, Saga__r.Universe__r.Name, "_self")
>      ),
>      IF(
>        ISBLANK(Universe__c),
>        "",
>        HYPERLINK("/" & Universe__c, Universe__r.Name, "_self")
>      )
>    )
>    ```
>
> 2. In `Is_Comic__c.field-meta.xml` change only `label` from «Es cómic» to «Cómic». Do not
>    touch any other element.
>
> Use the XML element order of the existing files in `force-app/main/default/objects/`.
> Report the files you created or modified.

### 2. Layout `Book__c-Book Layout`

Edit `force-app/main/default/layouts/Book__c-Book Layout.layout-meta.xml`: add a second
`layoutSections`, placed right after the existing «Información» section, with
`customLabel` true, `detailHeading` true, `editHeading` true, `label` «Saga y universo»,
`style` OneColumn and one `layoutColumns` holding, in this order: `Saga__c` (`Edit`),
`Saga_Number__c` (`Edit`), `Universe__c` (`Edit`), `Effective_Universe__c` (`Readonly`).
Do not add `Unique_Key__c`. Do not change anything else (the «Información» section, the
«Autores» related list and the `show…` flags stay as they are).

### 3. Permission set `LibraryManager`

`fieldPermissions` `Book__c.Effective_Universe__c`: readable `true`, editable `false`.
Alphabetical inside the group; do not touch other entries.

### 4. Deploy

`sf project deploy start --source-dir force-app --target-org biblioteca` (owner approves).

### 5. Automatic check of the formula (no data left in the org)

After the deploy, announce and run (owner approves) one anonymous Apex script with
`sf apex run --file <scratchpad>/effective-universe-check.apex --target-org biblioteca`.
The script starts with `Savepoint sp = Database.setSavepoint();`, ends with
`Database.rollback(sp);` (also in a `finally`), and checks with `System.assert` + message:

- Universe U «Comprobación U1» and saga S in U; book B1 in S with number 1 → B1's
  `Effective_Universe__c` contains `U.Id` (15 or 18 chars: check the first 15), the text
  `Comprobación U1` and `_self`.
- Book B2 without saga with own universe U2 «Comprobación U2» → contains U2's Id and name.
- Book B3 with neither saga nor universe, and book B4 in a saga without universe → value
  null/blank.
- Change S's universe to U2, re-query B1 → now contains U2's Id and name (no edit of B1).
- Rename U2 to «Comprobación U2b», re-query B2 → contains «Comprobación U2b».

Paste the script output at Gate B. If any assertion fails, STOP and report to the owner.

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] `Effective_Universe__c` and the `Is_Comic__c` label created by `sf-admin` exactly as
      assigned; its report and every difference listed at Gate B.
- [ ] Layout diff shows only the new «Saga y universo» section with the four fields in
      order and their behaviours; `Unique_Key__c` absent.
- [ ] `LibraryManager` gives `Effective_Universe__c` read only (file diff shown).
- [ ] The anonymous Apex check passes all cases (saga with universe, own universe, none,
      saga without universe, saga universe changed, universe renamed) and left no data.
- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-tests.sh` green (Apex tests in the org, ≥ 90 % per class; Jest if LWC).
- [ ] Deployed to `biblioteca` with no errors.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

**Owner verification (only if the behaviour can only be seen in the org or is configured by clicks):**

- [ ] The Libro page shows, right below «Información», the section «Saga y universo» with
      Saga, Nº en la saga, Universo (editable) and Universo efectivo (read only), in that
      order; no Clave única anywhere.
- [ ] Universo efectivo shows correctly in the three cases: book with a saga that has a
      universe (shows the saga's universe), book without saga with own universe (shows its
      universe), book with neither (empty). Only the universe name is visible, and clicking
      it opens the universe in the same tab.
- [ ] The checkbox now reads «Cómic», in the same place, unchecked by default.

<!-- If the owner-verification list is non-empty: after Gate B, set status.md to
     `On review` and STOP. Do NOT tick this task or advance the pointer until the owner
     confirms. "No, more X" reopens THIS task — never a new one. -->

## Out of scope for this task

- Save rules, `Unique_Key__c` logic, `BookHandler` / `BookTrigger` (task 01, done).
- Delete blocks and «Libros» related lists on Saga / Universo (task 03).
- Showing on the Universo page the books that belong to it through their sagas.
- Any other change to the Libro layout, to `Saga__c` or `Universe__c`.
- `docs/behaviour/` (task 04).

## Owner verification — feedback

- 2026-12-11 (round 1): **NOT OK.** On the Libro detail page (record «Demo2») only the
  «Información» section shows; no «Saga y universo» section, and the checkbox still reads
  «Es cómic». The new-record form DOES show Saga and Universo. Screenshot:
  `Captura de pantalla 2026-12-11 a las 13.06.30.png` (project root, not committed).
  Task reopened; cause not yet diagnosed.
- 2026-12-11 (round 2): **OK.** Cause of round 1 was the Lightning browser cache: after a
  hard reload (Cmd + Shift + R) the page shows the «Saga y universo» section and the
  «Cómic» label as specified. The owner confirmed the task. The owner is not convinced by
  having both «Universo» and «Universo efectivo» on the page and will redefine it in a new
  session; that is outside this task.
