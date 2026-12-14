# Task 01 — Remove the tabs of the six list-internal objects

Branch: feat/app-navigation
Depends on: none
Next: 02
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

Delete the custom tabs of `Book_List_Phase__c`, `Book_List_Lane__c`, `Book_List_Item__c`,
`Book_List_Thread__c`, `Book_List_Thread_Item__c` and `Book_List_Item_Link__c` from
`force-app/`, from `LibraryManager` (`tabSettings`) and from the org `biblioteca`.

## Context (spec slice)

- Current state: tabs exist for `Book_List_Phase__c`, `Book_List_Lane__c`,
  `Book_List_Item__c`, `Book_List_Thread__c`, `Book_List_Thread_Item__c` and
  `Book_List_Item_Link__c`, with `tabSettings` Visible in `LibraryManager`.
- Owner decision: the six tabs are deleted from the org and from `force-app/`, and their
  `tabSettings` from `LibraryManager`. None appears in the App Launcher; their records are
  still opened from their parent's related lists.
- Out of scope (spec): tabs for the junctions (`Book_Author__c`, `Book_Edition__c`) and for
  the six list-internal objects. The objects themselves, their layouts and their object /
  field permissions stay exactly as they are.
- Owner decision (Phase 2): deleting from the org uses a destructive manifest kept in git
  at `manifest/008-remove-list-tabs/` (`package.xml` empty + `destructiveChanges.xml`).
- Constraints: everything as metadata in git; the org has no source tracking (deploy with
  `--source-dir`, `--metadata` or `--manifest`). No `On review` in this branch.
- Retrieve-to-verify: use `--target-metadata-dir <scratchpad>/<dir> --unzip` (never
  `--output-dir`), and never copy retrieved files into the project.
- Run the gates exactly as `.claude/instructions/gates.md` says.

## Work order

No Apex, no tests, no sf-admin. The main agent does every step.

1. **Delete six files** (with `git rm`, announced as any other command):
   - `force-app/main/default/tabs/Book_List_Phase__c.tab-meta.xml`
   - `force-app/main/default/tabs/Book_List_Lane__c.tab-meta.xml`
   - `force-app/main/default/tabs/Book_List_Item__c.tab-meta.xml`
   - `force-app/main/default/tabs/Book_List_Thread__c.tab-meta.xml`
   - `force-app/main/default/tabs/Book_List_Thread_Item__c.tab-meta.xml`
   - `force-app/main/default/tabs/Book_List_Item_Link__c.tab-meta.xml`

   No other file in `tabs/` is touched (12 remain: `Author__c`, `Book_List__c`, `Book__c`,
   `Bookcase__c`, `Collection__c`, `Copy__c`, `Edition__c`, `House__c`, `Room__c`,
   `Saga__c`, `Shelf__c`, `Universe__c`).

2. **`LibraryManager`** (`force-app/main/default/permissionsets/LibraryManager.permissionset-meta.xml`):
   remove exactly the six `<tabSettings>` blocks whose `<tab>` is one of the six objects
   above. Nothing else in the file changes (the other 12 `tabSettings`, all
   `objectPermissions` and `fieldPermissions` stay).

3. **Destructive manifest** — create the folder `manifest/008-remove-list-tabs/` with two
   files, 4-space indentation like the rest of the XML in the repo:

   `manifest/008-remove-list-tabs/package.xml`:

   ```xml
   <?xml version="1.0" encoding="UTF-8" ?>
   <Package xmlns="http://soap.sforce.com/2006/04/metadata">
       <version>68.0</version>
   </Package>
   ```

   `manifest/008-remove-list-tabs/destructiveChanges.xml`:

   ```xml
   <?xml version="1.0" encoding="UTF-8" ?>
   <Package xmlns="http://soap.sforce.com/2006/04/metadata">
       <types>
           <members>Book_List_Item_Link__c</members>
           <members>Book_List_Item__c</members>
           <members>Book_List_Lane__c</members>
           <members>Book_List_Phase__c</members>
           <members>Book_List_Thread_Item__c</members>
           <members>Book_List_Thread__c</members>
           <name>CustomTab</name>
       </types>
       <version>68.0</version>
   </Package>
   ```

4. **Gates**: `scripts/gates/run-lint.sh`, then `scripts/gates/run-tests.sh` — both green.

5. **Deploy** (owner approves each one, announced separately, in this order):
   1. `sf project deploy start --source-dir force-app --target-org biblioteca`
   2. `sf project deploy start --manifest manifest/008-remove-list-tabs/package.xml --post-destructive-changes manifest/008-remove-list-tabs/destructiveChanges.xml --target-org biblioteca`

   If the second deploy fails (for example, a tab is still referenced by something in the
   org), STOP and report the full error to the owner. Do not try other ways of deleting.

6. **Verify in the org**:
   - `sf org list metadata --metadata-type CustomTab --target-org biblioteca` — the six
     tabs above are not listed; the 12 tabs of step 1 are.
   - Retrieve `PermissionSet:LibraryManager` into the scratchpad
     (`sf project retrieve start --metadata PermissionSet:LibraryManager --target-org biblioteca --target-metadata-dir <scratchpad>/008-01-permset --unzip`)
     and confirm it has no `tabSettings` for the six objects.

   If anything differs, STOP and report.

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] Given the repo, then `force-app/main/default/tabs/` holds exactly the 12 tabs listed in
      step 1 and `LibraryManager` has exactly 12 `tabSettings`, none for the six objects.
- [ ] `manifest/008-remove-list-tabs/package.xml` and `destructiveChanges.xml` match step 3.
- [ ] After both deploys, the org lists none of the six tabs (step 6) and the retrieved
      `LibraryManager` has no `tabSettings` for them.
- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-tests.sh` green (Apex tests in the org, ≥ 90 % per class; Jest if LWC).
- [ ] Deployed to `biblioteca` with no errors (both deploys of step 5).
- [ ] Gates pass with this task applied alone (no dependency on a later task).

**Owner verification:** none (owner decision for branch 008: no `On review`).

## Out of scope for this task

- The six objects, their fields, layouts, object/field permissions: unchanged.
- The other 12 tabs and their icons: unchanged.
- The Lightning app (task 02), record pages (tasks 03, 04).
