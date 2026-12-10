# Task 06 — Documentation of behaviours

Branch: feat/catalog-base-objects
Depends on: 02, 03, 04 (documents their behaviour)
Next: none
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

Create `docs/behaviour/Collection__c.md`, `docs/behaviour/Universe__c.md` and
`docs/behaviour/Saga__c.md` describing what happens on save/delete that is not visible in
the record, with exactly the entries below.

## Context (spec slice)

- Collection, Saga and Universe: the name is the standard record name (free text, up to 80
  characters). A record cannot be saved without a name.
- A record cannot be saved with a name already used by another record of the **same**
  object. Uniqueness is per object: a Collection and a Saga may share a name.
- Duplicate comparison ignores upper/lower case AND accents. `ñ` is NOT folded to `n`; `ç`
  IS folded to `c` (owner decision). The name is stored as typed except that leading/
  trailing spaces are removed. Inner spaces DO count.
- Checked on create and on rename, from the UI and from data loads/API. In a single load
  with two matching names, the first is saved and the later one is rejected.
- Messages on the Name field: Collection "Ya existe una colección con ese nombre."; Saga
  "Ya existe una saga con ese nombre."; Universe "Ya existe un universo con ese nombre.";
  blank name (any of the three) "El nombre es obligatorio."
- `Saga__c.Universe__c` ("Universo") is an optional lookup to `Universe__c`.
- Deleting a Universe that has at least one Saga is blocked, from the UI and from
  data loads/API, with: "No se puede borrar este universo porque tiene sagas asociadas.
  Quítale las sagas o asígnalas a otro universo antes de borrarlo." Deleting a Universe
  with no Sagas is allowed.
- Rule (CLAUDE.md § Phase 2): document what happens on save/delete that is not visible in
  the record. An entry that touches another object is repeated, summarised, in that
  object's file. Written in Spanish; API names and paths as they are.

## Work order

1. Create the folder `docs/behaviour/` (it does not exist yet) and the three files below,
   each a copy of `.claude/templates/behaviour-template.md` with `<ObjectApiName>`
   replaced, the HTML comment removed, and the template's example section replaced by
   exactly the sections given here, in this order. Write them verbatim.
2. **Before writing**, check every entry against the code and metadata it cites
   (`force-app/main/default/triggers/CollectionTrigger.trigger`,
   `force-app/main/default/triggers/SagaTrigger.trigger`,
   `force-app/main/default/triggers/UniverseTrigger.trigger`,
   `force-app/main/default/classes/RecordNameUniqueness.cls`,
   `force-app/main/default/objects/Saga__c/fields/Universe__c.field-meta.xml`): trigger
   events, messages (character by character), folding rules, batch behaviour. **If any
   entry differs from the code or metadata, STOP and report it to the owner; do not adjust
   either side.**
3. Touch nothing under `force-app/`.

### `docs/behaviour/Collection__c.md`

```markdown
# Collection__c — comportamientos

Lo que pasa al guardar o borrar un registro de `Collection__c` y no se ve en el propio registro. Los campos y sus tipos están en la metadata, no aquí.

## Nombre obligatorio y sin espacios en los extremos

- **Tipo:** trigger (before insert/update)
- **Se dispara:** al crear o editar una colección, desde la interfaz o por API/cargas de datos.
- **Hace:** quita los espacios del principio y del final de `Name` antes de guardar. Si el nombre queda vacío, impide guardar con «El nombre es obligatorio.» en el campo Nombre.
- **Código:** `force-app/main/default/triggers/CollectionTrigger.trigger` (→ `RecordNameUniqueness`)
- **Desde:** 001-feat-catalog-base-objects

## Nombre único

- **Tipo:** unicidad
- **Se dispara:** al crear una colección o al cambiarle el nombre, desde la interfaz o por API/cargas de datos.
- **Hace:** impide guardar si otra colección ya tiene el mismo nombre, con «Ya existe una colección con ese nombre.» en el campo Nombre. Al comparar no cuentan mayúsculas ni acentos (la `ñ` sí es distinta de la `n`; la `ç` equivale a `c`) ni los espacios de los extremos; los espacios interiores sí cuentan. Solo compara con otras colecciones: una saga o un universo pueden llamarse igual. Si una misma carga trae dos nombres iguales, se guarda el primero y se rechaza el siguiente.
- **Código:** `force-app/main/default/triggers/CollectionTrigger.trigger` (→ `RecordNameUniqueness`)
- **Desde:** 001-feat-catalog-base-objects
```

### `docs/behaviour/Universe__c.md`

```markdown
# Universe__c — comportamientos

Lo que pasa al guardar o borrar un registro de `Universe__c` y no se ve en el propio registro. Los campos y sus tipos están en la metadata, no aquí.

## Nombre obligatorio y sin espacios en los extremos

- **Tipo:** trigger (before insert/update)
- **Se dispara:** al crear o editar un universo, desde la interfaz o por API/cargas de datos.
- **Hace:** quita los espacios del principio y del final de `Name` antes de guardar. Si el nombre queda vacío, impide guardar con «El nombre es obligatorio.» en el campo Nombre.
- **Código:** `force-app/main/default/triggers/UniverseTrigger.trigger` (→ `RecordNameUniqueness`)
- **Desde:** 001-feat-catalog-base-objects

## Nombre único

- **Tipo:** unicidad
- **Se dispara:** al crear un universo o al cambiarle el nombre, desde la interfaz o por API/cargas de datos.
- **Hace:** impide guardar si otro universo ya tiene el mismo nombre, con «Ya existe un universo con ese nombre.» en el campo Nombre. Al comparar no cuentan mayúsculas ni acentos (la `ñ` sí es distinta de la `n`; la `ç` equivale a `c`) ni los espacios de los extremos; los espacios interiores sí cuentan. Solo compara con otros universos: una colección o una saga pueden llamarse igual. Si una misma carga trae dos nombres iguales, se guarda el primero y se rechaza el siguiente.
- **Código:** `force-app/main/default/triggers/UniverseTrigger.trigger` (→ `RecordNameUniqueness`)
- **Desde:** 001-feat-catalog-base-objects

## No se puede borrar si tiene sagas

- **Tipo:** restricción de borrado (trigger before delete)
- **Se dispara:** al borrar un universo, desde la interfaz o por API/cargas de datos.
- **Hace:** si alguna saga (`Saga__c`) tiene este universo en su campo `Universe__c`, impide el borrado con «No se puede borrar este universo porque tiene sagas asociadas. Quítale las sagas o asígnalas a otro universo antes de borrarlo.». Un universo sin sagas se borra con normalidad.
- **Código:** `force-app/main/default/triggers/UniverseTrigger.trigger`
- **Desde:** 001-feat-catalog-base-objects
```

### `docs/behaviour/Saga__c.md`

```markdown
# Saga__c — comportamientos

Lo que pasa al guardar o borrar un registro de `Saga__c` y no se ve en el propio registro. Los campos y sus tipos están en la metadata, no aquí.

## Nombre obligatorio y sin espacios en los extremos

- **Tipo:** trigger (before insert/update)
- **Se dispara:** al crear o editar una saga, desde la interfaz o por API/cargas de datos.
- **Hace:** quita los espacios del principio y del final de `Name` antes de guardar. Si el nombre queda vacío, impide guardar con «El nombre es obligatorio.» en el campo Nombre.
- **Código:** `force-app/main/default/triggers/SagaTrigger.trigger` (→ `RecordNameUniqueness`)
- **Desde:** 001-feat-catalog-base-objects

## Nombre único

- **Tipo:** unicidad
- **Se dispara:** al crear una saga o al cambiarle el nombre, desde la interfaz o por API/cargas de datos.
- **Hace:** impide guardar si otra saga ya tiene el mismo nombre, con «Ya existe una saga con ese nombre.» en el campo Nombre. Al comparar no cuentan mayúsculas ni acentos (la `ñ` sí es distinta de la `n`; la `ç` equivale a `c`) ni los espacios de los extremos; los espacios interiores sí cuentan. Solo compara con otras sagas: una colección o un universo pueden llamarse igual. Si una misma carga trae dos nombres iguales, se guarda el primero y se rechaza el siguiente.
- **Código:** `force-app/main/default/triggers/SagaTrigger.trigger` (→ `RecordNameUniqueness`)
- **Desde:** 001-feat-catalog-base-objects

## Su universo no se puede borrar (resumen)

- **Tipo:** restricción de borrado (en `Universe__c`)
- **Se dispara:** al intentar borrar el universo al que apunta el campo `Universe__c` de una saga.
- **Hace:** mientras al menos una saga tenga ese universo, el universo no se puede borrar. Detalle en [Universe__c — No se puede borrar si tiene sagas](Universe__c.md#no-se-puede-borrar-si-tiene-sagas).
- **Código:** `force-app/main/default/triggers/UniverseTrigger.trigger`
- **Desde:** 001-feat-catalog-base-objects
```

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] Every entry was checked against the code/metadata it cites and matches (trigger
      events, messages character by character, folding of `ñ`/`ç`, first-wins in a single
      load, delete block); any mismatch was reported and the task stopped.
- [ ] The three files exist under `docs/behaviour/` with exactly the content above, in the
      template's structure, and nothing under `force-app/` changed (`git status`).
- [ ] The link in `Saga__c.md` points to an existing heading in `Universe__c.md`.
- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-tests.sh` green (Apex tests in the org, ≥ 90 % per class; Jest if LWC).
- [ ] Deploy: not applicable — no changes under `force-app/`; stated as such at Gate B.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

**Owner verification (only if the behaviour can only be seen in the org or is configured by clicks):**

- None. The task closes at Gate B.

## Out of scope for this task

- Any change under `force-app/` (code or metadata), even if a mismatch is found.
- Documenting the Global Value Sets, tabs, icons, layouts or the permission set (not
  save/delete behaviour).
- Any other object or file in `docs/`.
