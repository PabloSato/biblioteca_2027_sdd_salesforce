# Task 02 — Collection object with unique name, tab, layout and permission set

Branch: feat/catalog-base-objects
Depends on: none (task 01 is independent of it)
Next: 03
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

Deliver `Collection__c` ("Colección") end to end: object with a required, unique name
(case-, accent- and outer-space-insensitive), its tab, its page layout, and the
`LibraryManager` permission set (created here, granting access to Collection) assigned to
the owner. Also deliver the shared name-uniqueness Apex that tasks 03 and 04 will reuse.

## Context (spec slice)

- `Collection__c` is an editorial series (e.g. "Clásicos del Pensamiento").
- Labels: singular "Colección", plural "Colecciones", gender feminine; Name field label
  "Nombre".
- No custom fields: Collection has only its name.
- The name is the standard record name: free text typed by the user, up to 80 characters
  (not auto-number).
- A record cannot be saved without a name.
- A record cannot be saved with a name already used by another record of the **same**
  object. Uniqueness is per object (a Collection and a Saga may share a name).
- Duplicate comparison ignores upper/lower case AND accents: "Clásicos del Pensamiento",
  "clasicos del pensamiento" and "CLÁSICOS DEL PENSAMIENTO" are the same name. The name is
  stored as typed except that leading/trailing spaces are removed (no other normalization
  of the stored value).
- Leading/trailing spaces are ignored: " Saga X " and "Saga X" are the same name. Inner
  spaces DO count (owner accepts this): "Saga X" (two spaces) and "Saga X" are different
  names.
- **Accent folding (owner decision, Phase 2):** `ñ`/`Ñ` is a distinct letter and is NOT
  folded ("España" ≠ "Espana"). `ç`/`Ç` folds to `c`. Every other diacritic on a Latin
  letter is ignored. Exact folding table (applied after lower-casing):
  `á à â ä ã å → a`, `é è ê ë → e`, `í ì î ï → i`, `ó ò ô ö õ → o`, `ú ù û ü → u`,
  `ý ÿ → y`, `ç → c`. Nothing else is folded.
- Checked on create and on rename, both from the UI and from data loads/API. If a single
  load contains two records with the same name (per the comparison above), the first is
  saved and the later one is rejected.
- Error message, shown on the Name field: **"Ya existe una colección con ese nombre."**
- Tab labelled "Colecciones", reachable from the App Launcher; no custom app. Tab icon: a
  book icon from Salesforce's standard custom-tab icon set (owner-verified).
- Page layout: the standard single layout; shows "Nombre".
- Permission set: API name `LibraryManager`, label "Gestor de Biblioteca". Grants read,
  create, edit and delete on the library objects, read/edit on every custom field of them,
  and visibility of their tabs. In this task it covers `Collection__c` only (tasks 03/04
  extend it). Assigned to the owner's user in `biblioteca` with `sf` (assignment is not
  metadata).
- All user-facing messages in Spanish, clear, non-technical.

## Work order

### Metadata creation rule (owner decision, Phase 2)

Use an `sf` generator wherever one runs without interactive prompts:
`sf apex generate class`, `sf apex generate trigger`, `sf schema generate tab`. For
metadata with no non-interactive generator (custom object, layout, permission set), write
the file by hand at its standard path and name (shown below), and validate it with a
deploy. Before creating anything, check `force-app/` for an equivalent; if one exists,
stop and ask the owner.

### 1. Object `Collection__c`

File `force-app/main/default/objects/Collection__c/Collection__c.object-meta.xml`:

- `label` "Colección", `pluralLabel` "Colecciones", `gender` Feminine, `startsWith`
  Consonant.
- `nameField`: `type` Text, `label` "Nombre".
- `deploymentStatus` Deployed, `sharingModel` ReadWrite, `visibility` Public,
  `enableSearch` true, `enableReports` true, `enableActivities` false,
  `enableHistory` false, `enableFeeds` false, `enableBulkApi` true,
  `enableSharing` true, `enableStreamingApi` true.
- No custom fields, no validation rules, no description.

### 2. Shared Apex `RecordNameUniqueness` (TDD: tests first, red → green)

Create with `sf apex generate class --name RecordNameUniqueness --output-dir force-app/main/default/classes`
and `sf apex generate class --name RecordNameUniquenessTest --output-dir force-app/main/default/classes`.

Class `inherited sharing`. One public static entry point, called from before-insert and
before-update triggers:

`public static void enforce(List<SObject> newRecords, Map<Id, SObject> oldMap, String duplicateMessage)`

(`oldMap` is null on insert.) Behaviour, in this order:

1. **Trim:** for every record in `newRecords` whose `Name` is not null, set
   `Name = Name.trim()`. (A whitespace-only name becomes blank; the platform then rejects
   it as a missing required name — do not add a custom error for that.)
2. **Select the records to check:** on insert, every record with a non-blank `Name`; on
   update, only records whose trimmed `Name` differs (case-sensitive `!=` / `equals`) from
   the old `Name`. Others are not checked.
3. **Key:** `key(name)` = `name.trim().toLowerCase()` then apply the folding table above,
   character by character. Nothing else changes (inner spaces, punctuation, `ñ` stay).
4. **In-batch duplicates:** walk the records to check in list order; keep a set of keys
   seen. If a record's key was already seen, call
   `record.addError('Name', duplicateMessage)` (the field-level `SObject.addError(String fieldName, String msg)`)
   and do not add it again. First occurrence wins.
5. **Database duplicates:** for the remaining checked records, query the same object
   (object type from `newRecords.getSObjectType()`) for candidates with
   `Database.queryWithBinds(..., AccessLevel.USER_MODE)`:
   `SELECT Id, Name FROM <Object> WHERE Name LIKE :patterns AND Id NOT IN :checkedIds`
   where `checkedIds` = Ids of the records being checked (empty on insert) and `patterns`
   has one LIKE pattern per checked name built char by char from the trimmed name:
   any character that is a base or accented form of `a e i o u y c` (upper or lower case,
   i.e. any key in the folding table and its base letter) → `_`; `%`, `_` and `\` →
   escaped as `\%`, `\_`, `\\`; any other character → itself. (SOQL LIKE is already
   case-insensitive; the `_` wildcard covers accent variants.) Then, in Apex, keep only
   candidates whose `key(Name)` equals a checked record's key, and call
   `addError('Name', duplicateMessage)` on each checked record with such a match.
6. No DML, no `without sharing`, no `SYSTEM_MODE`.

### 3. Trigger `CollectionTrigger`

`sf apex generate trigger --name CollectionTrigger --sobject Collection__c --event "before insert,before update" --output-dir force-app/main/default/triggers`.
Body: one line calling
`RecordNameUniqueness.enforce(Trigger.new, Trigger.oldMap, 'Ya existe una colección con ese nombre.');`.
Test class `CollectionTriggerTest` (generated with `sf apex generate class`).

### 4. Tests (write first; assert by value, not existence)

`RecordNameUniquenessTest` and `CollectionTriggerTest` together must cover, using
`Collection__c` and `Database.insert/update(records, false)` + `SaveResult` checks
(message text exact and error field list contains `Name`):

- Insert without a name fails; insert with `'   '` fails.
- `'  Clásicos del Pensamiento  '` is stored as `'Clásicos del Pensamiento'` (re-query).
- With "Clásicos del Pensamiento" existing, inserting each of
  "clasicos del pensamiento", "CLÁSICOS DEL PENSAMIENTO", " Clásicos del Pensamiento "
  fails with exactly "Ya existe una colección con ese nombre." on `Name`.
- "Clásicos del Pensamiento" (two inner spaces) succeeds.
- "España" exists → "Espana" succeeds (ñ not folded); "Façade" exists → "Facade" fails
  (ç folded); "Über" exists → "uber" fails.
- Names with LIKE metacharacters: "100% Cómic" exists → "100_ Comic" succeeds and
  "100% comic" fails.
- Rename a record to an existing name (other casing/accents) fails; rename a record to a
  different casing of its own name succeeds; update with name unchanged succeeds even if
  the stored data already contained a duplicate (do not re-check unchanged names).
- Swap in one update: A "X"→"Y" and B "Y"→"X" succeeds.
- Bulk: 200 distinct names insert all successfully; a 200-record list where index 10 and
  index 150 match (per comparison rules) → index 10 saved, index 150 rejected with the
  message, all others saved.
- Coverage ≥ 90 % for `RecordNameUniqueness` and `CollectionTrigger`.

### 5. Layout

`force-app/main/default/layouts/Collection__c-Collection Layout.layout-meta.xml`: one
section labelled "Información" with only `Name` (behaviour `Required`). No related lists.
No other fields.

### 6. Tab

`sf schema generate tab --object Collection__c --directory force-app/main/default/tabs --icon <N>`.
At Gate A, propose `<N>` (the `CustomN` motif that is a book) and say how you identified
it; the owner confirms it visually in Owner verification. Tab label comes from the plural
label ("Colecciones").

### 7. Permission set `LibraryManager`

`force-app/main/default/permissionsets/LibraryManager.permissionset-meta.xml`: `label`
"Gestor de Biblioteca", `hasActivationRequired` false, no license. `objectPermissions` for
`Collection__c`: allowRead, allowCreate, allowEdit, allowDelete true; viewAllRecords,
modifyAllRecords false. `tabSettings` for `Collection__c` → `Visible`. (No
`fieldPermissions`: Collection has no custom fields.)

### 8. Deploy and assign

1. `sf project deploy start --source-dir force-app --target-org biblioteca` (owner approves).
2. `sf org assign permset --name LibraryManager --target-org biblioteca` (owner approves;
   assigns to the org's default/authenticated user, which is the owner). If already
   assigned, that is success.

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] Given no name or a whitespace-only name, when a Collection is inserted, then it fails.
- [ ] Given "Clásicos del Pensamiento" exists, when a Collection with a case/accent/outer-space
      variant is inserted or another is renamed to it, then it fails with exactly
      "Ya existe una colección con ese nombre." on `Name`.
- [ ] Given a name differing only in inner spaces, or in `ñ` vs `n`, then it saves.
- [ ] Given a name with leading/trailing spaces, then it is stored trimmed.
- [ ] Given a 200-record load with two matching names, then the first saves and the later
      is rejected; all other records save.
- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-tests.sh` green (Apex tests in the org, ≥ 90 % per class; Jest if LWC).
- [ ] Deployed to `biblioteca` with no errors; permission set assigned (paste the `sf`
      output).
- [ ] Gates pass with this task applied alone (no dependency on a later task).

**Owner verification (only if the behaviour can only be seen in the org or is configured by clicks):**

- [ ] App Launcher shows the "Colecciones" tab with a book icon.
- [ ] A Collection record page shows the label "Colección" and the "Nombre" field; the
      layout shows only "Nombre".
- [ ] Creating a duplicate Collection in the UI shows "Ya existe una colección con ese
      nombre." on the Nombre field.
- [ ] Setup → Permission Sets shows "Gestor de Biblioteca", assigned to the owner.

<!-- If the owner-verification list is non-empty: after Gate B, set status.md to
     `On review` and STOP. Do NOT tick this task or advance the pointer until the owner
     confirms. "No, more X" reopens THIS task — never a new one. -->

## Out of scope for this task

- `Saga__c`, `Universe__c`, their tabs/layouts/triggers, and their entries in `LibraryManager`.
- Global Value Sets (task 01).
- Any custom field on Collection, any custom app, any text normalization beyond trimming.
- Custom Labels or any other mechanism for messages: the message is the literal string above.
