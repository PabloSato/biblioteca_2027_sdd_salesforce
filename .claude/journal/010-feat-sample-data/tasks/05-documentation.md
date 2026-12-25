# Task 05 — Documentation: «Ubicación» (`Location_Path__c`) in `docs/behaviour`

Branch: feat/sample-data
Depends on: 04
Next: none
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

Document in `docs/behaviour/` the cross-object formula «Ubicación» added in task 04, and
confirm the `All` list views of task 03 need no entry.

## Context (spec slice)

- What gets documented in `docs/behaviour/<ObjectApiName>.md`: what happens on save/delete
  that is not visible in the record (automations, validations, delete constraints,
  uniqueness, cross-object formulas). An entry that touches another object is repeated,
  summarised, in that object's file. Written in Spanish; API names and paths as they are.
  Structure: `.claude/templates/behaviour-template.md` (one `##` section per behaviour with
  the bullets **Tipo**, **Se dispara**, **Hace**, **Código**, **Desde**). The model for a
  cross-object formula is the section «Universo efectivo» of `docs/behaviour/Book__c.md`
  and its summary in `docs/behaviour/Universe__c.md`.
- Task 03 added 12 list views `listViews/All.listView-meta.xml` (one per object with a
  tab): UI only, nothing on save or delete → no entry.
- Task 04 added (spec, owner): a text formula field `Location_Path__c`, label «Ubicación»,
  on `Room__c`, `Bookcase__c`, `Shelf__c` and `Copy__c`, joining the names with « › »:
  `Room__c` = house; `Bookcase__c` = house › room; `Shelf__c` = house › room › bookcase;
  `Copy__c` = house › room › bookcase › shelf. The chain lookups are all required, so the
  path has no empty segments. Plus compact layouts, search layouts, a layout related-list
  column and list view columns: UI only → no entry of their own.
- Impact (spec): renaming a house, room, bookcase or shelf shows the new name in the
  «Ubicación» of everything below it without editing those records; moving a room,
  bookcase, shelf or copy to another parent changes its «Ubicación» with it. No
  validation, uniqueness or delete constraint changes.
- Branch tag for **Desde:** `010-feat-sample-data`.
- The project's reference branch is `develop` (owner, branch 010 task 02).

## Work order

### 1. Check what changed

Run, announced and alone in its call, `git diff develop --stat -- force-app`. Expected,
exactly, these files and nothing else:

- 12 × `force-app/main/default/objects/<Object>/listViews/All.listView-meta.xml`
  (`Author__c`, `Book__c`, `Book_List__c`, `Bookcase__c`, `Collection__c`, `Copy__c`,
  `Edition__c`, `House__c`, `Room__c`, `Saga__c`, `Shelf__c`, `Universe__c`);
- 4 × `objects/<Object>/fields/Location_Path__c.field-meta.xml` and 4 ×
  `objects/<Object>/compactLayouts/Location_Path.compactLayout-meta.xml` (`Room__c`,
  `Bookcase__c`, `Shelf__c`, `Copy__c`);
- the 4 `objects/<Object>/<Object>.object-meta.xml` of those objects;
- `layouts/Edition__c-Edition Layout.layout-meta.xml`;
- `permissionsets/LibraryManager.permissionset-meta.xml`.

Anything else → STOP and report it to the owner (a behaviour the plan did not foresee).

### 2. Check every entry against the code

Before writing, open each `Location_Path__c.field-meta.xml` and confirm its formula
matches what the entry below says for that object (segments and order, separator « › »).
If any differs, STOP and report.

### 3. Write the entries

Append each section at the END of the named file (after its last section), separated by one
blank line, exactly as written:

**`docs/behaviour/Room__c.md`** — two sections:

```markdown
## Ruta de ubicación

- **Tipo:** fórmula (entre objetos)
- **Se dispara:** cada vez que se muestra o se consulta la habitación; no hace falta guardarla.
- **Hace:** `Location_Path__c` (campo «Ubicación») muestra el nombre de la casa de la habitación (`House__c`). Si cambia el nombre de la casa o la habitación pasa a otra casa, la habitación lo muestra ya cambiado sin editarla.
- **Código:** `force-app/main/default/objects/Room__c/fields/Location_Path__c.field-meta.xml`
- **Desde:** 010-feat-sample-data

## Su nombre forma la ruta de ubicación de lo que contiene (resumen)

- **Tipo:** fórmula (en `Bookcase__c`, `Shelf__c` y `Copy__c`)
- **Se dispara:** al mostrar o consultar una estantería, balda o copia que cuelga de esta habitación.
- **Hace:** el nombre de la habitación aparece en la «Ubicación» de sus estanterías, de las baldas de esas estanterías y de las copias de esas baldas; si se cambia el nombre, todas lo muestran ya cambiado sin editarlas. Detalle en [Bookcase__c — Ruta de ubicación](Bookcase__c.md#ruta-de-ubicación), [Shelf__c — Ruta de ubicación](Shelf__c.md#ruta-de-ubicación) y [Copy__c — Ruta de ubicación](Copy__c.md#ruta-de-ubicación).
- **Código:** `force-app/main/default/objects/Bookcase__c/fields/Location_Path__c.field-meta.xml`; `force-app/main/default/objects/Shelf__c/fields/Location_Path__c.field-meta.xml`; `force-app/main/default/objects/Copy__c/fields/Location_Path__c.field-meta.xml`
- **Desde:** 010-feat-sample-data
```

**`docs/behaviour/Bookcase__c.md`** — two sections:

```markdown
## Ruta de ubicación

- **Tipo:** fórmula (entre objetos)
- **Se dispara:** cada vez que se muestra o se consulta la estantería; no hace falta guardarla.
- **Hace:** `Location_Path__c` (campo «Ubicación») muestra la ruta de la estantería desde la casa: casa › habitación (por ejemplo «Casa de ejemplo › Salón»). Si cambia el nombre de la casa o de la habitación, o la estantería pasa a otra habitación, la estantería lo muestra ya cambiado sin editarla.
- **Código:** `force-app/main/default/objects/Bookcase__c/fields/Location_Path__c.field-meta.xml`
- **Desde:** 010-feat-sample-data

## Su nombre forma la ruta de ubicación de lo que contiene (resumen)

- **Tipo:** fórmula (en `Shelf__c` y `Copy__c`)
- **Se dispara:** al mostrar o consultar una balda o copia que cuelga de esta estantería.
- **Hace:** el nombre de la estantería aparece en la «Ubicación» de sus baldas y de las copias de esas baldas; si se cambia el nombre, todas lo muestran ya cambiado sin editarlas. Detalle en [Shelf__c — Ruta de ubicación](Shelf__c.md#ruta-de-ubicación) y [Copy__c — Ruta de ubicación](Copy__c.md#ruta-de-ubicación).
- **Código:** `force-app/main/default/objects/Shelf__c/fields/Location_Path__c.field-meta.xml`; `force-app/main/default/objects/Copy__c/fields/Location_Path__c.field-meta.xml`
- **Desde:** 010-feat-sample-data
```

**`docs/behaviour/Shelf__c.md`** — two sections:

```markdown
## Ruta de ubicación

- **Tipo:** fórmula (entre objetos)
- **Se dispara:** cada vez que se muestra o se consulta la balda; no hace falta guardarla.
- **Hace:** `Location_Path__c` (campo «Ubicación») muestra la ruta de la balda desde la casa: casa › habitación › estantería (por ejemplo «Casa de ejemplo › Salón › Estantería del salón»). Si cambia el nombre de alguno de ellos, o la balda pasa a otra estantería, la balda lo muestra ya cambiado sin editarla.
- **Código:** `force-app/main/default/objects/Shelf__c/fields/Location_Path__c.field-meta.xml`
- **Desde:** 010-feat-sample-data

## Su nombre forma la ruta de ubicación de sus copias (resumen)

- **Tipo:** fórmula (en `Copy__c`)
- **Se dispara:** al mostrar o consultar una copia de esta balda.
- **Hace:** el nombre de la balda es el último tramo de la «Ubicación» de sus copias; si se cambia el nombre, las copias lo muestran ya cambiado sin editarlas. Detalle en [Copy__c — Ruta de ubicación](Copy__c.md#ruta-de-ubicación).
- **Código:** `force-app/main/default/objects/Copy__c/fields/Location_Path__c.field-meta.xml`
- **Desde:** 010-feat-sample-data
```

**`docs/behaviour/Copy__c.md`** — one section:

```markdown
## Ruta de ubicación

- **Tipo:** fórmula (entre objetos)
- **Se dispara:** cada vez que se muestra o se consulta la copia; no hace falta guardarla.
- **Hace:** `Location_Path__c` (campo «Ubicación») muestra dónde está la copia: casa › habitación › estantería › balda (por ejemplo «Casa de ejemplo › Salón › Estantería del salón › Balda 1»). Si cambia el nombre de alguno de ellos, o la copia pasa a otra balda, la copia lo muestra ya cambiado sin editarla.
- **Código:** `force-app/main/default/objects/Copy__c/fields/Location_Path__c.field-meta.xml`
- **Desde:** 010-feat-sample-data
```

**`docs/behaviour/House__c.md`** — one section:

```markdown
## Su nombre forma la ruta de ubicación de lo que contiene (resumen)

- **Tipo:** fórmula (en `Room__c`, `Bookcase__c`, `Shelf__c` y `Copy__c`)
- **Se dispara:** al mostrar o consultar una habitación, estantería, balda o copia que cuelga de esta casa.
- **Hace:** el nombre de la casa es el primer tramo de la «Ubicación» de todo lo que cuelga de ella; si se cambia el nombre, todos lo muestran ya cambiado sin editarlos. Detalle en [Room__c — Ruta de ubicación](Room__c.md#ruta-de-ubicación), [Bookcase__c — Ruta de ubicación](Bookcase__c.md#ruta-de-ubicación), [Shelf__c — Ruta de ubicación](Shelf__c.md#ruta-de-ubicación) y [Copy__c — Ruta de ubicación](Copy__c.md#ruta-de-ubicación).
- **Código:** `force-app/main/default/objects/Room__c/fields/Location_Path__c.field-meta.xml`; `force-app/main/default/objects/Bookcase__c/fields/Location_Path__c.field-meta.xml`; `force-app/main/default/objects/Shelf__c/fields/Location_Path__c.field-meta.xml`; `force-app/main/default/objects/Copy__c/fields/Location_Path__c.field-meta.xml`
- **Desde:** 010-feat-sample-data
```

No other file under `docs/` changes.

### 4. Checks

1. `npm run prettier:verify` (announced, alone): the five edited `docs/behaviour` files must
   not appear in its warnings (known warnings on 5 older files are out of scope). If
   Prettier would reformat an entry, STOP and report — do not change the text.
2. Gates, exactly as `.claude/instructions/gates.md` says.

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] Step 1 shows exactly the expected files under `force-app/`.
- [ ] Step 2: each formula matches its entry.
- [ ] The five files `House__c.md`, `Room__c.md`, `Bookcase__c.md`, `Shelf__c.md`,
      `Copy__c.md` end with exactly the sections above; no other file under `docs/` changed.
- [ ] The five files do not appear in `npm run prettier:verify` warnings.
- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-tests.sh` green (Apex tests in the org, ≥ 90 % per class).
- [ ] Deployed to `biblioteca` with no errors: nothing to deploy in this task (state it at
      Gate B).
- [ ] Gates pass with this task applied alone (no dependency on a later task).

**Owner verification:** none.

## Out of scope for this task

- Any file under `force-app/`, `data/` or `scripts/`.
- Entries for list views, compact layouts, search layouts or layout columns.
- Rewording existing sections of `docs/behaviour`.
