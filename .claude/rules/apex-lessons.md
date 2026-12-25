---
paths:
  - "**/*.{cls,trigger}"
---

# Apex lessons

Durable lessons on Apex and platform behaviour, moved from `status.md` (branches 001–010).
Full detail lives in each branch's `NNN-decisions.md`.

## User-facing behaviour

- Name uniqueness ignores case, accents and leading/trailing spaces; inner spaces count.
  `ñ` is NOT folded to `n`; `ç` IS folded to `c` — owner decision (branch 001).
- User-facing messages are custom, in Spanish, non-technical — owner rule.

## Platform behaviour

- The platform does NOT reject a blank `Name` via API (it saves the Id as `Name`): the Apex
  rule (`RecordNameUniqueness`) adds «El nombre es obligatorio.» on `Name`.
- Salesforce keeps only ONE error per field (the last `addError` wins, also with
  `record.addError(SObjectField, …)`): never design two errors on the same field — owner
  decision (branch 004).
- Apex DML does NOT round Number fields to their scale: round in the handler if the value
  feeds a key (`BookHandler` rounds `Saga_Number__c` HALF_UP, 2 decimals) — branch 004.
- Apex `!=` on Strings ignores case: use `equals()` when case matters (`EditionHandler`).
- «fields being inaccessible» also appears when an update writes a non-reparentable
  master-detail (e.g. `Book_Edition__c.Edition__c`): not always a missing field permission.
  Assigning such a field on a record with Id throws `SObjectException` «Field is not
  writeable» — branch 005.

- Deleting a parent left empty from an `after` trigger uses `delete as user` with no
  `try/catch`: if the delete fails, the child's whole operation fails (all or nothing), also
  in loads of 200. Find the empty parents with an anti-join
  `Id NOT IN (SELECT <lookup> FROM … WHERE <lookup> != NULL)`, counting the state at the
  end of the operation — branch 013.

- A field that only the system writes (read-only in `LibraryManager`) is saved by the
  handler with `Database.update(…, AccessLevel.SYSTEM_MODE)`: only that DML in system mode,
  the queries stay in `WITH USER_MODE` — branch 014.
- A field the user can edit in `LibraryManager` that the system also maintains is saved with
  `AccessLevel.USER_MODE`, no system mode — branch 015.

- Tie-break by Id: compare with `String.valueOf(a).compareTo(String.valueOf(b))`, never `<`.
  Apex `<` on Strings ignores case and misorders Salesforce Ids (digits, uppercase,
  lowercase) — branch 015.
- Children of a master-detail deleted in cascade do NOT fire their own trigger. To react,
  do it in the parent's trigger: remember what is needed in `before delete` (static map,
  consumed and emptied in `after delete`) and fix in `after delete`
  (`EditionHandler.rememberBooksOfDeletedEditions` / `restoreDefaultEditions`). The same
  path covers a parent deleted automatically from another trigger — branch 015.

- Dynamic SOQL with `Database.queryWithBinds` accepts: `\` escaped in a LIKE bind, a child
  subquery with `LIMIT 1`, and `INCLUDES (:bind)` combined with a semi-join (e.g.
  `Edition__r.Languages__c INCLUDES (:language)`) — confirmed in the org, branch 016.

## Tests and test-writer

- `test-writer` cannot list or search the repo: it does not find existing tests affected
  by a change; the full suite in the pre-push does (branch 012). When planning, name any
  known affected existing test in the task's `Existing tests to adjust`.
