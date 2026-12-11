# Spec — 003 feat/book-author

Status: In progress

## Goal (the destination)

Model the books of the library as works (Libro — e.g. "El Señor de los Anillos", not a
specific publication nor a physical copy), the people who take part in them (Autor), and who
took part in each book and how (Libro-Autor), so that a book shows its authors and an author
shows their books.

## In scope

- Three new custom objects: `Book__c` (Libro), `Author__c` (Autor), `Book_Author__c`
  (Libro-Autor), with the fields listed below.
- `Book_Author__c` links a book with an author (many-to-many): master-detail to the book,
  required lookup to the author that blocks deleting an author while it has links.
- A `Author__c` record named «VV.AA.» must exist.
- Custom Spanish messages: blank title, blank author name, duplicate author name, duplicate
  book–author link, blocked author delete.
- The «VV.AA.» author as seed data in the repo, loaded with `sf data import tree`.
- Tabs (Libro, Autor), page layouts, related lists and `LibraryManager` permissions.
- Apex tests (bulk) with coverage ≥ 90 % per class for any logic added.
- `docs/behaviour/` entries for the three objects.
- Aligning the sf-admin agent's picklist rule with the owner's (PascalCase).
- The declarative metadata is created by the sf-admin subagent in two steps (see
  Constraints).

## Out of scope

- Publications/editions and physical copies (Libro is the work only).
- Sample (example) data: `data/sample/` is not created.
- Any change to existing objects, to `RecordNameUniqueness`'s existing behaviour or to the
  global value sets `Tag` / `ReadingStatus`.
- A tab for Libro-Autor; a custom Lightning app; LWC.
- Assigning «VV.AA.» to any book automatically: in this cycle it only has to exist.
- Any special protection of «VV.AA.» (against rename or delete): it behaves like any other
  author in this cycle — owner decision.
- Any link between «Es cómic» (`Is_Comic__c`) and the `Tag` values `Comic`,
  `AmericanComic`, `EuropeanComic`, `GraphicNovel`: they are independent — checking one does
  not set the other and no consistency is validated — owner decision.

## Requirements — observable behaviour

### Object labels (owner decision)

| Object           | Label       | Plural label  |
| ---------------- | ----------- | ------------- |
| `Book__c`        | Libro       | Libros        |
| `Author__c`      | Autor       | Autores       |
| `Book_Author__c` | Libro-Autor | Libro-Autores |

### Object settings (owner decision)

Same as the existing objects (`Saga__c`, `House__c`, …): reports, search and Bulk API
enabled; activities, field history and feeds disabled. Sharing: `Book__c` and `Author__c`
public read/write; `Book_Author__c` controlled by parent (master-detail).

### Lengths (owner decision)

| Field                            | Length / size                               |
| -------------------------------- | ------------------------------------------- |
| `Book__c.Name`, `Author__c.Name` | 80 (platform maximum for the standard Name) |
| `Subtitle__c`, `Alias__c`        | 255                                         |
| `Synopsis__c`, `Biography__c`    | 32,768 characters, 10 visible lines         |
| `Tags__c`                        | 10 visible lines in the multi-select        |

### `Book__c` — Libro

| Field (label)     | API name            | Type                                          | Required | Other                                                   |
| ----------------- | ------------------- | --------------------------------------------- | -------- | ------------------------------------------------------- |
| Título            | `Name`              | Standard Name field, Text                     | Yes      | Two books may share the same title.                     |
| Subtítulo         | `Subtitle__c`       | Text                                          | No       |                                                         |
| Sinopsis          | `Synopsis__c`       | Long Text Area                                | No       |                                                         |
| Es cómic          | `Is_Comic__c`       | Checkbox                                      | —        | Unchecked by default. Checked = comic or graphic novel. |
| Etiquetas         | `Tags__c`           | Multi-Select Picklist, global value set `Tag` | No       | `Tag` already exists; reused as-is.                     |
| Estado de lectura | `Reading_Status__c` | Picklist, global value set `ReadingStatus`    | Yes      | Default «Pendiente» (`Pending`).                        |

#### Book title required and trimmed

Owner decision:

- On create and edit, from the UI or API/data loads, the stored Name (Título) has its leading
  and trailing spaces removed. If the title is blank (empty or only spaces), saving is
  rejected with «El título es obligatorio.» on the Título field.
- No uniqueness check: two books with the same title are both saved.

### `Author__c` — Autor

A person who takes part in books.

| Field (label) | API name       | Type                      | Required | Other                                   |
| ------------- | -------------- | ------------------------- | -------- | --------------------------------------- |
| Nombre        | `Name`         | Standard Name field, Text | Yes      | Two authors cannot share the same name. |
| Alias         | `Alias__c`     | Text                      | No       |                                         |
| Biografía     | `Biography__c` | Long Text Area            | No       |                                         |

#### Author name required, trimmed and unique

Same behaviour as `Saga__c`, `Universe__c`, `Collection__c` and `House__c` today — owner
decision:

- On create and edit, from the UI or API/data loads, the stored Name has its leading and
  trailing spaces removed. If the name is blank (empty or only spaces), saving is rejected
  with «El nombre es obligatorio.» on the Nombre field. A record rejected for blank name gets
  no uniqueness check.
- Two authors cannot share a name. The comparison ignores case, accents (`ñ` is NOT folded to
  `n`; `ç` IS folded to `c`) and leading/trailing spaces; inner spaces count. Examples:
  «Tolkien», «tolkien» and «Tolkién» are the same name; «J.R.R. Tolkien» and
  «J. R. R. Tolkien» are different.
- Duplicate message, on the Nombre field: «Ya existe un autor con ese nombre.»
- Only compares with other authors (a book, saga, etc. may share the name).
- Applies on create and on rename. Within one load, the first record is saved and the next
  one with the same name is rejected.

#### «VV.AA.» record

- A record named «VV.AA.» (varios autores) exists, for books of collective or unknown
  authorship. Nothing assigns it in this cycle.
- «VV.AA.» is **seed data** the app needs — not configuration and not sample data. It is NOT
  a manual exception to "everything as metadata": that rule covers configuration — owner
  decision.
- It lives in the repo as a data file and is loaded into the org with `sf data import tree`,
  only with the owner's approval of the exact command.
- Seed data is kept separate from the sample (example) data that will come later: they never
  share a file or folder.
- Seed data lives under `data/seed/` at the repo root; `data/sample/` is reserved for future
  sample data and is NOT created in this cycle — owner decision.
- Loading the seed file into an org where «VV.AA.» already exists fails with «Ya existe un
  autor con ese nombre.» — expected, it prevents duplicates.

### `Book_Author__c` — Libro-Autor

Each record says that an author took part in a book and how. A book can have several authors
and an author can be in several books.

| Field (label) | API name    | Type                                                                        | Required | Other                                                                          |
| ------------- | ----------- | --------------------------------------------------------------------------- | -------- | ------------------------------------------------------------------------------ |
| Número        | `Name`      | Standard Name field, Auto Number, display format `LA-{0000}`, starting at 1 | —        | Set by the system (LA-0001, LA-0002…); never typed. Owner decision.            |
| Libro         | `Book__c`   | Master-Detail to `Book__c`                                                  | Yes      | Deleting a book deletes its Libro-Autor records; authors untouched.            |
| Autor         | `Author__c` | Lookup to `Author__c`                                                       | Yes      | An author cannot be deleted while it has Libro-Autor records.                  |
| Rol           | `Role__c`   | Picklist                                                                    | Yes      | Default «Autor» (`Author`). The role the author had in the book. Values below. |

#### Rol (`Role__c`) values

Owner decision. Values defined on the field itself (no new global value set — Rol is not
reused elsewhere). Restricted picklist: only these three values are accepted, also via API;
a load with any other value is rejected. API name in English PascalCase, label in Spanish
Title Case, in this order:

| Label              | API name               | Meaning                        |
| ------------------ | ---------------------- | ------------------------------ |
| Autor              | `Author`               | Wrote the text.                |
| Ilustrador         | `Illustrator`          | Illustrated the book.          |
| Autor e Ilustrador | `AuthorAndIllustrator` | Both wrote and illustrated it. |

#### Required picklists and defaults

Owner decision: Rol and Estado de lectura are both required. A new record created from the UI
comes pre-filled with the default (Rol «Autor», Estado de lectura «Pendiente»); a record
created via API without the field also gets the default. Saving with the value cleared is
rejected.

#### One link per author and book

Owner decision:

- An author can appear only once in each book, whatever the role (for both roles use «Autor e
  Ilustrador»). The same author in different books is allowed.
- Saving a Libro-Autor whose book and author are already linked by another record is rejected
  with «Este autor ya está en este libro.» on the Autor field.
- Applies on create and when the author of an existing record changes, from the UI or API/data loads. Within one load, the first
  record for a book–author pair is saved and the next is rejected.

#### Editing a Libro-Autor

Owner decision:

- The book cannot be changed after creation (no master-detail reparenting): to fix a wrong
  book, delete the record and create it on the right book.
- The author can be changed; changing it re-checks «one link per author and book».
- The role can always be changed.

### Relationships

All API names above and below — owner decision.

| Field                      | Relationship name | Related list label (on parent) |
| -------------------------- | ----------------- | ------------------------------ |
| `Book_Author__c.Book__c`   | `Book_Authors`    | «Autores», on the Libro page   |
| `Book_Author__c.Author__c` | `Book_Authors`    | «Libros», on the Autor page    |

- The field first described as «Participación» is named **Rol** (`Role__c`): it holds the role
  the author had in the book — owner decision.

### Delete behaviour

- Deleting a book deletes all its Libro-Autor records; the authors are not changed.
- An author that is in at least one Libro-Autor record cannot be deleted. The delete
  constraint of the Autor lookup is "no permitir borrado" (Restrict) — owner decision — and
  the user sees a custom message in Spanish, never the platform's technical message. Exact
  text: «No se puede borrar este autor porque participa en algún libro. Quítalo de esos
  libros antes de borrarlo.» (owner decision; same approach as the location hierarchy in
  branch 002).
- Applies to deletes from the UI and from API/data loads. An author with no Libro-Autor
  records deletes normally.
- Phase 2 must make "the user sees the Spanish text, not the platform's" a checkable
  criterion (in branch 002 it was not known in advance which message wins).

### Org UI (owner-verified)

#### Tabs (owner decision)

| Object           | Tab | Icon               |
| ---------------- | --- | ------------------ |
| `Book__c`        | Yes | `Custom55: Books`  |
| `Author__c`      | Yes | `Custom83: Pencil` |
| `Book_Author__c` | No  | —                  |

- Libro-Autor records are created and seen only from the related lists on the Libro and Autor
  pages.

#### Page layouts and related lists (owner decision)

- **Libro** page — fields in this order: Título, Subtítulo, Es cómic, Estado de lectura,
  Etiquetas, Sinopsis. Related list «Autores» (Libro-Autor records of the book) with columns
  **Autor** and **Rol** (no Número column) and a «New» button; creating from it comes with the
  book pre-filled.
- **Autor** page — fields: Nombre, Alias, Biografía. Related list «Libros» with columns
  **Libro** and **Rol** (no Número column) and a «New» button; creating from it comes with the
  author pre-filled.
- **Libro-Autor** page — fields: Número (read-only), Libro, Autor, Rol.

#### Permission set `LibraryManager` (owner decision)

- `Book__c`, `Author__c`, `Book_Author__c`: Read, Create, Edit, Delete; no View All / Modify
  All.
- Tabs Libros and Autores: visible.
- Optional fields `Subtitle__c`, `Synopsis__c`, `Is_Comic__c`, `Tags__c`, `Alias__c`,
  `Biography__c`: readable and editable.
- Required fields (`Book_Author__c.Book__c`, `Book_Author__c.Author__c`, `Role__c`,
  `Reading_Status__c`): no field permission entry (the platform does not accept one for
  required fields; same as the required lookups in branch 002).

## Constraints

- sf-admin (`.claude/agents/sf-admin.md`) creates the declarative metadata in two steps —
  owner decision:
  1. A first task in which sf-admin creates only `Author__c` with its fields. The owner
     reviews the result before continuing.
  2. If it went well, sf-admin also creates the rest of the declarative objects and fields of
     this cycle. If not, the main agent creates them.
- The sf-admin agent definition is aligned with the owner's picklist rule (API name English
  PascalCase, label Spanish Title Case) — changed in this branch at the owner's request.
- Existing project rules: API names in English, labels in Spanish; user-facing messages
  custom, in Spanish, non-technical; org language `en_US` (no `gender` on objects);
  everything as metadata in git.

## Impact on existing behaviour

- None documented: the three objects do not exist yet, and no existing object is changed.
- Global value sets `Tag` and `ReadingStatus` are reused unchanged.
- `Saga__c` / `Universe__c` / `Collection__c` / `House__c` — "Nombre obligatorio y sin
  espacios en los extremos" and "Nombre único" → the same behaviour is required for
  `Author__c`; the existing objects' behaviour must not change.

## Acceptance (feature-level)

- A book with two authors, one as Autor and the other as Ilustrador, shows both with their
  role in its «Autores» related list, and each author shows that book with the role in their
  «Libros» related list. (owner-verified)
- Trying to delete an author that is in some book is rejected with «No se puede borrar este
  autor porque participa en algún libro. Quítalo de esos libros antes de borrarlo.»; an author
  in no book deletes normally.
- Deleting a book deletes its Libro-Autor records and leaves the authors.
- Two authors with the same name (ignoring case/accents/edge spaces) are rejected with «Ya
  existe un autor con ese nombre.»; a blank author name with «El nombre es obligatorio.»; a
  blank book title with «El título es obligatorio.»; edge spaces are removed from both.
- Two books with the same title are both saved.
- The same author twice in the same book is rejected with «Este autor ya está en este
  libro.», also when changing the author of an existing link; the book of a link cannot be
  changed.
- Rol accepts only Autor / Ilustrador / Autor e Ilustrador, required, default Autor; Estado
  de lectura required, default Pendiente.
- «VV.AA.» exists in the org, loaded from the seed data file with `sf data import tree`.
- Apex tests pass in bulk with coverage ≥ 90 % per class.
- Tabs with their icons, layouts, related lists and `LibraryManager` access look as specified
  in the org. (owner-verified)
- sf-admin has created `Author__c` and the owner has reviewed the result before the rest is
  created. (owner-verified)
- `docs/behaviour/` has files for `Book__c`, `Author__c`, `Book_Author__c`.

## Open questions

<!-- None. -->
