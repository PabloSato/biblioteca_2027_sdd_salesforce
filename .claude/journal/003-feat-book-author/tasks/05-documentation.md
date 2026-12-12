# Task 05 — Documentation of behaviours

Branch: feat/book-author
Depends on: 01, 03, 04 (documents their behaviour)
Next: none
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

Create `docs/behaviour/Book__c.md`, `docs/behaviour/Author__c.md` and
`docs/behaviour/Book_Author__c.md` describing what happens on save/delete that is not
visible in the record, with exactly the entries below.

## Context (spec slice)

- `Book__c` («Libro»): Name (Título) trimmed on create/edit; blank title rejected with «El
  título es obligatorio.» on Título; no uniqueness (two books may share a title).
  `Reading_Status__c` («Estado de lectura», global value set `ReadingStatus`) required,
  default `Pending` («Pendiente»), also via API.
- `Author__c` («Autor»): Name trimmed; blank → «El nombre es obligatorio.»; unique among
  authors via `RecordNameUniqueness` (ignores case, accents — `ñ` not folded, `ç` → `c` —
  and edge spaces; inner spaces count; first wins in a load), message «Ya existe un autor
  con ese nombre.». An author in at least one Libro-Autor cannot be deleted (trigger before
  delete via `LocationHandler.blockDeleteWithChildren` + lookup Restrict), message «No se
  puede borrar este autor porque participa en algún libro. Quítalo de esos libros antes de
  borrarlo.».
- `Book_Author__c` («Libro-Autor»): master-detail `Book__c` (not reparentable; deleting the
  book deletes its links, authors untouched); lookup `Author__c` required, Restrict; `Role__c`
  («Rol») restricted picklist `Author` / `Illustrator` / `AuthorAndIllustrator`, required,
  default `Author`. One link per author and book (`BookAuthorTrigger` →
  `BookAuthorHandler`): message «Este autor ya está en este libro.» on Autor, on create and
  on author change; first wins in a load.
- The seed record «VV.AA.» is data, not a save/delete behaviour: not documented here.
- Rule (CLAUDE.md § Phase 2): document what happens on save/delete that is not visible in
  the record. An entry that touches another object is repeated, summarised, in that
  object's file. Written in Spanish; API names and paths as they are.

## Work order

1. Create the three files below in `docs/behaviour/` (the folder already exists), each a
   copy of `.claude/templates/behaviour-template.md` with `<ObjectApiName>` replaced, the
   HTML comment removed, and the example section replaced by exactly the sections given
   here, in this order. Write them verbatim.
2. **Before writing**, check every entry against the code and metadata it cites
   (`force-app/main/default/triggers/BookTrigger.trigger`, `AuthorTrigger.trigger`,
   `BookAuthorTrigger.trigger`; `force-app/main/default/classes/BookHandler.cls`,
   `BookAuthorHandler.cls`, `RecordNameUniqueness.cls`, `LocationHandler.cls`; under
   `force-app/main/default/objects/` the fields `Book__c/fields/Reading_Status__c`,
   `Book_Author__c/fields/Book__c`, `Book_Author__c/fields/Author__c`,
   `Book_Author__c/fields/Role__c`; `force-app/main/default/globalValueSets/ReadingStatus`):
   trigger events, messages (character by character), defaults, restricted values,
   reparenting, delete constraint, first-wins in a load. **If any entry differs from the
   code or metadata, STOP and report it to the owner; do not adjust either side.**
3. Touch nothing under `force-app/` and no other file in `docs/`.

### `docs/behaviour/Book__c.md`

```markdown
# Book__c — comportamientos

Lo que pasa al guardar o borrar un registro de `Book__c` y no se ve en el propio registro. Los campos y sus tipos están en la metadata, no aquí.

## Título obligatorio y sin espacios en los extremos

- **Tipo:** trigger (before insert/update)
- **Se dispara:** al crear o editar un libro, desde la interfaz o por API/cargas de datos.
- **Hace:** quita los espacios del principio y del final de `Name` (Título) antes de guardar. Si el título queda vacío, impide guardar con «El título es obligatorio.» en el campo Título. No comprueba que el título sea único: dos libros pueden llamarse igual.
- **Código:** `force-app/main/default/triggers/BookTrigger.trigger` (→ `BookHandler`)
- **Desde:** 003-feat-book-author

## Estado de lectura obligatorio, «Pendiente» por defecto

- **Tipo:** campo obligatorio con valor por defecto
- **Se dispara:** al crear o editar un libro, desde la interfaz o por API/cargas de datos.
- **Hace:** si se crea un libro sin `Reading_Status__c`, se guarda con «Pendiente» (`Pending`), también por API. Si se intenta guardar con el campo vacío, la plataforma lo impide.
- **Código:** `force-app/main/default/objects/Book__c/fields/Reading_Status__c.field-meta.xml`; `force-app/main/default/globalValueSets/ReadingStatus.globalValueSet-meta.xml`
- **Desde:** 003-feat-book-author

## Al borrar el libro se borran sus Libro-Autor

- **Tipo:** borrado en cascada (master-detail)
- **Se dispara:** al borrar un libro, desde la interfaz o por API/cargas de datos.
- **Hace:** borra todos los registros de `Book_Author__c` cuyo campo `Book__c` apunta a este libro. Los autores (`Author__c`) no cambian.
- **Código:** `force-app/main/default/objects/Book_Author__c/fields/Book__c.field-meta.xml`
- **Desde:** 003-feat-book-author
```

### `docs/behaviour/Author__c.md`

```markdown
# Author__c — comportamientos

Lo que pasa al guardar o borrar un registro de `Author__c` y no se ve en el propio registro. Los campos y sus tipos están en la metadata, no aquí.

## Nombre obligatorio y sin espacios en los extremos

- **Tipo:** trigger (before insert/update)
- **Se dispara:** al crear o editar un autor, desde la interfaz o por API/cargas de datos.
- **Hace:** quita los espacios del principio y del final de `Name` antes de guardar. Si el nombre queda vacío, impide guardar con «El nombre es obligatorio.» en el campo Nombre.
- **Código:** `force-app/main/default/triggers/AuthorTrigger.trigger` (→ `RecordNameUniqueness`)
- **Desde:** 003-feat-book-author

## Nombre único

- **Tipo:** unicidad
- **Se dispara:** al crear un autor o al cambiarle el nombre, desde la interfaz o por API/cargas de datos.
- **Hace:** impide guardar si otro autor ya tiene el mismo nombre, con «Ya existe un autor con ese nombre.» en el campo Nombre. Al comparar no cuentan mayúsculas ni acentos (la `ñ` sí es distinta de la `n`; la `ç` equivale a `c`) ni los espacios de los extremos; los espacios interiores sí cuentan («J.R.R. Tolkien» y «J. R. R. Tolkien» son distintos). Solo compara con otros autores: un libro, una saga, etc. pueden llamarse igual. Si una misma carga trae dos nombres iguales, se guarda el primero y se rechaza el siguiente.
- **Código:** `force-app/main/default/triggers/AuthorTrigger.trigger` (→ `RecordNameUniqueness`)
- **Desde:** 003-feat-book-author

## No se puede borrar si participa en algún libro

- **Tipo:** restricción de borrado (trigger before delete + lookup Restrict)
- **Se dispara:** al borrar un autor, desde la interfaz o por API/cargas de datos.
- **Hace:** si algún Libro-Autor (`Book_Author__c`) tiene este autor en su campo `Author__c`, impide el borrado con «No se puede borrar este autor porque participa en algún libro. Quítalo de esos libros antes de borrarlo.». Un autor que no está en ningún libro se borra con normalidad.
- **Código:** `force-app/main/default/triggers/AuthorTrigger.trigger` (→ `LocationHandler`); `force-app/main/default/objects/Book_Author__c/fields/Author__c.field-meta.xml`
- **Desde:** 003-feat-book-author
```

### `docs/behaviour/Book_Author__c.md`

```markdown
# Book_Author__c — comportamientos

Lo que pasa al guardar o borrar un registro de `Book_Author__c` y no se ve en el propio registro. Los campos y sus tipos están en la metadata, no aquí.

## Un autor solo una vez en cada libro

- **Tipo:** unicidad
- **Se dispara:** al crear un Libro-Autor o al cambiarle el autor, desde la interfaz o por API/cargas de datos.
- **Hace:** impide guardar si otro Libro-Autor ya une el mismo libro con el mismo autor, sea cual sea el rol, con «Este autor ya está en este libro.» en el campo Autor. El mismo autor en libros distintos sí se permite. Cambiar solo el rol no vuelve a comprobarlo. Si una misma carga trae dos veces el mismo par libro–autor, se guarda el primero y se rechaza el siguiente.
- **Código:** `force-app/main/default/triggers/BookAuthorTrigger.trigger` (→ `BookAuthorHandler`)
- **Desde:** 003-feat-book-author

## Rol obligatorio, «Autor» por defecto y solo valores de la lista

- **Tipo:** campo obligatorio con valor por defecto (lista restringida)
- **Se dispara:** al crear o editar un Libro-Autor, desde la interfaz o por API/cargas de datos.
- **Hace:** si se crea sin `Role__c`, se guarda con «Autor» (`Author`), también por API. La plataforma impide guardarlo con el campo vacío o con un valor distinto de `Author`, `Illustrator` o `AuthorAndIllustrator`.
- **Código:** `force-app/main/default/objects/Book_Author__c/fields/Role__c.field-meta.xml`
- **Desde:** 003-feat-book-author

## El libro no se puede cambiar

- **Tipo:** restricción de edición (master-detail no reasignable)
- **Se dispara:** al editar un Libro-Autor, desde la interfaz o por API/cargas de datos.
- **Hace:** el campo `Book__c` no se puede cambiar después de crear el registro; para corregirlo hay que borrar el Libro-Autor y crearlo en el libro correcto. El autor y el rol sí se pueden cambiar.
- **Código:** `force-app/main/default/objects/Book_Author__c/fields/Book__c.field-meta.xml`
- **Desde:** 003-feat-book-author

## Se borra al borrar su libro (resumen)

- **Tipo:** borrado en cascada (en `Book__c`)
- **Se dispara:** al borrar el libro al que apunta el campo `Book__c`.
- **Hace:** todos los Libro-Autor de ese libro se borran con él; los autores no cambian. Detalle en [Book__c — Al borrar el libro se borran sus Libro-Autor](Book__c.md#al-borrar-el-libro-se-borran-sus-libro-autor).
- **Código:** `force-app/main/default/objects/Book_Author__c/fields/Book__c.field-meta.xml`
- **Desde:** 003-feat-book-author

## Su autor no se puede borrar (resumen)

- **Tipo:** restricción de borrado (en `Author__c`)
- **Se dispara:** al intentar borrar el autor al que apunta el campo `Author__c`.
- **Hace:** mientras al menos un Libro-Autor tenga ese autor, el autor no se puede borrar. Detalle en [Author__c — No se puede borrar si participa en algún libro](Author__c.md#no-se-puede-borrar-si-participa-en-algún-libro).
- **Código:** `force-app/main/default/triggers/AuthorTrigger.trigger` (→ `LocationHandler`)
- **Desde:** 003-feat-book-author
```

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] Every entry was checked against the code/metadata it cites and matches (trigger
      events, messages character by character, defaults, restricted values, reparenting,
      cascade, Restrict, first-wins in a load); any mismatch was reported and the task
      stopped.
- [ ] The three files exist under `docs/behaviour/` with exactly the content above, in the
      template's structure; nothing under `force-app/` and no other `docs/` file changed
      (`git status`).
- [ ] The two summary links point to existing headings in `Book__c.md` and `Author__c.md`.
- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-tests.sh` green (Apex tests in the org, ≥ 90 % per class; Jest if LWC).
- [ ] Deploy: not applicable — no changes under `force-app/`; stated as such at Gate B.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

**Owner verification (only if the behaviour can only be seen in the org or is configured by clicks):**

- None. The task closes at Gate B.

## Out of scope for this task

- Any change under `force-app/` (code or metadata), even if a mismatch is found.
- Changes to other `docs/behaviour/` files (Collection, Universe, Saga, House, Room,
  Bookcase, Shelf).
- Documenting tabs, icons, layouts, the permission set or the «VV.AA.» seed data.
