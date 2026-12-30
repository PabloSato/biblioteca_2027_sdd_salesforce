---
paths:
  - "force-app/**/*-meta.xml"
---

# Metadata lessons

Durable lessons on metadata (objects, fields, layouts, FlexiPages, list views, picklists),
moved from `status.md` (branches 001–010). Full detail lives in each branch's
`NNN-decisions.md`.

## How metadata is created

- Use `sf` generators when they run non-interactively (Apex class/trigger, tab); otherwise
  hand-write the XML at its standard path/name and validate by deploy — owner decision,
  because the sobject/field generators are interactive.
- Custom objects, fields, validation rules and global value sets, and the `LibraryManager`
  permissions for objects and fields, are written following the `custom-object-metadata`
  skill.
- A system-written field is read-only in `LibraryManager` (`editable=false`,
  `readable=true`); `LibraryReader` gets no entry, because `viewAllFields` without edit
  already makes it read-only — branch 014.

## Picklists

- Reusable picklist values are Global Value Sets (`EditionType`, `Tag`, `Language`,
  `ReadingStatus`), so future `Book__c` / `Edition__c` fields reuse them.

## Layouts, FlexiPages, list views

- Layout related lists on a junction: on the related list of the SECONDARY master, the
  primary master-detail is not a valid column (`Invalid field`); write the primary
  master's field as `<MasterObject>.NAME` (e.g. `Book_List_Thread__c.NAME`). If a column is
  rejected, the owner sets it by clicks and we retrieve to learn its name — branch 007.
- FlexiPages: a new page has NO `<mode>` in its regions (`Replace` needs a parent
  template). Dynamic Forms visibility rules reject lookup fields as `leftValue`
  (EQUAL/NE): use `{!Record.<Lookup>__r.Name}`, which reflects SAVED values — owner
  accepted that visibility does not react to unsaved edits (branch 008).
- `ListView` metadata has no sort field: list views set no row order (branch 010).
- A layout related list can't sort by a field that isn't one of its columns: the deploy
  fails («The sort field: … is not a displayed field in the related list») — branch 026.
- App Page template: `flexipage:appHomeTemplateHeaderTwoColumnsRightSidebar` does NOT
  exist. The closest is `flexipage:appHomeTemplateHeaderTwoColumnsLeftSidebar` (narrow
  column on the left) — owner decision, branch 016.
- Aura App Page template `.design`: a region carries only `name` and `defaultWidth`
  (required). Do not add `<flexipage:formfactor>` to regions: its `type` only accepts
  Medium and Large, and `SMALL` fails the deploy («The formfactor type 'SMALL' isn't
  valid»). `design:supportedFormFactors` stays (required in an App Page) — owner decision,
  branch 018.

## Permission sets

- `LibraryReader` cannot get `classAccesses` (nor a tab for a page that needs the class):
  its license `SalesforceAPIIntegrationPsl` does not allow Apex class access. Permissions
  of new classes go only to `LibraryManager` — owner decision, branch 016.

## Credentials

- The API key of an external service is never in the repo, never asked for and never written
  as an example, not even a fake one. The owner types it by hand in the org (recorded as a
  manual exception in the branch's `NNN-decisions.md`) — owner rule, branch 020.
- An External Credential without authentication uses the `Custom` protocol with no
  parameters: Salesforce rejects `NoAuthentication` — branch 024.

## Verifying in the org

- A retrieved formula field omits `<formulaTreatBlanksAs>BlankAsBlank` (platform default):
  not a deploy defect; keep it in the local file — branch 008.
- Org and owner's user stay in English: the Salesforce UI chrome shows in English next to
  our Spanish labels — accepted by the owner, not a defect.
- Lightning caches pages: after deploying layout/label changes, the owner hard-reloads
  (Cmd + Shift + R) before verifying — branch 004.
