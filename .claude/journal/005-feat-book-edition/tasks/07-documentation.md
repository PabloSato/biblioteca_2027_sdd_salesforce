# Task 07 — Documentation of behaviours

Branch: feat/book-edition
Depends on: 01, 02, 03, 04, 05, 06
Next: none
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

Create `docs/behaviour/Edition__c.md` and `docs/behaviour/Book_Edition__c.md`, and update
`Book__c.md`, `Book_Author__c.md` and `Collection__c.md`, with exactly the entries below,
after checking each one against the code and metadata it cites.

## Context (spec slice)

- Structure: `.claude/templates/behaviour-template.md` (title `# <ObjectApiName> —
comportamientos`, the fixed intro paragraph, one `##` section per behaviour with the
  bullets **Tipo**, **Se dispara**, **Hace**, **Código**, **Desde**). Written in Spanish;
  API names and paths as they are. Existing files in `docs/behaviour/` show the style.
- Document what happens on save/delete that is not visible in the record. An entry that
  touches another object is repeated, summarised, in that object's file, with a link.
- `Default_Cover` (task 01) is a static resource with no save/delete behaviour: nothing to
  document for it.
- Known limitation from the spec (owner decision, out of scope to fix): rules are not
  checked on restore from the recycle bin. If, on restoring an edition, another one already
  has its ISBN, or on restoring a Libro-Edición its edition already has that book, the
  Unique flag prevents the restore with the platform's generic error, not the custom
  message.

## Work order

No Apex, no tests. For **every** entry, open each file in its **Código** line and check
that the behaviour, messages (character by character), field names and events match. If
anything differs, STOP and report to the owner — do not adapt the text or the code.
Markdown must pass `npm run prettier:verify` (the pre-commit runs Prettier on staged files).

### 1. Create `docs/behaviour/Edition__c.md`

Title `# Edition__c — comportamientos` + the template intro (with `Edition__c`), then these
sections, in this order (all `**Desde:** 005-feat-book-edition`):

1. `## Nombre obligatorio y sin espacios en los extremos` — **Tipo:** trigger (before
   insert/update). **Se dispara:** al crear o editar una edición, desde la interfaz o por
   API/cargas de datos. **Hace:** quita los espacios del principio y del final de `Name`
   (Nombre) antes de guardar. Si el nombre queda vacío, impide guardar con «El nombre es
   obligatorio.» en el campo Nombre. No comprueba que el nombre sea único: dos ediciones
   pueden llamarse igual. **Código:** `force-app/main/default/triggers/EditionTrigger.trigger`
   (→ `EditionHandler`).
2. `## Formato del ISBN` — **Tipo:** validación (`ISBN_Format`). **Se dispara:** al crear o
   editar una edición con ISBN, desde la interfaz o por API/cargas de datos. **Hace:** si
   `ISBN__c` tiene valor, solo admite 10 caracteres (9 dígitos y un dígito o una `X`
   mayúscula al final) o 13 dígitos, sin guiones ni espacios; si no, impide guardar con «El
   ISBN debe tener 10 caracteres (9 dígitos y un dígito o una X al final) o 13 dígitos, sin
   guiones ni espacios.» en el campo ISBN. No comprueba el dígito de control. Una `x`
   minúscula da este error y no se convierte. El sistema nunca modifica el ISBN escrito. Una
   edición sin ISBN se guarda. **Código:**
   `force-app/main/default/objects/Edition__c/validationRules/ISBN_Format.validationRule-meta.xml`.
3. `## ISBN único` — **Tipo:** unicidad. **Se dispara:** al crear una edición o al cambiarle
   el ISBN, desde la interfaz o por API/cargas de datos. **Hace:** impide guardar si otra
   edición ya tiene el mismo ISBN, con «Ya existe una edición con ese ISBN.» en el campo
   ISBN. Editar otros campos no lo vuelve a comprobar. Las ediciones sin ISBN no se comparan
   con nada: puede haber varias. Solo se comprueba un ISBN bien formado: uno mal formado da
   solo el error de formato, porque Salesforce solo conserva un error por campo. Si una
   misma carga trae dos ediciones con el mismo ISBN, se guarda la primera y se rechaza la
   siguiente. La marca de único de `ISBN__c` es solo una red de seguridad. **Código:**
   `force-app/main/default/triggers/EditionTrigger.trigger` (→ `EditionHandler`);
   `force-app/main/default/objects/Edition__c/fields/ISBN__c.field-meta.xml`.
4. `## Páginas obligatorias y número entero mayor que 0` — **Tipo:** campo obligatorio y
   validación (`Pages_Positive_Integer`). **Se dispara:** al crear o editar una edición,
   desde la interfaz o por API/cargas de datos. **Hace:** la plataforma impide guardar sin
   `Pages__c` (Páginas), también por API. Si vale 0, es negativo o tiene decimales (estos
   solo pueden llegar por API), impide guardar con «Las páginas deben ser un número entero
   mayor que 0.» en el campo Páginas. El sistema no redondea nada. **Código:**
   `force-app/main/default/objects/Edition__c/fields/Pages__c.field-meta.xml`;
   `force-app/main/default/objects/Edition__c/validationRules/Pages_Positive_Integer.validationRule-meta.xml`.
5. `## Tipo de edición obligatorio e Idiomas «Español» por defecto` — **Tipo:** campo
   obligatorio y valor por defecto. **Se dispara:** al crear o editar una edición, desde la
   interfaz o por API/cargas de datos. **Hace:** la plataforma impide guardar sin
   `Edition_Type__c` (Tipo de edición), que no tiene valor por defecto. Si se crea una
   edición sin `Languages__c` (Idiomas), se guarda con «Español» (`Spanish`), el valor por
   defecto del global value set `Language`, también por API. **Código:**
   `force-app/main/default/objects/Edition__c/fields/Edition_Type__c.field-meta.xml`;
   `force-app/main/default/objects/Edition__c/fields/Languages__c.field-meta.xml`;
   `force-app/main/default/globalValueSets/Language.globalValueSet-meta.xml`.
6. `## Nº en la colección: solo con colección y número entero mayor que 0` — **Tipo:**
   validación (`Collection_Number_Requires_Collection`, `Collection_Number_Positive_Integer`).
   **Se dispara:** al crear o editar una edición, desde la interfaz o por API/cargas de
   datos. **Hace:** sin colección (`Collection__c`), `Collection_Number__c` (Nº en la
   colección) tiene que estar vacío: si no, impide guardar con «El nº en la colección solo
   se puede indicar si la edición pertenece a una colección.». Con colección es opcional;
   si tiene valor y vale 0, es negativo o tiene decimales (estos solo por API), impide
   guardar con «El nº en la colección debe ser un número entero mayor que 0.». Las dos
   reglas nunca coinciden; ambos errores salen en el campo Nº en la colección. No es único
   y admite saltos (1, 2, 7). El sistema no redondea nada. **Código:**
   `force-app/main/default/objects/Edition__c/validationRules/Collection_Number_Requires_Collection.validationRule-meta.xml`;
   `force-app/main/default/objects/Edition__c/validationRules/Collection_Number_Positive_Integer.validationRule-meta.xml`.
7. `## Al borrar la edición se borran sus Libro-Edición` — **Tipo:** borrado en cascada
   (master-detail). **Se dispara:** al borrar una edición, desde la interfaz o por API/cargas
   de datos. **Hace:** una edición se puede borrar siempre; se borran con ella todos los
   registros de `Book_Edition__c` cuyo campo `Edition__c` apunta a ella. Los libros
   (`Book__c`) no cambian. **Código:**
   `force-app/main/default/objects/Book_Edition__c/fields/Edition__c.field-meta.xml`.
8. `## Su colección no se puede borrar (resumen)` — **Tipo:** restricción de borrado (en
   `Collection__c`). **Se dispara:** al intentar borrar la colección a la que apunta el
   campo `Collection__c` de la edición. **Hace:** mientras al menos una edición tenga esa
   colección, la colección no se puede borrar. Detalle en
   [Collection__c — No se puede borrar si tiene ediciones](Collection__c.md#no-se-puede-borrar-si-tiene-ediciones).
   **Código:** `force-app/main/default/triggers/CollectionTrigger.trigger` (→
   `LocationHandler`).
9. `## Limitación conocida: restaurar una edición desde la papelera` — **Tipo:** limitación
   conocida. **Se dispara:** al restaurar una edición desde la papelera. **Hace:** el nombre
   obligatorio y el ISBN único se comprueban al crear y al editar una edición, no al
   restaurarla. Si al restaurar una edición otra ya tiene su ISBN, la marca de único de
   `ISBN__c` impide restaurarla con el error genérico de la plataforma, no con el mensaje
   propio. **Código:** `force-app/main/default/triggers/EditionTrigger.trigger` (sin evento
   after undelete); `force-app/main/default/objects/Edition__c/fields/ISBN__c.field-meta.xml`.

### 2. Create `docs/behaviour/Book_Edition__c.md`

Title `# Book_Edition__c — comportamientos` + intro, then (all
`**Desde:** 005-feat-book-edition`):

1. `## Un libro solo una vez en cada edición` — **Tipo:** unicidad. **Se dispara:** al crear
   un Libro-Edición o al cambiarle el libro, desde la interfaz o por API/cargas de datos.
   **Hace:** impide guardar si otro Libro-Edición de la misma edición ya tiene ese libro,
   con «Este libro ya está en esta edición.» en el campo Libro. El mismo libro en ediciones
   distintas sí se permite. Si una misma carga trae dos veces el mismo par edición–libro, se
   guarda el primero y se rechaza el siguiente. Para comprobarlo, en cada guardado el
   sistema rellena el campo interno `Unique_Key__c` (Clave única) con el Id de la edición,
   `|` y el Id del libro (18 caracteres cada uno); cualquier valor escrito a mano o cargado
   por API se sobrescribe. La marca de único de `Unique_Key__c` es solo una red de
   seguridad. **Código:** `force-app/main/default/triggers/BookEditionTrigger.trigger` (→
   `BookEditionHandler`); `force-app/main/default/objects/Book_Edition__c/fields/Unique_Key__c.field-meta.xml`.
2. `## La edición no se puede cambiar` — **Tipo:** restricción de edición (master-detail no
   reasignable). **Se dispara:** al editar un Libro-Edición, desde la interfaz o por
   API/cargas de datos. **Hace:** el campo `Edition__c` no se puede cambiar después de crear
   el registro; para corregirlo hay que borrar el Libro-Edición y crearlo en la edición
   correcta. El libro sí se puede cambiar (vuelve a comprobar que no esté ya en la edición).
   **Código:** `force-app/main/default/objects/Book_Edition__c/fields/Edition__c.field-meta.xml`.
3. `## Se borra al borrar su edición (resumen)` — **Tipo:** borrado en cascada (en
   `Edition__c`). **Se dispara:** al borrar la edición a la que apunta el campo
   `Edition__c`. **Hace:** todos los Libro-Edición de esa edición se borran con ella; los
   libros no cambian. Detalle en
   [Edition__c — Al borrar la edición se borran sus Libro-Edición](Edition__c.md#al-borrar-la-edición-se-borran-sus-libro-edición).
   **Código:** `force-app/main/default/objects/Book_Edition__c/fields/Edition__c.field-meta.xml`.
4. `## Su libro no se puede borrar (resumen)` — **Tipo:** restricción de borrado (en
   `Book__c`). **Se dispara:** al intentar borrar el libro al que apunta el campo `Book__c`.
   **Hace:** mientras al menos un Libro-Edición tenga ese libro, el libro no se puede
   borrar. Detalle en
   [Book__c — No se puede borrar si tiene ediciones](Book__c.md#no-se-puede-borrar-si-tiene-ediciones).
   **Código:** `force-app/main/default/triggers/BookTrigger.trigger` (→ `LocationHandler`).
5. `## Limitación conocida: restaurar un Libro-Edición desde la papelera` — **Tipo:**
   limitación conocida. **Se dispara:** al restaurar un Libro-Edición desde la papelera.
   **Hace:** la regla «un libro solo una vez en cada edición» se comprueba al crear y al
   editar, no al restaurar. Si al restaurar un Libro-Edición su edición ya tiene ese libro,
   la marca de único de `Unique_Key__c` impide restaurarlo con el error genérico de la
   plataforma, no con el mensaje propio. **Código:**
   `force-app/main/default/triggers/BookEditionTrigger.trigger` (sin evento after undelete);
   `force-app/main/default/objects/Book_Edition__c/fields/Unique_Key__c.field-meta.xml`.

### 3. Update `docs/behaviour/Book__c.md`

- Section `## Al borrar el libro se borran sus Libro-Autor`: append to the end of its
  **Hace** line: « Si el libro tiene algún Libro-Edición, no se puede borrar y sus
  Libro-Autor tampoco se borran (ver [No se puede borrar si tiene ediciones](#no-se-puede-borrar-si-tiene-ediciones)).»
  Its **Desde** becomes `003-feat-book-author; ampliado en 005-feat-book-edition`. Nothing
  else in the section changes.
- New section, right after `## Su saga y su universo no se pueden borrar (resumen)` and
  before the known-limitation section: `## No se puede borrar si tiene ediciones` —
  **Tipo:** restricción de borrado (trigger before delete). **Se dispara:** al intentar
  borrar un libro, desde la interfaz o por API/cargas de datos. **Hace:** si al menos un
  registro de `Book_Edition__c` tiene en `Book__c` este libro, impide borrarlo con «No se
  puede borrar este libro porque tiene ediciones. Quítalo de esas ediciones antes de
  borrarlo.», como error del registro (no de un campo). Sus Libro-Autor tampoco se borran.
  Un libro sin ediciones se borra con normalidad. La restricción de borrado del campo
  `Book_Edition__c.Book__c` es solo una red de seguridad. **Código:**
  `force-app/main/default/triggers/BookTrigger.trigger` (→ `LocationHandler`);
  `force-app/main/default/objects/Book_Edition__c/fields/Book__c.field-meta.xml`.
  **Desde:** 005-feat-book-edition.

### 4. Update `docs/behaviour/Collection__c.md`

Append a new last section `## No se puede borrar si tiene ediciones` — **Tipo:**
restricción de borrado (trigger before delete). **Se dispara:** al intentar borrar una
colección, desde la interfaz o por API/cargas de datos. **Hace:** si al menos una edición
(`Edition__c`) tiene en `Collection__c` esta colección, impide borrarla con «No se puede
borrar esta colección porque tiene ediciones. Quítale las ediciones o asígnalas a otra
colección antes de borrarla.», como error del registro (no de un campo). Una colección sin
ediciones se borra con normalidad. La restricción de borrado del campo
`Edition__c.Collection__c` es solo una red de seguridad. **Código:**
`force-app/main/default/triggers/CollectionTrigger.trigger` (→ `LocationHandler`);
`force-app/main/default/objects/Edition__c/fields/Collection__c.field-meta.xml`.
**Desde:** 005-feat-book-edition.

### 5. Update `docs/behaviour/Book_Author__c.md`

- Section `## Un autor solo una vez en cada libro`: append to the end of its **Hace** line:
  « En cada guardado el sistema rellena el campo interno `Unique_Key__c` (Clave única) con
  el Id del libro, `|` y el Id del autor (18 caracteres cada uno); cualquier valor escrito
  a mano o cargado por API se sobrescribe. La marca de único de `Unique_Key__c` es solo una
  red de seguridad. Los Libro-Autor que ya existían se rellenaron con una actualización
  puntual.» Its **Código** line gains `; force-app/main/default/objects/Book_Author__c/fields/Unique_Key__c.field-meta.xml`.
  Its **Desde** becomes `003-feat-book-author; ampliado en 005-feat-book-edition`.
- Section `## Se borra al borrar su libro (resumen)`: append to the end of its **Hace**
  line: « Si el libro tiene algún Libro-Edición, el libro no se puede borrar y sus
  Libro-Autor se quedan (ver [Book__c — No se puede borrar si tiene ediciones](Book__c.md#no-se-puede-borrar-si-tiene-ediciones)).»
  Its **Desde** becomes `003-feat-book-author; ampliado en 005-feat-book-edition`.
- Nothing else changes.

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] Every entry checked against the code and metadata it cites (list each check at Gate
      B); no differences.
- [ ] The two new files follow the template; the three updated files change only as
      described (`git diff` reviewed); all links point to existing headings.
- [ ] `npm run prettier:verify` passes for the new and changed files.
- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-tests.sh` green (Apex tests in the org, ≥ 90 % per class; Jest if LWC).
- [ ] Gates pass with this task applied alone (no dependency on a later task).

No deploy: nothing under `force-app/` changes.

**Owner verification (only if the behaviour can only be seen in the org or is configured by clicks):**

- (none: documentation only)

## Out of scope for this task

- Any change under `force-app/`.
- Documenting `Default_Cover`, `Author__c`, `Saga__c`, `Universe__c` or the location
  hierarchy.
- Rewriting existing entries beyond what is listed.
