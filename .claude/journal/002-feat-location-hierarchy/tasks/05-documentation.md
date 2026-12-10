# Task 05 — Documentation of behaviours

Branch: feat/location-hierarchy
Depends on: 01, 02, 03, 04 (documents their behaviour)
Next: none
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

Create `docs/behaviour/House__c.md`, `docs/behaviour/Room__c.md`,
`docs/behaviour/Bookcase__c.md` and `docs/behaviour/Shelf__c.md` describing what happens on
save/delete that is not visible in the record, with exactly the entries below.

## Context (spec slice)

- Hierarchy Casa (`House__c`) → Habitación (`Room__c`, lookup `House__c`) → Estantería
  (`Bookcase__c`, lookup `Room__c`) → Balda (`Shelf__c`, lookup `Bookcase__c`). Each
  lookup is required, delete constraint Restrict, editable (children can be moved).
- All four: stored Name trimmed; blank name rejected with «El nombre es obligatorio.» on
  Name; a record rejected for blank name gets no uniqueness check.
- Casa: name unique in the whole system via `RecordNameUniqueness` (ignores case, accents —
  `ñ` not folded, `ç` → `c` — and edge spaces; inner spaces count; first wins in a load);
  message «Ya existe una casa con ese nombre.»; only compares with other casas.
- Children: name unique inside the parent via `Unique_Key__c` (= 18-char parent Id + `|` +
  lowercased trimmed name; always computed by the system on create/update, any user value
  overwritten; field Unique as safety net). Case and edge spaces ignored; inner spaces and
  **accents count**. On create, rename and move; first wins in a load. Messages:
  Habitación «Ya existe una habitación con ese nombre en esta casa.»; Estantería «Ya existe
  una estantería con ese nombre en esta habitación.»; Balda «Ya existe una balda con ese
  nombre en esta estantería.».
- Known, accepted difference (must be documented): Casa ignores accents, the three
  children do not, until text normalization arrives.
- Delete blocks (trigger before delete + Restrict), messages: Casa «No se puede borrar esta
  casa porque tiene habitaciones. Bórralas o muévelas a otra casa antes de borrarla.»;
  Habitación «No se puede borrar esta habitación porque tiene estanterías. Bórralas o
  muévelas a otra habitación antes de borrarla.»; Estantería «No se puede borrar esta
  estantería porque tiene baldas. Bórralas o muévelas a otra estantería antes de
  borrarla.». Balda deletes normally.
- Rule (CLAUDE.md § Phase 2): document what happens on save/delete that is not visible in
  the record. An entry that touches another object is repeated, summarised, in that
  object's file. Written in Spanish; API names and paths as they are.

## Work order

1. Create the four files below in `docs/behaviour/` (the folder already exists), each a
   copy of `.claude/templates/behaviour-template.md` with `<ObjectApiName>` replaced, the
   HTML comment removed, and the example section replaced by exactly the sections given
   here, in this order. Write them verbatim.
2. **Before writing**, check every entry against the code and metadata it cites
   (`force-app/main/default/triggers/HouseTrigger.trigger`, `RoomTrigger.trigger`,
   `BookcaseTrigger.trigger`, `ShelfTrigger.trigger`,
   `force-app/main/default/classes/LocationHandler.cls`,
   `force-app/main/default/classes/RecordNameUniqueness.cls`, and under
   `force-app/main/default/objects/` the lookup fields `Room__c/fields/House__c`,
   `Bookcase__c/fields/Room__c`, `Shelf__c/fields/Bookcase__c` and the three
   `Unique_Key__c` fields): trigger events, messages (character by character), key format,
   folding rules, batch behaviour, delete constraint. **If any entry differs from the code
   or metadata, STOP and report it to the owner; do not adjust either side.**
3. Touch nothing under `force-app/` and no other file in `docs/`.

### `docs/behaviour/House__c.md`

```markdown
# House__c — comportamientos

Lo que pasa al guardar o borrar un registro de `House__c` y no se ve en el propio registro. Los campos y sus tipos están en la metadata, no aquí.

## Nombre obligatorio y sin espacios en los extremos

- **Tipo:** trigger (before insert/update)
- **Se dispara:** al crear o editar una casa, desde la interfaz o por API/cargas de datos.
- **Hace:** quita los espacios del principio y del final de `Name` antes de guardar. Si el nombre queda vacío, impide guardar con «El nombre es obligatorio.» en el campo Nombre.
- **Código:** `force-app/main/default/triggers/HouseTrigger.trigger` (→ `RecordNameUniqueness`)
- **Desde:** 002-feat-location-hierarchy

## Nombre único

- **Tipo:** unicidad
- **Se dispara:** al crear una casa o al cambiarle el nombre, desde la interfaz o por API/cargas de datos.
- **Hace:** impide guardar si otra casa ya tiene el mismo nombre, con «Ya existe una casa con ese nombre.» en el campo Nombre. Al comparar no cuentan mayúsculas ni acentos (la `ñ` sí es distinta de la `n`; la `ç` equivale a `c`) ni los espacios de los extremos; los espacios interiores sí cuentan. Solo compara con otras casas: una habitación, una saga, etc. pueden llamarse igual. Si una misma carga trae dos nombres iguales, se guarda el primero y se rechaza el siguiente. Diferencia conocida y aceptada: en las casas los acentos no cuentan, pero en habitaciones, estanterías y baldas sí cuentan, hasta que llegue la normalización de texto.
- **Código:** `force-app/main/default/triggers/HouseTrigger.trigger` (→ `RecordNameUniqueness`)
- **Desde:** 002-feat-location-hierarchy

## No se puede borrar si tiene habitaciones

- **Tipo:** restricción de borrado (trigger before delete + lookup Restrict)
- **Se dispara:** al borrar una casa, desde la interfaz o por API/cargas de datos.
- **Hace:** si alguna habitación (`Room__c`) tiene esta casa en su campo `House__c`, impide el borrado con «No se puede borrar esta casa porque tiene habitaciones. Bórralas o muévelas a otra casa antes de borrarla.». Una casa sin habitaciones se borra con normalidad.
- **Código:** `force-app/main/default/triggers/HouseTrigger.trigger` (→ `LocationHandler`); `force-app/main/default/objects/Room__c/fields/House__c.field-meta.xml`
- **Desde:** 002-feat-location-hierarchy
```

### `docs/behaviour/Room__c.md`

```markdown
# Room__c — comportamientos

Lo que pasa al guardar o borrar un registro de `Room__c` y no se ve en el propio registro. Los campos y sus tipos están en la metadata, no aquí.

## Nombre obligatorio y sin espacios en los extremos

- **Tipo:** trigger (before insert/update)
- **Se dispara:** al crear o editar una habitación, desde la interfaz o por API/cargas de datos.
- **Hace:** quita los espacios del principio y del final de `Name` antes de guardar. Si el nombre queda vacío, impide guardar con «El nombre es obligatorio.» en el campo Nombre.
- **Código:** `force-app/main/default/triggers/RoomTrigger.trigger` (→ `LocationHandler`)
- **Desde:** 002-feat-location-hierarchy

## Clave única calculada por el sistema

- **Tipo:** trigger (before insert/update)
- **Se dispara:** al crear o editar una habitación, desde la interfaz o por API/cargas de datos.
- **Hace:** rellena `Unique_Key__c` con el Id de 18 caracteres de la casa, una barra vertical `|` y el nombre en minúsculas sin espacios en los extremos (por ejemplo `a0B5g00000AbCdEFGH|salón`). Se recalcula siempre, así que cualquier valor que escriba o cargue el usuario se sobrescribe. El campo es único en la base de datos como red de seguridad.
- **Código:** `force-app/main/default/triggers/RoomTrigger.trigger` (→ `LocationHandler`)
- **Desde:** 002-feat-location-hierarchy

## Nombre único dentro de su casa

- **Tipo:** unicidad
- **Se dispara:** al crear una habitación, al cambiarle el nombre o al moverla a otra casa, desde la interfaz o por API/cargas de datos.
- **Hace:** impide guardar si otra habitación de la misma casa ya tiene el mismo nombre, con «Ya existe una habitación con ese nombre en esta casa.» en el campo Nombre. En casas distintas sí puede repetirse. Al comparar no cuentan mayúsculas ni los espacios de los extremos; los espacios interiores y los acentos sí cuentan («Salón» y «Salon» pueden convivir en la misma casa). Si una misma carga trae dos habitaciones iguales en la misma casa, se guarda la primera y se rechaza la siguiente. Diferencia conocida y aceptada: en las casas los acentos no cuentan, aquí sí, hasta que llegue la normalización de texto.
- **Código:** `force-app/main/default/triggers/RoomTrigger.trigger` (→ `LocationHandler`)
- **Desde:** 002-feat-location-hierarchy

## No se puede borrar si tiene estanterías

- **Tipo:** restricción de borrado (trigger before delete + lookup Restrict)
- **Se dispara:** al borrar una habitación, desde la interfaz o por API/cargas de datos.
- **Hace:** si alguna estantería (`Bookcase__c`) tiene esta habitación en su campo `Room__c`, impide el borrado con «No se puede borrar esta habitación porque tiene estanterías. Bórralas o muévelas a otra habitación antes de borrarla.». Una habitación sin estanterías se borra con normalidad.
- **Código:** `force-app/main/default/triggers/RoomTrigger.trigger` (→ `LocationHandler`); `force-app/main/default/objects/Bookcase__c/fields/Room__c.field-meta.xml`
- **Desde:** 002-feat-location-hierarchy

## Su casa no se puede borrar (resumen)

- **Tipo:** restricción de borrado (en `House__c`)
- **Se dispara:** al intentar borrar la casa a la que apunta el campo `House__c` de una habitación.
- **Hace:** mientras al menos una habitación tenga esa casa, la casa no se puede borrar. Detalle en [House__c — No se puede borrar si tiene habitaciones](House__c.md#no-se-puede-borrar-si-tiene-habitaciones).
- **Código:** `force-app/main/default/triggers/HouseTrigger.trigger` (→ `LocationHandler`)
- **Desde:** 002-feat-location-hierarchy
```

### `docs/behaviour/Bookcase__c.md`

```markdown
# Bookcase__c — comportamientos

Lo que pasa al guardar o borrar un registro de `Bookcase__c` y no se ve en el propio registro. Los campos y sus tipos están en la metadata, no aquí.

## Nombre obligatorio y sin espacios en los extremos

- **Tipo:** trigger (before insert/update)
- **Se dispara:** al crear o editar una estantería, desde la interfaz o por API/cargas de datos.
- **Hace:** quita los espacios del principio y del final de `Name` antes de guardar. Si el nombre queda vacío, impide guardar con «El nombre es obligatorio.» en el campo Nombre.
- **Código:** `force-app/main/default/triggers/BookcaseTrigger.trigger` (→ `LocationHandler`)
- **Desde:** 002-feat-location-hierarchy

## Clave única calculada por el sistema

- **Tipo:** trigger (before insert/update)
- **Se dispara:** al crear o editar una estantería, desde la interfaz o por API/cargas de datos.
- **Hace:** rellena `Unique_Key__c` con el Id de 18 caracteres de la habitación, una barra vertical `|` y el nombre en minúsculas sin espacios en los extremos. Se recalcula siempre, así que cualquier valor que escriba o cargue el usuario se sobrescribe. El campo es único en la base de datos como red de seguridad.
- **Código:** `force-app/main/default/triggers/BookcaseTrigger.trigger` (→ `LocationHandler`)
- **Desde:** 002-feat-location-hierarchy

## Nombre único dentro de su habitación

- **Tipo:** unicidad
- **Se dispara:** al crear una estantería, al cambiarle el nombre o al moverla a otra habitación, desde la interfaz o por API/cargas de datos.
- **Hace:** impide guardar si otra estantería de la misma habitación ya tiene el mismo nombre, con «Ya existe una estantería con ese nombre en esta habitación.» en el campo Nombre. En habitaciones distintas sí puede repetirse. Al comparar no cuentan mayúsculas ni los espacios de los extremos; los espacios interiores y los acentos sí cuentan. Si una misma carga trae dos estanterías iguales en la misma habitación, se guarda la primera y se rechaza la siguiente. Diferencia conocida y aceptada: en las casas los acentos no cuentan, aquí sí, hasta que llegue la normalización de texto.
- **Código:** `force-app/main/default/triggers/BookcaseTrigger.trigger` (→ `LocationHandler`)
- **Desde:** 002-feat-location-hierarchy

## No se puede borrar si tiene baldas

- **Tipo:** restricción de borrado (trigger before delete + lookup Restrict)
- **Se dispara:** al borrar una estantería, desde la interfaz o por API/cargas de datos.
- **Hace:** si alguna balda (`Shelf__c`) tiene esta estantería en su campo `Bookcase__c`, impide el borrado con «No se puede borrar esta estantería porque tiene baldas. Bórralas o muévelas a otra estantería antes de borrarla.». Una estantería sin baldas se borra con normalidad.
- **Código:** `force-app/main/default/triggers/BookcaseTrigger.trigger` (→ `LocationHandler`); `force-app/main/default/objects/Shelf__c/fields/Bookcase__c.field-meta.xml`
- **Desde:** 002-feat-location-hierarchy

## Su habitación no se puede borrar (resumen)

- **Tipo:** restricción de borrado (en `Room__c`)
- **Se dispara:** al intentar borrar la habitación a la que apunta el campo `Room__c` de una estantería.
- **Hace:** mientras al menos una estantería tenga esa habitación, la habitación no se puede borrar. Detalle en [Room__c — No se puede borrar si tiene estanterías](Room__c.md#no-se-puede-borrar-si-tiene-estanterías).
- **Código:** `force-app/main/default/triggers/RoomTrigger.trigger` (→ `LocationHandler`)
- **Desde:** 002-feat-location-hierarchy
```

### `docs/behaviour/Shelf__c.md`

```markdown
# Shelf__c — comportamientos

Lo que pasa al guardar o borrar un registro de `Shelf__c` y no se ve en el propio registro. Los campos y sus tipos están en la metadata, no aquí.

## Nombre obligatorio y sin espacios en los extremos

- **Tipo:** trigger (before insert/update)
- **Se dispara:** al crear o editar una balda, desde la interfaz o por API/cargas de datos.
- **Hace:** quita los espacios del principio y del final de `Name` antes de guardar. Si el nombre queda vacío, impide guardar con «El nombre es obligatorio.» en el campo Nombre.
- **Código:** `force-app/main/default/triggers/ShelfTrigger.trigger` (→ `LocationHandler`)
- **Desde:** 002-feat-location-hierarchy

## Clave única calculada por el sistema

- **Tipo:** trigger (before insert/update)
- **Se dispara:** al crear o editar una balda, desde la interfaz o por API/cargas de datos.
- **Hace:** rellena `Unique_Key__c` con el Id de 18 caracteres de la estantería, una barra vertical `|` y el nombre en minúsculas sin espacios en los extremos. Se recalcula siempre, así que cualquier valor que escriba o cargue el usuario se sobrescribe. El campo es único en la base de datos como red de seguridad.
- **Código:** `force-app/main/default/triggers/ShelfTrigger.trigger` (→ `LocationHandler`)
- **Desde:** 002-feat-location-hierarchy

## Nombre único dentro de su estantería

- **Tipo:** unicidad
- **Se dispara:** al crear una balda, al cambiarle el nombre o al moverla a otra estantería, desde la interfaz o por API/cargas de datos.
- **Hace:** impide guardar si otra balda de la misma estantería ya tiene el mismo nombre, con «Ya existe una balda con ese nombre en esta estantería.» en el campo Nombre. En estanterías distintas sí puede repetirse. Al comparar no cuentan mayúsculas ni los espacios de los extremos; los espacios interiores y los acentos sí cuentan. Si una misma carga trae dos baldas iguales en la misma estantería, se guarda la primera y se rechaza la siguiente. Diferencia conocida y aceptada: en las casas los acentos no cuentan, aquí sí, hasta que llegue la normalización de texto.
- **Código:** `force-app/main/default/triggers/ShelfTrigger.trigger` (→ `LocationHandler`)
- **Desde:** 002-feat-location-hierarchy

## Su estantería no se puede borrar (resumen)

- **Tipo:** restricción de borrado (en `Bookcase__c`)
- **Se dispara:** al intentar borrar la estantería a la que apunta el campo `Bookcase__c` de una balda.
- **Hace:** mientras al menos una balda tenga esa estantería, la estantería no se puede borrar. Detalle en [Bookcase__c — No se puede borrar si tiene baldas](Bookcase__c.md#no-se-puede-borrar-si-tiene-baldas).
- **Código:** `force-app/main/default/triggers/BookcaseTrigger.trigger` (→ `LocationHandler`)
- **Desde:** 002-feat-location-hierarchy
```

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] Every entry was checked against the code/metadata it cites and matches (trigger
      events, messages character by character, key format, folding rules, first-wins in a
      single load, delete blocks and Restrict); any mismatch was reported and the task
      stopped.
- [ ] The four files exist under `docs/behaviour/` with exactly the content above, in the
      template's structure; nothing under `force-app/` and no other `docs/` file changed
      (`git status`).
- [ ] The three summary links point to existing headings in `House__c.md`, `Room__c.md`
      and `Bookcase__c.md`.
- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-tests.sh` green (Apex tests in the org, ≥ 90 % per class; Jest if LWC).
- [ ] Deploy: not applicable — no changes under `force-app/`; stated as such at Gate B.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

**Owner verification (only if the behaviour can only be seen in the org or is configured by clicks):**

- None. The task closes at Gate B.

## Out of scope for this task

- Any change under `force-app/` (code or metadata), even if a mismatch is found.
- Changes to `docs/behaviour/Collection__c.md`, `Universe__c.md`, `Saga__c.md`.
- Documenting tabs, icons, layouts or the permission set (not save/delete behaviour).
