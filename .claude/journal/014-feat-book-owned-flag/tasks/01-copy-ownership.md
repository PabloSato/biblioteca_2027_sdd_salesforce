# Task 01 — copy-ownership

Branch: feat/book-owned-flag
Depends on: none
Next: 02
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

Libro tiene el campo «Lo tengo» (`Book__c.Is_Owned__c`), visible y de solo lectura, y el
sistema lo recalcula al crear, mover o borrar copias (`Copy__c`), con la clase compartida
`BookOwnership` que también usarán la tarea 02 (Libro-Edición) y la 03 (cálculo inicial).

## Context (spec slice)

Copiado del spec (`014-spec.md`). El ejecutor no necesita abrir el spec.

### Modelo que interviene (estado actual)

- `Book__c` (Libro): la obra. Puede existir sin ediciones ni copias.
- `Edition__c` (Edición): una publicación concreta. Solo existe mientras tenga al menos una
  copia (se borra sola al quedarse sin copias).
- `Copy__c` (Copia): el ejemplar físico. Lookup obligatorio `Edition__c` a Edición, que no
  permite borrar una edición con copias.
- `Book_Edition__c` (Libro-Edición): vínculo N:M entre libro y edición. `Edition__c` es
  master-detail sin reparenting (borrar la edición borra sus vínculos); `Book__c` es un
  lookup obligatorio que no permite borrar un libro con ediciones.
- Antología: una edición vinculada a varios libros.

### Campo «Lo tengo»

- `Book__c.Is_Owned__c`: Checkbox, etiqueta «Lo tengo», false por defecto.
- Vale true si existe al menos una copia (`Copy__c`) de alguna edición vinculada al libro
  por un Libro-Edición; false en caso contrario.
- Solo lo escribe el sistema. En `LibraryManager` y `LibraryReader` es de lectura sin
  edición.
- En la página Lightning de Libro se muestra en la sección «Información», justo después de
  «Estado de lectura» (`Reading_Status__c`) y antes de «Etiquetas», como solo lectura.
- En el page layout `Book Layout` de Libro se añade igual: sección «Información», después de
  «Estado de lectura», como solo lectura, para que layout y página Lightning sigan iguales.
- En la list view «Todos los registros» (`All`) de Libro se añade como columna, después de
  «Estado de lectura». No se crean list views nuevas.

### Cuándo se recalcula (la parte de copias)

Se recalcula en los libros afectados, en la misma transacción, al:

- crear una copia: los libros de su edición;
- cambiar una copia de edición: los libros de la edición antigua y los de la nueva;
- borrar una copia: los libros de su edición.

(Crear, borrar o cambiar el libro de un Libro-Edición es la tarea 02.)

Reglas que valen en todos los casos:

- Cuando la edición de origen se queda sin copias y se borra sola (con sus Libro-Edición en
  cascada), sus libros también se recalculan, aunque Salesforce no lance los triggers de
  Libro-Edición en ese borrado.
- Perder una copia no implica pasar a false: un libro que conserva copias por la misma u
  otra edición sigue en true.
- Una misma operación puede afectar a varios libros (antologías): todos quedan bien.
- Al terminar un alta con `BookService` (edición, sus vínculos y una copia en una sola
  transacción), el campo queda en true en todos los libros vinculados.
- Solo se actualizan los libros cuyo valor cambia.
- Si el recálculo falla, falla la operación entera (crear, mover o borrar la copia; el alta
  con `BookService`) con el mensaje de la plataforma, sin texto propio, como en la
  autolimpieza: el campo nunca queda desfasado.
- Funciona con lotes de 200 registros sin superar los límites de Apex.

### Constraints

- Recálculo en Apex, siguiendo el patrón de triggers y handlers del repo: ni roll-up summary
  ni flow.
- El campo es de solo lectura para el usuario, pero las operaciones de un usuario con
  `LibraryManager` deben poder actualizarlo.
- El cálculo inicial (tarea 03) reutiliza la misma clase que los triggers.

### Lo que ya existe y no cambia

- `CopyHandler.deleteEditionsLeftWithoutCopies` (after update / after delete) borra la
  edición que se queda sin copias con `delete as user`, y con ella, en cascada y sin
  triggers, sus Libro-Edición. `EditionTrigger` (after delete) borra después la colección
  vacía. El recálculo tiene que saber qué libros estaban vinculados a esa edición antes de
  que los vínculos desaparezcan.
- `BookService.createEdition` / `createBook` insertan, en este orden, la edición, sus
  Libro-Edición y la copia, con `Database.insert(..., false, AccessLevel.USER_MODE)`, y
  deshacen todo si un paso devuelve error. `BookService` no cambia.
- Actualizar un `Book__c` lanza `BookTrigger` (before / after update). Con solo
  `Is_Owned__c` cambiado no cambia el nombre, la saga ni el universo, así que sus reglas no
  rechazan ni borran nada (análisis parcial: un libro guardado antes de una regla actual que
  hoy la incumpla haría fallar el recálculo; si aparece, parar y avisar al owner).
- `Book__c`, `Edition__c`, `Copy__c` y `Shelf__c` tienen sharing `ReadWrite`.

## Work order

Orden obligatorio: metadata → stub → tests (`test-writer`) → red → implementación.

### 1. Metadata

**Campo — `sf-admin`** (skill `custom-object-metadata`):

- `force-app/main/default/objects/Book__c/fields/Is_Owned__c.field-meta.xml`, igual que
  `Is_Comic__c`: `fullName` `Is_Owned__c`, `defaultValue` `false`, `label` «Lo tengo»,
  `trackTrending` `false`, `type` `Checkbox`. Nada más.
- `LibraryManager`: `fieldPermissions` de `Book__c.Is_Owned__c` con `readable` `true` y
  `editable` `false`, en su sitio alfabético (justo después de `Book__c.Is_Comic__c`).

**`LibraryReader`: sin cambios.** Ya da lectura sin edición del campo: en `Book__c` tiene
`allowRead` `true`, `allowEdit` `false` y `viewAllFields` `true`, y no tiene ninguna entrada
`fieldPermissions` (ningún otro campo la tiene). Si el deploy o algo del entorno
contradice esto, parar y avisar al owner.

**Interfaz — agente principal:**

- `force-app/main/default/flexipages/Book_Record_Page.flexipage-meta.xml`: un
  `itemInstances` nuevo justo después del de `Record.Reading_Status__c` y antes del de
  `Record.Tags__c`, con `fieldInstanceProperties` `uiBehavior` = `readonly`, `fieldItem`
  `Record.Is_Owned__c`, `identifier` `RecordIs_Owned_cField`.
- `force-app/main/default/layouts/Book__c-Book Layout.layout-meta.xml`: un `layoutItems`
  con `behavior` `Readonly` y `field` `Is_Owned__c`, justo después del de
  `Reading_Status__c` y antes del de `Tags__c`.
- `force-app/main/default/objects/Book__c/listViews/All.listView-meta.xml`:
  `<columns>Is_Owned__c</columns>` justo después de `<columns>Reading_Status__c</columns>`.

### 2. Stub — agente principal

`force-app/main/default/classes/BookOwnership.cls` (+ `-meta.xml`, generado con
`sf apex generate class` o copiado de otra clase), `public with sharing`, con exactamente:

```apex
/** Recalculates Book__c.Is_Owned__c and saves only the books whose value changes. */
public static Integer recalculate(Set<Id> bookIds) { return 0; }

/** Ids of the books linked by a Book_Edition__c to any of the given editions. */
public static Set<Id> booksOfEditions(Set<Id> editionIds) { return new Set<Id>(); }
```

### 3. Tests — `test-writer`

Delegar en `test-writer`, una prueba por criterio de la «Definition of done»:

- **`BookOwnershipTest`** (nuevo): O1, llamando a `BookOwnership.recalculate` directamente.
- **`CopyTriggerTest`** (existente): C1, C2, C3 y C4 (C4 amplía un test que ya existe).

Indicaciones para `test-writer`:

- Para poner un libro en un valor «equivocado» o de partida, el test lo escribe con un
  `update new Book__c(Id = ..., Is_Owned__c = ...)` directo después de montar los datos (el
  DML del test no comprueba permisos de campo). Así el red no depende de que el alta de la
  copia ya funcione.
- Las ediciones de los tests se crean con `Skip_Copy_Guard__c = true`, `Pages__c` y
  `Edition_Type__c` (por ejemplo `'Pocket'`), como en `CopyTriggerTest`; los libros, con
  `Skip_Author_Guard__c = true` y `TestDataFactory.insertDefaultAuthor()` antes.
- C1 corre como un usuario de prueba con el perfil `Minimum Access - Salesforce` y el
  permission set `LibraryManager` asignado (`PermissionSetAssignment`), dentro de
  `System.runAs`; los datos de partida los crea el usuario del test fuera del `runAs`. Si
  crear el usuario falla (por ejemplo `LICENSE_LIMIT_EXCEEDED`), parar y avisar al owner.
- La existencia se comprueba con `SELECT COUNT() … WHERE Id = :id`; el valor, releyendo
  `Is_Owned__c`.

### Existing tests to adjust

- `CopyTriggerTest.bulkMoveDeletesEachSourceEdition`: se amplía para que sea el test de 200
  de esta tarea (una sola prueba de 200 por trigger, `.claude/rules/testing.md`). Se crean
  200 libros, uno vinculado (Libro-Edición) a cada edición de origen, y otro libro vinculado
  a la edición destino. Antes de `Test.startTest()`, con las 201 copias ya creadas, se
  comprueba que los 201 libros tienen `Is_Owned__c` = true (alta de 200 copias). Después
  del movimiento se comprueba que los 200 libros de origen tienen false y el de la edición
  destino true. Las aserciones que ya tiene se quedan tal cual.

No se cambia nada más en métodos existentes. El agente principal leyó `CopyTriggerTest`,
`BookEditionTriggerTest` y `TestDataFactory`, y buscó en `force-app/main/default/classes`
`Limits.`, `LastModifiedDate` y `SystemModstamp` sin resultados: ningún test cuenta DML ni
fechas de modificación de libros. Es un análisis parcial: el resto de la suite se comprueba
en el pre-push.

### 4. Red esperado (`scripts/gates/run-red.sh`)

| Test (criterio) | Esperado en red     | Por qué                                                                                            |
| --------------- | ------------------- | -------------------------------------------------------------------------------------------------- |
| O1              | Rojo en la aserción | El stub devuelve 0 y no cambia nada: A sigue en false y B en true.                                 |
| C1              | Rojo en la aserción | Sin trigger after insert en `Copy__c`, el libro sigue en false.                                    |
| C2              | Rojo en la aserción | Nadie recalcula: A sigue en true (forzado) y B en false.                                           |
| C3              | Rojo en la aserción | Nadie recalcula: A sigue en true (forzado). B en true pasa en red: es la guarda de «otra edición». |
| C4              | Rojo en la aserción | Los 201 libros siguen en false antes del movimiento (las aserciones de antes pasan, como hoy).     |

No probado:

- El valor por defecto false: es `defaultValue` de la plataforma (C1 lo lee al partir, pero
  no es su objetivo).
- Borrar la última copia de un libro con una sola edición: lo cubre el libro A de C3.
- Borrar una copia cuando quedan otras en la misma edición: es la misma regla («alguna copia
  de alguna edición») que el libro B de C3.
- Borrar 200 copias de una vez: es el mismo camino que mover 200 (libros de las ediciones de
  las que salen las copias, que se borran solas), probado en C4.
- Cambiar solo la balda de una copia: no puede cambiar el valor.
- El alta con `BookService`: inserta los Libro-Edición antes de la copia, así que es el alta
  de una copia (C1) sobre libros ya vinculados; la antología sale de que se recalculan
  todos los libros de la edición (C3).
- Todo o nada si el recálculo falla: no se puede forzar sin código solo para tests. Es la
  plataforma, que deshace la operación cuando la excepción de DML no se captura.
- Solo lectura en `LibraryManager` y `LibraryReader`: permisos de campo de la plataforma.
- Restaurar desde la papelera: fuera del alcance.

### 5. Implementación

- **`BookOwnership.recalculate(Set<Id> bookIds)`**: para cada libro de `bookIds` que
  exista, calcula el valor según la regla del spec (true si hay al menos una `Copy__c` de
  alguna edición vinculada al libro por un `Book_Edition__c`) y guarda solo los libros cuyo
  `Is_Owned__c` cambia. Devuelve cuántos libros ha guardado. Con `bookIds` vacío o nulo,
  devuelve 0 sin consultas. Consultas `WITH USER_MODE`, sin SOQL ni DML en bucles, con
  `WHERE` acotado a los Ids recibidos.
  - **El guardado de los libros va en modo sistema**:
    `Database.update(changedBooks, true, AccessLevel.SYSTEM_MODE)`. Es la única forma de
    que un usuario con `LibraryManager`, que solo puede leer el campo, haga operaciones que
    lo cambian (constraint del spec); C1 lo prueba. Solo ese DML va en modo sistema, y solo
    escribe `Id` e `Is_Owned__c`. Sin `try/catch` (todo o nada).
- **`BookOwnership.booksOfEditions(Set<Id> editionIds)`**: los `Book__c` de los
  `Book_Edition__c` de esas ediciones; vacío si `editionIds` es vacío o nulo, sin consulta.
- **`CopyHandler`**: método público nuevo
  `recalculateBookOwnership(List<Copy__c> newRecords, List<Copy__c> oldRecords)`
  (insert: `newRecords`, `oldRecords` nulo; update: ambos; delete: `newRecords` nulo,
  `oldRecords`). Reúne las ediciones afectadas: en insert, la de cada copia nueva; en
  delete, la de cada copia borrada; en update, la antigua y la nueva de cada copia cuyo
  `Edition__c` cambia (cambiar solo la balda no reúne nada). Llama a
  `BookOwnership.recalculate(BookOwnership.booksOfEditions(editionIds))`; sin ediciones, no
  hace nada.
- **`CopyTrigger`**: pasa a `after insert, after update, after delete`. Primero
  `CopyHandler.recalculateBookOwnership(Trigger.new, Trigger.old)`; después, solo si no es
  insert, `CopyHandler.deleteEditionsLeftWithoutCopies(...)` como hoy. El orden importa: el
  recálculo corre mientras los Libro-Edición de la edición que se va a borrar sola todavía
  existen, así que encuentra sus libros; como esa edición ya no tiene copias, el valor
  calculado es el mismo que después del borrado.
- `BookService`, `EditionTrigger`, `BookEditionTrigger` y `BookTrigger` no cambian.
- Al acabar, la respuesta final lleva la línea `**⚠️ Warning:**` de
  `.claude/rules/apex-safe-defaults.md` por el `AccessLevel.SYSTEM_MODE` de
  `BookOwnership.recalculate`.

## Definition of done

**Automatic checks (agent verifies, in order):**

Mecanismo (`BookOwnershipTest`):

- [ ] O1 — Corrige en los dos sentidos y solo guarda lo que cambia: el libro A está
      vinculado a la edición E1, que tiene una copia, y tiene false; el libro B no tiene
      Libro-Edición y tiene true; el libro C está vinculado a la edición E2, que tiene una
      copia, y tiene true. `BookOwnership.recalculate({A, B, C})` → devuelve 2,
      `Limits.getDmlRows()` sube exactamente 2 durante la llamada, A tiene true, B false y
      C true.

Copia (`CopyTriggerTest`):

- [ ] C1 — Alta como `LibraryManager`: el libro B está vinculado a la edición E, sin copias,
      y tiene false. Un usuario con solo `LibraryManager` crea una copia de E → B tiene true.
- [ ] C2 — Mover: el libro A está vinculado solo a E1, que tiene una única copia, y tiene
      true; el libro B está vinculado solo a E2, sin copias, y tiene false. La copia pasa a
      E2 → E1 ya no existe, A tiene false y B true.
- [ ] C3 — Antología: la edición E, con una sola copia, está vinculada a los libros A y B; B
      también está vinculado a E2, que tiene una copia. A y B tienen true. Se borra la copia
      de E → E ya no existe, A tiene false y B sigue en true.
- [ ] C4 — Lote de 200 (test ampliado `bulkMoveDeletesEachSourceEdition`): con las copias
      creadas, los 200 libros de origen y el de destino tienen true; las 200 copias pasan,
      en un solo update, a la edición destino → además de lo que ya comprueba, los 200
      libros de origen tienen false y el de destino true; sin pasar los límites.

Metadata (revisión del diff):

- [ ] `Is_Owned__c` como se describe; `LibraryManager` con lectura sin edición;
      `LibraryReader` sin cambios; página Lightning, layout y list view con el campo
      después de «Estado de lectura» (solo lectura en página y layout).

Gates:

- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-deploy.sh` green: deployed to `biblioteca` with the task's Apex tests passing.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

## Out of scope for this task

- `BookEditionTrigger` / `BookEditionHandler`: tarea 02.
- El script de cálculo inicial y lanzarlo en la org: tarea 03.
- `docs/behaviour/`: tarea 04.
- `BookService`, `EditionTrigger`, `BookTrigger`.
- List views nuevas, contar ejemplares, lógica al restaurar desde la papelera.
