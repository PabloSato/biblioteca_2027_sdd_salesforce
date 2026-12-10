# Task 05 — Saga tab icon: Diamond

Branch: feat/catalog-base-objects
Depends on: 04 (the Saga tab exists)
Next: 06
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

Change the icon of the "Sagas" tab from `Custom67: Gears` to `Custom8: Diamond`.

## Context (spec slice)

- Tabs: one per object, labelled with the plural ("Colecciones", "Sagas", "Universos"),
  reachable from the App Launcher. No custom app.
- Tab icons (owner-verified in the org), each taken from Salesforce's standard custom-tab
  icon set: Collection → `Custom55: Books`; Saga → `Custom8: Diamond` (owner's choice,
  replacing the earlier `Custom67: Gears`; the standard set has no chain-links icon);
  Universe → `Custom68: Globe`.
- Everything as metadata in `force-app/`; nothing is configured by clicks in Setup.

Current state: `force-app/main/default/tabs/Saga__c.tab-meta.xml` exists (created in task 04) with `<motif>Custom67: Gears</motif>`. `Custom8: Diamond` is listed in the `sf` plugin's
motif table (`plugin-sobject/lib/commands/schema/generate/tab.js`).

## Work order

1. In `force-app/main/default/tabs/Saga__c.tab-meta.xml`, replace the value of `<motif>`
   with exactly `Custom8: Diamond`. Change nothing else in that file. This is a modification
   of an existing file, so no generator is used.
2. Do not touch the Collection or Universe tabs, the object, the layout, the permission set
   or any Apex.
3. Deploy only that file:
   `sf project deploy start --source-dir force-app/main/default/tabs/Saga__c.tab-meta.xml --target-org biblioteca`
   (the owner approves the deploy).
4. Retrieve-to-verify:
   `sf project retrieve start --metadata CustomTab:Saga__c --target-org biblioteca --target-metadata-dir <scratchpad>/tab-check --unzip`
   and confirm the retrieved `motif` is `Custom8: Diamond`.

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] Given the local tab file, when read, then `<motif>` is `Custom8: Diamond` and the rest
      of the file is unchanged (`git diff` shows only that line).
- [ ] Given the deploy, when the tab is retrieved from `biblioteca`, then its `motif` is
      `Custom8: Diamond`.
- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-tests.sh` green (Apex tests in the org, ≥ 90 % per class; Jest if LWC).
- [ ] Deployed to `biblioteca` with no errors.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

**Owner verification (only if the behaviour can only be seen in the org or is configured by clicks):**

- [ ] In the org, the "Sagas" tab (App Launcher, and the tab itself) shows the diamond icon.
      Colecciones (books) and Universos (globe) are unchanged.

## Out of scope for this task

- Any custom Lightning app or navigation change (explicitly dropped by the owner).
- Icons of the Collection and Universe tabs.
- Any other metadata, Apex or documentation.
