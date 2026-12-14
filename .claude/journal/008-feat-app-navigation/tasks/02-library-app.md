# Task 02 — Lightning app «Biblioteca» (`Library`)

Branch: feat/app-navigation
Depends on: 01 (the six list-internal tabs are already gone; this app never references them)
Next: 03
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

Create the Lightning app `Library` («Biblioteca») with the 12 tabs in the spec's order and
make it visible through the permission set `LibraryManager`.

## Context (spec slice)

- The owner navigates the whole library from a Lightning app «Biblioteca»: one tab per
  top-level object; from each record they reach all its children through related lists.
- A Lightning app exists with API name `Library`, label «Biblioteca» and description
  «Gestión de la biblioteca personal», standard navigation (not console) — owner decision.
- Standard Salesforce branding: no logo and no own colour. No utility bar.
- Its tabs, in this order and only these (no Home tab): Libros (`Book__c`), Autores
  (`Author__c`), Ediciones (`Edition__c`), Copias (`Copy__c`), Sagas (`Saga__c`), Universos
  (`Universe__c`), Colecciones (`Collection__c`), Listas (`Book_List__c`), Casas
  (`House__c`), Habitaciones (`Room__c`), Estanterías (`Bookcase__c`), Baldas
  (`Shelf__c`). The 12 tabs already exist in `force-app/main/default/tabs/`: none is
  created, none is changed (they keep their current icon; Libros and Colecciones share the
  «Books» icon — accepted).
- The user cannot personalise the navigation bar (cannot add or remove tabs).
- Visible to whoever has the permission set `LibraryManager` — not through profiles. The
  owner's user (alias `biblioteca`) already has `LibraryManager` assigned (checked
  2026-12-14): no `sf org assign permset`.
- Owner decision (Phase 2): the app is available on desktop AND phone.
- Not decided by the spec and therefore left at the platform default: temporary tabs for
  objects outside the nav bar (`isNavAutoTempTabsDisabled` = `false`) and tab persistence
  (`isNavTabPersistenceDisabled` = `false`). Presented to the owner with the plan.
- Constraints: everything as metadata in git; the org has no source tracking. No
  `On review` in this branch.
- Metadata: there is no non-interactive `sf` generator for a Lightning app → hand-write the
  XML at its standard path and validate by deploy (owner decision).
- Retrieve-to-verify: use `--target-metadata-dir <scratchpad>/<dir> --unzip` (never
  `--output-dir`), and never copy retrieved files into the project.
- Run the gates exactly as `.claude/instructions/gates.md` says.

## Work order

No Apex, no tests, no sf-admin. The main agent does every step.

1. **Create** `force-app/main/default/applications/Library.app-meta.xml` with exactly this
   content (no `brand`, no `logo`, no `utilityBar`, no `actionOverrides`, no
   `profileActionOverrides`, no `setupExperience`):

   ```xml
   <?xml version="1.0" encoding="UTF-8" ?>
   <CustomApplication xmlns="http://soap.sforce.com/2006/04/metadata">
       <description>Gestión de la biblioteca personal</description>
       <formFactors>Small</formFactors>
       <formFactors>Large</formFactors>
       <isNavAutoTempTabsDisabled>false</isNavAutoTempTabsDisabled>
       <isNavPersonalizationDisabled>true</isNavPersonalizationDisabled>
       <isNavTabPersistenceDisabled>false</isNavTabPersistenceDisabled>
       <label>Biblioteca</label>
       <navType>Standard</navType>
       <tabs>Book__c</tabs>
       <tabs>Author__c</tabs>
       <tabs>Edition__c</tabs>
       <tabs>Copy__c</tabs>
       <tabs>Saga__c</tabs>
       <tabs>Universe__c</tabs>
       <tabs>Collection__c</tabs>
       <tabs>Book_List__c</tabs>
       <tabs>House__c</tabs>
       <tabs>Room__c</tabs>
       <tabs>Bookcase__c</tabs>
       <tabs>Shelf__c</tabs>
       <uiType>Lightning</uiType>
   </CustomApplication>
   ```

   If the deploy rejects any element (or demands one not listed, such as `brand`), STOP and
   report the full error. Do not add or change elements on your own.

2. **`LibraryManager`** (`force-app/main/default/permissionsets/LibraryManager.permissionset-meta.xml`):
   add, as the first child of `<PermissionSet>` (before the first `<fieldPermissions>`):

   ```xml
   <applicationVisibilities>
       <application>Library</application>
       <visible>true</visible>
   </applicationVisibilities>
   ```

   Nothing else in the file changes. No profile is touched.

3. **Gates**: `scripts/gates/run-lint.sh`, then `scripts/gates/run-tests.sh` — both green.

4. **Deploy** (owner approves): `sf project deploy start --source-dir force-app --target-org biblioteca`

5. **Verify in the org** — retrieve into the scratchpad and compare:
   - `sf project retrieve start --metadata CustomApplication:Library --target-org biblioteca --target-metadata-dir <scratchpad>/008-02-app --unzip`
     → label «Biblioteca», description, `navType` Standard, `uiType` Lightning, form factors
     Small and Large, `isNavPersonalizationDisabled` true, and the 12 `tabs` in the order
     of step 1, with no `standard-home` or any other tab. The platform may add default
     elements (for example a default `brand`); list any extra element at Gate B — that is
     not a failure unless it sets a logo, a colour other than the default, or a utility
     bar.
   - `sf project retrieve start --metadata PermissionSet:LibraryManager --target-org biblioteca --target-metadata-dir <scratchpad>/008-02-permset --unzip`
     → `applicationVisibilities` for `Library` with `visible` true.

   If anything differs, STOP and report.

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] `Library.app-meta.xml` matches step 1 exactly; `LibraryManager` diff is exactly the
      block of step 2.
- [ ] After deploy, the retrieved app and permission set match step 5.
- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-tests.sh` green (Apex tests in the org, ≥ 90 % per class; Jest if LWC).
- [ ] Deployed to `biblioteca` with no errors.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

**Owner verification:** none (owner decision for branch 008: no `On review`).

## Out of scope for this task

- Tabs (create, delete, change icon), profiles, layouts, record pages, `sf org assign permset`.
