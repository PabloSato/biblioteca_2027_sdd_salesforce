# Task 05 — Documentation of behaviours

Branch: feat/book-saga-universe
Depends on: 01, 02, 03, 04 (documents their behaviour)
Next: none
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

Update `docs/behaviour/Book__c.md`, `docs/behaviour/Saga__c.md` and
`docs/behaviour/Universe__c.md` so they describe the new save/delete behaviours of this
branch and the known limitation on restore from the recycle bin, with exactly the content
below.

## Context (spec slice)

- `Book__c` (tasks 01–03): `BookTrigger` (before insert/update) → `BookHandler`:
  `trimAndRequireTitle` (unchanged) and `enforceSagaRules`. Rules, each `addError` on its
  field: with saga and no number → «Si el libro pertenece a una saga, indica su número en
  la saga.» (`Saga_Number__c`); without saga and with number → «El número en la saga solo
  se puede indicar si el libro pertenece a una saga.» (`Saga_Number__c`); with saga and own
  universe → «Un libro de una saga toma el universo de su saga: deja vacío el universo del
  libro.» (`Universe__c`); negative number, only checked when the book has a saga → «El
  número en la saga no puede ser negativo.» (`Saga_Number__c`); same number in the same
  saga → «Ya existe un libro con ese número en esta saga.» (`Saga_Number__c`), first wins
  in a load; a negative number is not checked for duplicates. Errors on different fields
  are shown together; at most one error per field (Salesforce keeps only one per field —
  owner decision, task 01). `Unique_Key__c` = 18-char saga Id + `|` + number with dot and 2
  decimals, null without saga, overwritten on every save; field Unique as safety net. 0 and
  decimals allowed; more than 2 decimals rounded by `BookHandler` to 2 decimals HALF_UP on
  every save, also via API (2.555 → 2.56), because the platform does not round on Apex
  saves (owner decision, task 01).
  `Effective_Universe__c`: formula, saga's universe if the book has a saga (empty if the
  saga has none), else own universe, else empty; HYPERLINK with the universe name, `_self`.
- Field labels since task 03 (owner decision): `Universe__c` = «Universo propio» (help text
  «Solo para libros sin saga: un libro de una saga toma el universo de su saga»);
  `Effective_Universe__c` = «Universo». The entries below name fields by these labels.
- `Saga__c` (task 04): `SagaTrigger` before delete → `LocationHandler.blockDeleteWithChildren`
  on `Book__c.Saga__c`, message «No se puede borrar esta saga porque tiene libros asociados.
  Quítale los libros o asígnalos a otra saga antes de borrarla.»; lookup Restrict.
- `Universe__c` (task 04): `UniverseTrigger` before delete, one message per case: sagas only
  (existing message), books only («…tiene libros asociados…»), sagas and books
  («…tiene sagas y libros asociados…»); books = own universe only (`Book__c.Universe__c`);
  lookup `Book__c.Universe__c` Restrict.
- Known limitation (owner decision): the rules are checked on create and edit, not on
  restore from the recycle bin. If on restore another book of the same saga has its number,
  the Unique flag of the key blocks the restore with the platform's generic error. If the
  only book of a saga is in the recycle bin, the saga can be deleted; what happens when that
  book is restored afterwards has not been checked and it could end up with a number and
  no saga.
- Rule (CLAUDE.md § Phase 2): document what happens on save/delete that is not visible in
  the record. An entry that touches another object is repeated, summarised, in that
  object's file. Written in Spanish; API names and paths as they are. The `Is_Comic__c`
  label, layouts, related lists and permissions are not behaviours: not documented.

## Work order

1. **Before writing**, check every entry against the code and metadata it cites:
   `force-app/main/default/triggers/BookTrigger.trigger`, `SagaTrigger.trigger`,
   `UniverseTrigger.trigger`; `force-app/main/default/classes/BookHandler.cls`,
   `LocationHandler.cls`; under `force-app/main/default/objects/Book__c/fields/` the files
   `Saga__c`, `Saga_Number__c`, `Universe__c`, `Unique_Key__c`, `Effective_Universe__c`:
   trigger events, messages (character by character), error fields, one error per field
   (negative only with saga, negative not checked for duplicates), key format, rounding in
   `BookHandler` (HALF_UP, 2 decimals), first-wins in a load, the formula, the labels
   «Universo propio» / «Universo», delete constraints, absence of an `after undelete`
   event. **If any entry differs from the code or metadata, STOP and
   report it to the owner; do not adjust either side.**
2. Overwrite the three files with exactly the content below (verbatim). Existing sections
   are kept as they are, except: in `Universe__c.md` the section «No se puede borrar si
   tiene sagas» is replaced by «No se puede borrar si tiene sagas o libros», and in
   `Saga__c.md` the section «Su universo no se puede borrar (resumen)» gets the new link.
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

## Saga, número en la saga y universo: reglas al guardar

- **Tipo:** trigger (before insert/update)
- **Se dispara:** al crear o editar un libro, desde la interfaz o por API/cargas de datos.
- **Hace:** impide guardar el libro si tiene saga (`Saga__c`) y no tiene número (`Saga_Number__c`), con «Si el libro pertenece a una saga, indica su número en la saga.» en el campo Nº en la saga; si no tiene saga y sí número, con «El número en la saga solo se puede indicar si el libro pertenece a una saga.» en Nº en la saga; si tiene saga y universo propio (`Universe__c`), aunque la saga no tenga universo, con «Un libro de una saga toma el universo de su saga: deja vacío el universo del libro.» en el campo Universo propio; y si tiene saga y el número es negativo, con «El número en la saga no puede ser negativo.» en Nº en la saga. El 0 y los decimales se admiten; con más de 2 decimales el sistema redondea el número a 2 decimales al guardar, también por API (la mitad hacia arriba: 2,555 → 2,56). Si el libro incumple reglas en campos distintos, se muestran todos esos errores a la vez; en un mismo campo sale solo uno, porque Salesforce solo conserva un error por campo: sin saga solo se avisa de que el número sobra, y un número negativo no se comprueba como repetido.
- **Código:** `force-app/main/default/triggers/BookTrigger.trigger` (→ `BookHandler`)
- **Desde:** 004-feat-book-saga-universe

## Número único dentro de la saga

- **Tipo:** unicidad
- **Se dispara:** al crear o editar un libro, desde la interfaz o por API/cargas de datos.
- **Hace:** impide guardar si otro libro de la misma saga ya tiene el mismo Nº en la saga, con «Ya existe un libro con ese número en esta saga.» en el campo Nº en la saga. En sagas distintas el mismo número sí se permite. Si una misma carga trae dos libros de la misma saga con el mismo número, se guarda el primero y se rechaza el siguiente. Para comprobarlo, en cada guardado el sistema rellena el campo interno `Unique_Key__c` (Clave única) con el Id de la saga (18 caracteres), `|` y el número con punto decimal y 2 decimales (por ejemplo, `…|2.50`), o lo deja vacío si el libro no tiene saga; cualquier valor escrito a mano o cargado por API se sobrescribe. La marca de único de `Unique_Key__c` es solo una red de seguridad.
- **Código:** `force-app/main/default/triggers/BookTrigger.trigger` (→ `BookHandler`); `force-app/main/default/objects/Book__c/fields/Unique_Key__c.field-meta.xml`
- **Desde:** 004-feat-book-saga-universe

## Universo efectivo

- **Tipo:** fórmula (entre objetos)
- **Se dispara:** cada vez que se muestra o se consulta el libro; no hace falta guardarlo.
- **Hace:** `Effective_Universe__c` (campo «Universo») muestra el nombre del universo del libro, enlazado a su registro (se abre en la misma pestaña): si el libro tiene saga, el universo de la saga (vacío si la saga no tiene universo); si no tiene saga, su universo propio (`Universe__c`, campo «Universo propio»); si no hay ninguno, vacío. Si cambia el universo de la saga o el nombre del universo, el libro lo muestra ya cambiado sin editarlo.
- **Código:** `force-app/main/default/objects/Book__c/fields/Effective_Universe__c.field-meta.xml`
- **Desde:** 004-feat-book-saga-universe

## Su saga y su universo no se pueden borrar (resumen)

- **Tipo:** restricción de borrado (en `Saga__c` y en `Universe__c`)
- **Se dispara:** al intentar borrar la saga a la que apunta el campo `Saga__c` del libro o el universo al que apunta su campo `Universe__c`.
- **Hace:** mientras al menos un libro tenga esa saga, la saga no se puede borrar; mientras al menos un libro tenga ese universo como universo propio, el universo no se puede borrar. Detalle en [Saga__c — No se puede borrar si tiene libros](Saga__c.md#no-se-puede-borrar-si-tiene-libros) y [Universe__c — No se puede borrar si tiene sagas o libros](Universe__c.md#no-se-puede-borrar-si-tiene-sagas-o-libros).
- **Código:** `force-app/main/default/triggers/SagaTrigger.trigger` (→ `LocationHandler`); `force-app/main/default/triggers/UniverseTrigger.trigger`
- **Desde:** 004-feat-book-saga-universe

## Limitación conocida: restaurar un libro desde la papelera

- **Tipo:** limitación conocida
- **Se dispara:** al restaurar un libro desde la papelera.
- **Hace:** las reglas de saga, número y universo y la unicidad del número se comprueban al crear y al editar un libro, no al restaurarlo. Si al restaurar un libro otro libro de la misma saga ya tiene su número, la marca de único de `Unique_Key__c` impide restaurarlo con el error genérico de la plataforma, no con el mensaje propio. Si el único libro de una saga está en la papelera, la saga puede borrarse (no cuenta como «con libros»); qué ocurre al restaurar después ese libro no se ha comprobado y podría quedar un libro con número y sin saga.
- **Código:** `force-app/main/default/triggers/BookTrigger.trigger` (sin evento after undelete); `force-app/main/default/objects/Book__c/fields/Unique_Key__c.field-meta.xml`
- **Desde:** 004-feat-book-saga-universe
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
- **Hace:** mientras al menos una saga tenga ese universo, el universo no se puede borrar. Detalle en [Universe__c — No se puede borrar si tiene sagas o libros](Universe__c.md#no-se-puede-borrar-si-tiene-sagas-o-libros).
- **Código:** `force-app/main/default/triggers/UniverseTrigger.trigger`
- **Desde:** 001-feat-catalog-base-objects

## No se puede borrar si tiene libros

- **Tipo:** restricción de borrado (trigger before delete + lookup Restrict)
- **Se dispara:** al borrar una saga, desde la interfaz o por API/cargas de datos.
- **Hace:** si algún libro (`Book__c`) tiene esta saga en su campo `Saga__c`, impide el borrado con «No se puede borrar esta saga porque tiene libros asociados. Quítale los libros o asígnalos a otra saga antes de borrarla.». Una saga sin libros se borra con normalidad. Los libros que están en la papelera no cuentan (ver [Book__c — Limitación conocida: restaurar un libro desde la papelera](Book__c.md#limitación-conocida-restaurar-un-libro-desde-la-papelera)).
- **Código:** `force-app/main/default/triggers/SagaTrigger.trigger` (→ `LocationHandler`); `force-app/main/default/objects/Book__c/fields/Saga__c.field-meta.xml`
- **Desde:** 004-feat-book-saga-universe

## Número de sus libros único dentro de la saga (resumen)

- **Tipo:** unicidad (en `Book__c`)
- **Se dispara:** al crear o editar un libro de esta saga.
- **Hace:** dos libros de la misma saga no pueden tener el mismo Nº en la saga; en sagas distintas sí. Detalle en [Book__c — Número único dentro de la saga](Book__c.md#número-único-dentro-de-la-saga).
- **Código:** `force-app/main/default/triggers/BookTrigger.trigger` (→ `BookHandler`)
- **Desde:** 004-feat-book-saga-universe

## Su universo es el universo efectivo de sus libros (resumen)

- **Tipo:** fórmula (en `Book__c`)
- **Se dispara:** cada vez que se muestra o se consulta un libro de esta saga.
- **Hace:** los libros de la saga muestran en su campo «Universo» (`Effective_Universe__c`, el universo efectivo) el universo de la saga (vacío si no tiene); si se cambia el universo de la saga, sus libros lo muestran ya cambiado sin editarlos. Detalle en [Book__c — Universo efectivo](Book__c.md#universo-efectivo).
- **Código:** `force-app/main/default/objects/Book__c/fields/Effective_Universe__c.field-meta.xml`
- **Desde:** 004-feat-book-saga-universe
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

## No se puede borrar si tiene sagas o libros

- **Tipo:** restricción de borrado (trigger before delete; para los libros, además, lookup Restrict)
- **Se dispara:** al borrar un universo, desde la interfaz o por API/cargas de datos.
- **Hace:** impide el borrado con un único mensaje según lo que tenga el universo. Si solo tiene sagas (alguna `Saga__c` con este universo en su campo `Universe__c`): «No se puede borrar este universo porque tiene sagas asociadas. Quítale las sagas o asígnalas a otro universo antes de borrarlo.». Si solo tiene libros (algún `Book__c` con este universo en su campo `Universe__c`, «Universo propio»): «No se puede borrar este universo porque tiene libros asociados. Quítale los libros o asígnalos a otro universo antes de borrarlo.». Si tiene sagas y libros a la vez: «No se puede borrar este universo porque tiene sagas y libros asociados. Quítaselos o asígnalos a otro universo antes de borrarlo.». Solo cuentan como libros los que tienen este universo como universo propio; los que llegan a él a través de una saga ya los cubre el bloqueo por sagas. Un universo sin sagas ni libros se borra con normalidad.
- **Código:** `force-app/main/default/triggers/UniverseTrigger.trigger`; `force-app/main/default/objects/Book__c/fields/Universe__c.field-meta.xml`
- **Desde:** 001-feat-catalog-base-objects (sagas); 004-feat-book-saga-universe (libros)

## Universo efectivo de los libros (resumen)

- **Tipo:** fórmula (en `Book__c`)
- **Se dispara:** cada vez que se muestra o se consulta un libro.
- **Hace:** un libro muestra este universo en su campo «Universo» (`Effective_Universe__c`, el universo efectivo) si es su universo propio o el universo de su saga; si cambia el nombre del universo, los libros lo muestran ya cambiado sin editarlos. Detalle en [Book__c — Universo efectivo](Book__c.md#universo-efectivo).
- **Código:** `force-app/main/default/objects/Book__c/fields/Effective_Universe__c.field-meta.xml`
- **Desde:** 004-feat-book-saga-universe
```

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] Every entry was checked against the code/metadata it cites and matches (trigger
      events, messages character by character, error fields, one error per field, key
      format, rounding in `BookHandler`, first-wins in a load, formula, labels, Restrict,
      no `after undelete`); any mismatch was reported and the task stopped.
- [ ] The three files have exactly the content above; nothing under `force-app/` and no
      other `docs/` file changed (`git status`).
- [ ] Every cross-file link points to an existing heading (`Saga__c.md`,
      `Universe__c.md`, `Book__c.md` anchors above).
- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-tests.sh` green (Apex tests in the org, ≥ 90 % per class; Jest if LWC).
- [ ] Deploy: not applicable — no changes under `force-app/`; stated as such at Gate B.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

**Owner verification (only if the behaviour can only be seen in the org or is configured by clicks):**

- None. The task closes at Gate B.

## Out of scope for this task

- Any change under `force-app/` (code or metadata), even if a mismatch is found.
- Changes to other `docs/behaviour/` files.
- Documenting the `Is_Comic__c` label, layouts, related lists or the permission set.
