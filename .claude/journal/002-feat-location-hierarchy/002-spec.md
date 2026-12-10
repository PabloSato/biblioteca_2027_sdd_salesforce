# Spec — 002 feat/location-hierarchy

Status: In progress

## Goal (the destination)

Model where the physical copies of the library live as a four-level containment hierarchy
Casa → Habitación → Estantería → Balda. Every container except Casa belongs to exactly one
parent, its name is unique among its siblings (inside the same parent), Casa's name is unique
in the whole system, and no container can be deleted while it still contains something.

## In scope

- Four new custom objects: `House__c` (Casa), `Room__c` (Habitación), `Bookcase__c`
  (Estantería), `Shelf__c` (Balda).
- Each child has a required lookup to its parent with delete constraint "no permitir borrado"
  (Restrict).
- Name uniqueness of `House__c` across the whole system, with the same mechanism already used
  by `Saga__c`, `Universe__c` and `Collection__c`.
- Name uniqueness of `Room__c`, `Bookcase__c` and `Shelf__c` inside their parent, through a
  system-maintained text field `Unique_Key__c` marked Unique.
- Custom Spanish messages for blank name, duplicate name and blocked delete.
- Tabs, layouts with related lists, and `LibraryManager` permissions for the four objects.
- Apex tests (bulk) with coverage ≥ 90 % per class.

## Out of scope

- Relationship Copia → Balda (where each copy is placed).
- Text normalization of names (arrives later, in Apex, in the same handler — see Constraints).
- Slash commands.
- A custom Lightning app.
- Any change to `Saga__c`, `Universe__c`, `Collection__c` or to `RecordNameUniqueness`'s
  behaviour.
- Any attribute on the four objects other than the name and the lookup to the parent.

## Requirements — observable behaviour

### Data model

| Object        | Label (es) | Name rule                    | Parent        |
| ------------- | ---------- | ---------------------------- | ------------- |
| `House__c`    | Casa       | Unique in the whole system   | —             |
| `Room__c`     | Habitación | Unique inside its Casa       | `House__c`    |
| `Bookcase__c` | Estantería | Unique inside its Habitación | `Room__c`     |
| `Shelf__c`    | Balda      | Unique inside its Estantería | `Bookcase__c` |

- API names in English, labels in Spanish.
- Plural labels: Casas, Habitaciones, Estanterías, Baldas.
- Parent lookup fields (owner-approved):

| Child object  | Field API name | Field label | Relationship name | Relationship label (related list on parent) |
| ------------- | -------------- | ----------- | ----------------- | ------------------------------------------- |
| `Room__c`     | `House__c`     | Casa        | `Rooms`           | Habitaciones                                |
| `Bookcase__c` | `Room__c`      | Habitación  | `Bookcases`       | Estanterías                                 |
| `Shelf__c`    | `Bookcase__c`  | Estantería  | `Shelves`         | Baldas                                      |

- No field besides the standard Name, the lookup to the parent and (on the three children)
  `Unique_Key__c`.
- The lookup to the parent is required on every child: a Habitación cannot exist without a
  Casa, an Estantería without a Habitación, a Balda without an Estantería.

### Name uniqueness of Casa

- Same behaviour as `Saga__c` / `Universe__c` / `Collection__c` today (see Impact): name
  required and trimmed; two casas cannot share a name, ignoring case, accents (`ñ` is not
  folded, `ç` → `c`) and leading/trailing spaces; inner spaces count; within one load the first
  record wins and the next is rejected.
- Duplicate message, on the Name field: «Ya existe una casa con ese nombre.»
- Only compares with other casas (a habitación, saga, etc. may share the name).

### Org UI (owner-verified)

- One tab per object, visible in the permission set `LibraryManager`, with these icons:
  Casa → `Custom24: Building`; Habitación → `Custom33: Desk`; Estantería →
  `Custom57: Building Block`; Balda → `Custom13: Box`.
- Page layout of each object: Name and (on children) the lookup to the parent.
  `Unique_Key__c` is NOT on any layout.
- Related lists, with the Name column: on Casa → Habitaciones; on Habitación → Estanterías;
  on Estantería → Baldas.
- Permission set `LibraryManager`: Read, Create, Edit, Delete on the four objects; no View All
  / Modify All. Parent lookups readable and editable; `Unique_Key__c` readable only.
- No custom Lightning app.

### Name required and trimmed (all four objects)

- On create and edit, from the UI or API/data loads, the stored `Name` has its leading and
  trailing spaces removed. If the name is blank (empty or only spaces), saving is rejected with
  «El nombre es obligatorio.» on the Name field. Same behaviour as `Saga__c`, `Universe__c` and
  `Collection__c` today. A record rejected for blank name gets no uniqueness check.

### Name uniqueness inside the parent (Habitación, Estantería, Balda)

- Two habitaciones with the same name in **different** casas: allowed. In the **same** casa:
  rejected. Same rule for estanterías inside a habitación and baldas inside an estantería.
- The comparison key is stored in `Unique_Key__c` (Text, Unique): parent Id + `|` + the name in
  lowercase with leading/trailing spaces removed.
- `Unique_Key__c` on each of the three children: label «Clave única», Text length 100, Unique.
  The parent Id in the key is the **18-character** Id. Example: `a0B5g00000AbCdEFGH|salón`.
- Visibility: not on any page layout; read-only (readable, not editable) in the permission set
  `LibraryManager`.
- What counts as "the same name" inside a parent: case is ignored; leading/trailing spaces are
  ignored; inner spaces count as typed (no collapsing: «Sala de estar» with two spaces ≠
  «Sala de estar»); **accents count** («Salón» ≠ «Salon», both allowed in the same casa).
- Known, accepted difference until text normalization arrives (out of scope): Casa ignores
  accents (existing mechanism), the three children do not. It must be documented as such.
- The key is always computed by the system on create and recomputed when the name or the
  parent changes. The user never sets it: any value typed or loaded by the user is overwritten.
- On a duplicate the user sees a custom message on the Name field, never the platform's
  "duplicate value found …" message. Exact texts:
  - Habitación: «Ya existe una habitación con ese nombre en esta casa.»
  - Estantería: «Ya existe una estantería con ese nombre en esta habitación.»
  - Balda: «Ya existe una balda con ese nombre en esta estantería.»
- The Unique attribute on `Unique_Key__c` stays as a safety net.
- Within one load (UI or API/data load): if two records share the key (same parent, same
  name), the first is saved and the next is rejected with the message above. Records with the
  same name under different parents are all saved.
- Applies on create, on rename and on move to another parent.

### Delete constraints

- A Casa with habitaciones cannot be deleted; a Habitación with estanterías cannot be deleted;
  an Estantería with baldas cannot be deleted. A container with no children deletes normally.
- Applies to deletes from the UI and from API/data loads.
- The user sees a custom message in Spanish, never the platform's technical message. Exact
  texts:
  - Casa: «No se puede borrar esta casa porque tiene habitaciones. Bórralas o muévelas a otra
    casa antes de borrarla.»
  - Habitación: «No se puede borrar esta habitación porque tiene estanterías. Bórralas o
    muévelas a otra habitación antes de borrarla.»
  - Estantería: «No se puede borrar esta estantería porque tiene baldas. Bórralas o muévelas a
    otra estantería antes de borrarla.»
- Balda has no children in this feature: it deletes normally.
- Which message wins when both Restrict and the custom message act at once is not yet verified
  on the platform: Phase 2 must make "the user sees the Spanish text" a checkable criterion.

### Moving a child to another parent

- The parent lookup is editable after creation: a habitación can be moved to another casa, an
  estantería to another habitación, a balda to another estantería (implied by the delete
  messages and by the key being recomputed when the parent changes). Moving re-checks
  uniqueness against the siblings in the new parent.

## Constraints

- Delete constraint on each parent lookup: Restrict ("no permitir borrado") — owner decision.
- `Unique_Key__c` is filled by an Apex trigger, before insert / before update, one trigger per
  object plus a handler class — owner decision. **Rationale (to be logged in
  `002-decisions.md` when it is created in Phase 2):** text normalization will arrive later in
  Apex and must run in the same handler, before the key is computed; that is why this is not
  done with Flow.
- Casa uniqueness reuses the existing mechanism (`RecordNameUniqueness`) — owner decision.
- Approved Apex names (owner decision; no other classes without asking):
  - Triggers, one per object: `HouseTrigger`, `RoomTrigger`, `BookcaseTrigger`,
    `ShelfTrigger`.
  - One shared handler `LocationHandler` for the hierarchy logic: computing `Unique_Key__c`,
    rejecting duplicates inside the parent, blocking delete of containers with children.
    Chosen single (not one per object) because the logic is the same for the three children
    and future text normalization must live in one place.
  - Tests: `LocationHandlerTest`, `HouseTriggerTest`, `RoomTriggerTest`, `BookcaseTriggerTest`,
    `ShelfTriggerTest`.
- Apex tests in bulk, coverage ≥ 90 % per class.
- Existing project rules: user-facing messages custom, in Spanish, non-technical; org language
  `en_US` (no `gender` on objects); everything as metadata in git.

## Impact on existing behaviour

- `Saga__c`, `Universe__c`, `Collection__c` — "Nombre obligatorio y sin espacios en los
  extremos" and "Nombre único" (`RecordNameUniqueness`) → reused as-is for `House__c`; their
  behaviour must not change.
- `Universe__c` — "No se puede borrar si tiene sagas" is implemented with a `before delete`
  trigger and a custom Spanish message; the native Restrict was discarded in branch 001
  because its message is technical. This feature keeps Restrict AND adds custom Spanish
  messages (owner decision) — `Universe__c` itself is not changed.
- None documented for the four new objects (they do not exist yet).

## Acceptance (feature-level)

- Two habitaciones with the same name in different casas are saved; in the same casa the
  second is rejected with «Ya existe una habitación con ese nombre en esta casa.». Same for
  estanterías (per habitación) and baldas (per estantería) with their messages; also on rename
  and on moving to another parent; in one load the first wins.
- Two casas with the same name (ignoring case/accents/edge spaces) are rejected with «Ya existe
  una casa con ese nombre.».
- A blank name is rejected with «El nombre es obligatorio.» on all four objects; edge spaces
  are removed from the stored name.
- A Casa with habitaciones cannot be deleted; same at each level; the user sees the Spanish
  message, not the platform's.
- `Unique_Key__c` holds `<18-char parent Id>|<lowercased trimmed name>` and cannot be set by
  the user.
- Apex tests pass in bulk with coverage ≥ 90 % per class.
- Tabs with their icons, layouts with related lists and `LibraryManager` access look as
  specified in the org. (owner-verified)
- `docs/behaviour/` has files for `House__c`, `Room__c`, `Bookcase__c`, `Shelf__c`.

## Open questions
