# Task 04 — Documentation of behaviours

Branch: feat/copy
Depends on: 01, 02, 03
Next: none
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

Create `docs/behaviour/Copy__c.md` and update `docs/behaviour/Edition__c.md` and
`docs/behaviour/Shelf__c.md`, with exactly the entries below, after checking each one
against the code and metadata it cites.

## Context (spec slice)

- Structure: `.claude/templates/behaviour-template.md` (title `# <ObjectApiName> —
comportamientos`, the fixed intro paragraph, one `##` section per behaviour with the
  bullets **Tipo**, **Se dispara**, **Hace**, **Código**, **Desde**). Written in Spanish;
  API names and paths as they are. Existing files in `docs/behaviour/` show the style.
- Document what happens on save/delete that is not visible in the record. An entry that
  touches another object is repeated, summarised, in that object's file, with a link.
- What this branch delivered: `Copy__c` («Copia»; `Edition__c` and `Shelf__c` required
  lookups with Restrict); `EditionTrigger` before delete → `LocationHandler` blocks deleting
  an edition with copies (task 02); `ShelfTrigger` before delete → `LocationHandler` blocks
  deleting a shelf with copies (task 03). The edition and the shelf of a copy can be changed
  with no check (nothing to document: nothing happens on save).
- Spec «Impact»: the `Edition__c` entry «Al borrar la edición se borran sus Libro-Edición»
  says today «una edición se puede borrar siempre» → no longer true. `Book_Edition__c.md`,
  `Book__c.md` and `Bookcase__c.md` do not change (spec acceptance lists only the three
  files of this task).

## Work order

No Apex, no tests. For **every** entry, open each file in its **Código** line and check
that the behaviour, messages (character by character), field names and events match. If
anything differs, STOP and report to the owner — do not adapt the text or the code.
Markdown must pass `npm run prettier:verify` (the pre-commit runs Prettier on staged files).

### 1. Create `docs/behaviour/Copy__c.md`

Title `# Copy__c — comportamientos` + the template intro (with `Copy__c`), then these
sections, in this order (both `**Desde:** 006-feat-copy`):

1. `## Su edición no se puede borrar (resumen)` — **Tipo:** restricción de borrado (en
   `Edition__c`). **Se dispara:** al intentar borrar la edición a la que apunta el campo
   `Edition__c` de una copia. **Hace:** mientras al menos una copia tenga esa edición, la
   edición no se puede borrar. Detalle en
   [Edition__c — No se puede borrar si tiene copias](Edition__c.md#no-se-puede-borrar-si-tiene-copias).
   **Código:** `force-app/main/default/triggers/EditionTrigger.trigger` (→
   `LocationHandler`).
2. `## Su balda no se puede borrar (resumen)` — **Tipo:** restricción de borrado (en
   `Shelf__c`). **Se dispara:** al intentar borrar la balda a la que apunta el campo
   `Shelf__c` de una copia. **Hace:** mientras al menos una copia tenga esa balda, la balda
   no se puede borrar. Detalle en
   [Shelf__c — No se puede borrar si tiene copias](Shelf__c.md#no-se-puede-borrar-si-tiene-copias).
   **Código:** `force-app/main/default/triggers/ShelfTrigger.trigger` (→
   `LocationHandler`).

### 2. Update `docs/behaviour/Edition__c.md`

- Section `## Al borrar la edición se borran sus Libro-Edición`: its **Hace** line becomes
  exactly: «Al borrar una edición se borran con ella todos los registros de
  `Book_Edition__c` cuyo campo `Edition__c` apunta a ella. Los libros (`Book__c`) no
  cambian. Si la edición tiene alguna copia, no se puede borrar y sus Libro-Edición tampoco
  se borran (ver [No se puede borrar si tiene copias](#no-se-puede-borrar-si-tiene-copias)).»
  Its **Desde** becomes `005-feat-book-edition; ampliado en 006-feat-copy`. Nothing else in
  the section changes.
- New section, right after that one and before `## Su colección no se puede borrar
(resumen)`: `## No se puede borrar si tiene copias` — **Tipo:** restricción de borrado
  (trigger before delete). **Se dispara:** al intentar borrar una edición, desde la
  interfaz o por API/cargas de datos. **Hace:** si al menos una copia (`Copy__c`) tiene en
  `Edition__c` esta edición, impide borrarla con «No se puede borrar esta edición porque
  tiene copias. Bórralas o asígnalas a otra edición antes de borrarla.», como error del
  registro (no de un campo). Sus Libro-Edición tampoco se borran. Una edición sin copias se
  borra con normalidad. La restricción de borrado del campo `Copy__c.Edition__c` es solo
  una red de seguridad. **Código:** `force-app/main/default/triggers/EditionTrigger.trigger`
  (→ `LocationHandler`); `force-app/main/default/objects/Copy__c/fields/Edition__c.field-meta.xml`.
  **Desde:** 006-feat-copy.

### 3. Update `docs/behaviour/Shelf__c.md`

New section, right after `## Nombre único dentro de su estantería` and before
`## Su estantería no se puede borrar (resumen)`: `## No se puede borrar si tiene copias` —
**Tipo:** restricción de borrado (trigger before delete). **Se dispara:** al intentar
borrar una balda, desde la interfaz o por API/cargas de datos. **Hace:** si al menos una
copia (`Copy__c`) tiene en `Shelf__c` esta balda, impide borrarla con «No se puede borrar
esta balda porque tiene copias. Bórralas o muévelas a otra balda antes de borrarla.», como
error del registro (no de un campo). Una balda sin copias se borra con normalidad. La
restricción de borrado del campo `Copy__c.Shelf__c` es solo una red de seguridad.
**Código:** `force-app/main/default/triggers/ShelfTrigger.trigger` (→ `LocationHandler`);
`force-app/main/default/objects/Copy__c/fields/Shelf__c.field-meta.xml`.
**Desde:** 006-feat-copy.

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] Every entry checked against the code and metadata it cites (list each check at Gate
      B); no differences.
- [ ] The new file follows the template; the two updated files change only as described
      (`git diff` reviewed); all links point to existing headings.
- [ ] `npm run prettier:verify` passes for the new and changed files.
- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-tests.sh` green (Apex tests in the org, ≥ 90 % per class; Jest if LWC).
- [ ] Gates pass with this task applied alone (no dependency on a later task).

No deploy: nothing under `force-app/` changes.

**Owner verification (only if the behaviour can only be seen in the org or is configured by clicks):**

- (none: documentation only)

## Out of scope for this task

- Any change under `force-app/`.
- `Book_Edition__c.md`, `Book__c.md`, `Bookcase__c.md` or any other behaviour file.
- Rewriting existing entries beyond what is listed.
