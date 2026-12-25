# Task 01 — link-insert-delete

Branch: feat/book-default-edition
Depends on: none
Next: 02
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

Libro-Edición tiene el campo «Por defecto» (`Book_Edition__c.Is_Default__c`), editable por
`LibraryManager`, y el sistema lo mantiene al crear y al borrar vínculos, con la clase
compartida `BookDefaultEdition` que también usarán la tarea 02 (editar vínculos), la 03
(borrar ediciones) y la 04 (datos existentes).

## Context (spec slice)

Copiado del spec (`015-spec.md`). El ejecutor no necesita abrir el spec.

### Objetivo de la feature

Cada libro con ediciones tiene siempre exactamente una edición por defecto: la que lo
representa cuando una pantalla necesita enseñar una sola portada. La marca va en el vínculo
Libro-Edición y el sistema la mantiene sola; un libro sin ediciones no tiene ninguna.

### Modelo que interviene

- `Book__c` (Libro): la obra. Puede existir sin ediciones.
- `Edition__c` (Edición): una publicación concreta; tiene la portada.
- `Book_Edition__c` (Libro-Edición, «el vínculo»): une un libro con una edición, N:M.
  `Edition__c` es master-detail sin reparenting; `Book__c` es un lookup obligatorio que no
  permite borrar un libro con ediciones y que sí se puede cambiar. El mismo libro no puede
  estar dos veces en una edición. Sharing `ControlledByParent`.
- Antología: una edición con varios libros. Puede ser la edición por defecto de uno de sus
  libros y no de otro; por eso la marca va en el vínculo y no en la edición.

### Campo «Por defecto»

- `Book_Edition__c.Is_Default__c`: Checkbox, etiqueta «Por defecto», editable a mano.
- `LibraryManager` lleva la entrada del campo con lectura y edición: el dueño lo marca a
  mano con «Show all data» de Salesforce Inspector, que usa la API y respeta los permisos de
  campo. `LibraryReader` no lleva entrada propia (ya lee todos los campos en solo lectura).
- Ningún page layout, lista relacionada, página Lightning ni list view cambia.

### Reglas (las de esta tarea: crear y borrar vínculos)

1. Todo libro con ediciones tiene exactamente un vínculo marcado. Un libro sin ediciones no
   tiene ninguno.
2. El primer vínculo de un libro queda marcado solo. Si se crean a la vez varios vínculos
   sin marcar de un libro que no tenía ninguno (por ejemplo, en una carga), queda marcado el
   más antiguo de ellos.
3. Al añadir más vínculos sin marcar a un libro, el que estaba marcado se mantiene. Las
   altas con `BookService` crean los vínculos sin marcar.
4. (Parte de creación) Crear un vínculo ya marcado en un libro que tiene otro marcado cuenta
   como marcar a mano: el nuevo se queda con la marca y el anterior se desmarca solo.
5. (Parte de borrado directo) Al borrar el marcado, la marca pasa al más antiguo de los que
   quedan.

- Al crear o borrar un vínculo, su libro queda cumpliendo la regla 1, aunque antes no la
  cumpliera (por ejemplo, tras restaurar algo de la papelera).
- Si en una misma inserción quedan marcados a mano dos o más vínculos del mismo libro, gana
  el más antiguo de ellos; los demás de esa operación quedan desmarcados, y el que estaba
  marcado antes se desmarca solo. La operación no falla. Al crear varios a la vez empatan en
  fecha y gana el de Id menor, que en la práctica es el primero de la carga.
- «El más antiguo» es el vínculo con la `CreatedDate` del propio vínculo más antigua, no la
  de su edición. A igual fecha (la plataforma no guarda fracciones de segundo), gana el de
  Id menor.
- Todas las reglas funcionan con varios registros a la vez, en lotes de 200, también con
  antologías y con varios libros afectados en la misma operación.
- Si el mantenimiento de la marca falla, falla la operación entera (crear o borrar el
  vínculo; el alta con `BookService`) con el mensaje de la plataforma, sin texto propio.
  Ningún libro queda con dos marcados ni, teniendo ediciones, con ninguno.

(Editar vínculos es la tarea 02; el borrado en cascada con su edición, la 03; los datos que
ya existen, la 04.)

### Lo que ya existe y no cambia

- `BookEditionTrigger` (before insert, before update, after insert, after update, after
  delete): las ramas before llaman a `BookEditionHandler.enforceOneLinkPerBookAndEdition`
  («Un libro solo una vez en cada edición»); la rama after llama a
  `BookEditionHandler.recalculateBookOwnership(Trigger.new, Trigger.old)` («Lo tengo»).
  Las dos se quedan como están.
- `BookService.createBlock` inserta la edición, sus Libro-Edición (sin `Is_Default__c`) y
  una copia con `Database.insert(..., false, AccessLevel.USER_MODE)` y deshace todo si un
  paso devuelve error. `BookService` no cambia.
- `LibraryManager` tiene en `Book_Edition__c` crear, leer, editar y borrar; su única entrada
  `fieldPermissions` del objeto es `Book_Edition__c.Unique_Key__c`.

## Work order

Orden obligatorio: metadata → stub → tests (`test-writer`) → red → implementación.

### 1. Metadata — `sf-admin` (skill `custom-object-metadata`)

- `force-app/main/default/objects/Book_Edition__c/fields/Is_Default__c.field-meta.xml`,
  como `Book__c/fields/Is_Owned__c.field-meta.xml`: `fullName` `Is_Default__c`,
  `defaultValue` `false`, `description` «Marca el vínculo cuya edición representa al libro
  cuando hay que enseñar una sola portada. La mantiene el sistema.», `label` «Por defecto»,
  `trackTrending` `false`, `type` `Checkbox`.
- `LibraryManager`: `fieldPermissions` de `Book_Edition__c.Is_Default__c` con `readable`
  `true` y `editable` `true`, en su sitio alfabético (justo antes de
  `Book_Edition__c.Unique_Key__c`).
- `LibraryReader`, layouts, FlexiPages y list views: sin cambios.

### 2. Stub — agente principal

`force-app/main/default/classes/BookDefaultEdition.cls` (+ `-meta.xml`, generado con
`sf apex generate class` o copiado de otra clase), `public with sharing`, con exactamente:

```apex
/** True while BookDefaultEdition saves its own Book_Edition__c changes: the
 *  Book_Edition__c trigger skips the default-edition maintenance meanwhile. */
public static Boolean saving = false;

/** Leaves each given book with exactly one marked link (none if it has no links)
 *  and saves only the links whose Is_Default__c changes. Returns how many it saved. */
public static Integer apply(Set<Id> bookIds) { return 0; }

/** Same, where markedIds are the links marked by hand in the current operation. */
public static Integer apply(Set<Id> bookIds, Set<Id> markedIds) { return 0; }
```

### 3. Tests — `test-writer`

Delegar en `test-writer`, una prueba por criterio de la «Definition of done»:

- **`BookDefaultEditionTest`** (nuevo): D1, llamando a `BookDefaultEdition.apply(Set<Id>)`
  directamente.
- **`BookEditionTriggerTest`** (existente): T1–T7 nuevos; T8 amplía un test que ya existe.

Indicaciones para `test-writer`:

- Los libros, con `Skip_Author_Guard__c = true` y `TestDataFactory.insertDefaultAuthor()`
  antes; las ediciones, con `Skip_Copy_Guard__c = true`, `Pages__c` y `Edition_Type__c`
  (por ejemplo `'Pocket'`), como `newBook` y `newEdition` de `BookEditionTriggerTest`. Ni
  copias ni baldas: la marca no depende de ellas.
- Los vínculos de partida se crean con `Is_Default__c` explícito y coherente con la regla 1
  (el primero de cada libro `true`, los demás `false`, cada uno en su propio `insert`), para
  que el estado de partida no dependa de la implementación.
- Un estado de partida que incumple la regla 1 (D1) se monta poniendo
  `BookDefaultEdition.saving = true` durante sus `insert` y volviéndolo a `false` antes del
  acto.
- Cuando el orden por fecha importa (T6), se fija con `Test.setCreatedDate(id, fecha)` después
  de insertar, con fechas distintas a propósito del orden de Ids.
- T4 corre como un usuario de prueba con el perfil `Minimum Access - Salesforce` y el
  permission set `LibraryManager` asignado (`PermissionSetAssignment`), dentro de
  `System.runAs`; los datos de partida los crea el usuario del test fuera del `runAs`. Si
  crear el usuario falla (por ejemplo `LICENSE_LIMIT_EXCEEDED`), parar y avisar al owner.
- El valor se comprueba releyendo `Is_Default__c` de cada vínculo afectado.

### Existing tests to adjust

- `BookEditionTriggerTest.bulkRejectsLaterDuplicateOnly`: se amplía para que sea el test de
  200 de esta tarea (una sola prueba de 200 por trigger). Después de la inserción se
  comprueba además que los 199 vínculos guardados tienen `Is_Default__c` = true (cada libro
  tiene solo ese vínculo). Las aserciones que ya tiene se quedan tal cual.

No se cambia nada más en métodos existentes. El agente principal leyó
`BookEditionTriggerTest` y `EditionTriggerTest`: ningún test consulta `Is_Default__c` ni
cuenta DML de Libro-Edición; en la rama 014 se buscó `Limits.` en las clases y solo lo usa
`BookOwnershipTest`, sobre `BookOwnership.recalculate`. Es un análisis parcial: el resto de
la suite se comprueba en el pre-push.

### 4. Red esperado (`scripts/gates/run-red.sh`)

| Test (criterio) | Esperado en red     | Por qué                                                                                                   |
| --------------- | ------------------- | --------------------------------------------------------------------------------------------------------- |
| D1              | Rojo en la aserción | El stub devuelve 0 y no cambia nada: A1 sigue en false y B3 en true.                                      |
| T1              | Rojo en la aserción | Nadie mantiene la marca: el vínculo se queda en false.                                                    |
| T2              | Rojo en la aserción | Los tres vínculos se quedan en false.                                                                     |
| T3              | Pasa en red         | Guarda negativa: L1 ya está en true y L2 entra en false. Atrapa la implementación «marca el más nuevo».   |
| T4              | Rojo en la aserción | L2 entra en true, pero L1 sigue en true.                                                                  |
| T5              | Rojo en la aserción | L1, L2 y L3 se quedan en true.                                                                            |
| T6              | Rojo en la aserción | Tras borrar L1, ni L2 ni L3 están marcados.                                                               |
| T7              | Rojo en la aserción | El vínculo de A con E se queda en false (las aserciones del libro B pasan: es la guarda de la antología). |
| T8              | Rojo en la aserción | Los 199 vínculos se quedan en false (las aserciones de antes pasan, como hoy).                            |

No probado:

- El valor por defecto false: `defaultValue` de la plataforma.
- Crear un vínculo en un libro cuyos vínculos están todos sin marcar (estado tras la
  papelera): es la regla del mecanismo, probada en D1 (libro A).
- Borrar el único vínculo de un libro: no queda nada que marcar.
- Borrar un vínculo no marcado: el marcado se queda (lo cubre el mecanismo, libro C de D1).
- El alta con `BookService`: inserta vínculos sin marcar, uno por libro, en un solo DML; es
  el mismo camino que T1, T3 y T7.
- Todo o nada si el mantenimiento falla: no se puede forzar sin código solo para tests. Es
  la plataforma, que deshace la operación cuando la excepción de DML no se captura.
- Lectura y edición en `LibraryManager`: permisos de campo de la plataforma (T4 corre con
  ese permission set y lo usa de verdad).
- Restaurar desde la papelera: fuera del alcance.

### 5. Implementación

- **`BookDefaultEdition.apply(Set<Id> bookIds, Set<Id> markedIds)`**: con `bookIds` vacío o
  nulo devuelve 0 sin consultas; `markedIds` nulo vale como vacío. Lee en una sola consulta
  `WITH USER_MODE` los `Book_Edition__c` de esos libros (`Id`, `Book__c`, `Is_Default__c`,
  `CreatedDate`). Para cada libro con vínculos elige un ganador así, donde «el más antiguo»
  es el de `CreatedDate` menor y, a igual fecha, el de Id menor:
  1. si alguno de sus vínculos está en `markedIds`, el más antiguo de esos;
  2. si no, si alguno está marcado (`Is_Default__c` = true), el más antiguo de los marcados;
  3. si no, el más antiguo de todos.

  Después deja `Is_Default__c` = true en el ganador y false en el resto de vínculos de ese
  libro, y guarda solo los que cambian, con `Id` e `Is_Default__c`, en un solo
  `Database.update(changed, true, AccessLevel.USER_MODE)`, con `saving` = true durante ese
  update (`try/finally` para volver a false). Devuelve cuántos guardó. Sin `try/catch` que
  trague el error (todo o nada), sin SOQL ni DML en bucles.

- **`BookDefaultEdition.apply(Set<Id> bookIds)`**: llama a `apply(bookIds, new Set<Id>())`.
- **`BookEditionHandler`**: método público nuevo
  `maintainDefaultEdition(List<Book_Edition__c> newRecords, List<Book_Edition__c> oldRecords)`
  (insert: `newRecords`, `oldRecords` nulo; delete: `newRecords` nulo, `oldRecords`). Si
  `BookDefaultEdition.saving` es true, no hace nada. En insert, reúne el `Book__c` de cada
  vínculo nuevo y, en `markedIds`, el Id de cada vínculo nuevo con `Is_Default__c` = true;
  en delete, el `Book__c` de cada vínculo borrado. Quita los nulos y, sin libros, no hace
  nada; si no, llama a `BookDefaultEdition.apply(bookIds, markedIds)`. En update (los dos
  parámetros con valor) no hace nada todavía: es la tarea 02.
- **`BookEditionTrigger`**: en la rama `Trigger.isAfter`, después de la llamada actual a
  `recalculateBookOwnership`, solo si no es update:
  `BookEditionHandler.maintainDefaultEdition(Trigger.new, Trigger.old)`. La rama before no
  cambia.
- `BookService`, `BookOwnership`, `CopyHandler`, `EditionHandler` y sus triggers no cambian.

## Definition of done

**Automatic checks (agent verifies, in order):**

Mecanismo (`BookDefaultEditionTest`):

- [ ] D1 — Corrige los estados que incumplen la regla 1 y solo guarda lo que cambia
      (montado con `saving` = true): el libro A tiene A1 (más antiguo) y A2, los dos en
      false; el libro B tiene B1 (más antiguo, false), B2 (true) y B3 (más nuevo, true); el
      libro C tiene C1 (true) y C2 (false); el libro D no tiene vínculos.
      `BookDefaultEdition.apply({A, B, C, D})` → devuelve 2, `Limits.getDmlRows()` sube
      exactamente 2 durante la llamada; A1 true y A2 false; B2 true, B1 y B3 false; C1 true
      y C2 false. Una segunda llamada igual devuelve 0.

Libro-Edición (`BookEditionTriggerTest`):

- [ ] T1 — Primer vínculo: el libro A no tiene vínculos. Se crea A–E sin marcar → queda en
      true.
- [ ] T2 — Varios primeros a la vez: el libro A no tiene vínculos. Se crean en un solo
      `insert` A–E1, A–E2 y A–E3 sin marcar → A–E1 (el primero de la lista) true, los otros
      dos false.
- [ ] T3 — Añadir sin marcar: A tiene L1 (A–E1) en true. Se crea L2 (A–E2) sin marcar → L1
      true y L2 false.
- [ ] T4 — Crear uno marcado, como `LibraryManager`: A tiene L1 (A–E1) en true. Un usuario
      con solo `LibraryManager` crea L2 (A–E2) con `Is_Default__c` = true → L2 true y L1
      false.
- [ ] T5 — Dos marcados en la misma inserción: A tiene L1 (A–E1) en true. Se crean en un
      solo `insert` L2 (A–E2) y L3 (A–E3), los dos con `Is_Default__c` = true → L2 true; L1
      y L3 false.
- [ ] T6 — Borrar el marcado, por fecha y no por Id: A tiene L1 (A–E1, true), L2 (A–E2,
      false) y L3 (A–E3, false), creados en ese orden; con `Test.setCreatedDate`, L1 es el
      más antiguo y L3 es más antiguo que L2. Se borra L1 → L3 true y L2 false.
- [ ] T7 — Antología: el libro A no tiene vínculos; el libro B tiene B0 (B–E0) en true. Se
      crean en un solo `insert` A–E y B–E sin marcar → A–E true; B–E false y B0 sigue true.
- [ ] T8 — Lote de 200 (test ampliado `bulkRejectsLaterDuplicateOnly`): se insertan los 200
      vínculos → además de lo que ya comprueba, los 199 vínculos guardados tienen true; sin
      pasar los límites.

Metadata (revisión del diff):

- [ ] `Is_Default__c` como se describe; `LibraryManager` con lectura y edición, antes de
      `Unique_Key__c`; `LibraryReader`, layouts, FlexiPages y list views sin cambios.

Gates:

- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-deploy.sh` green: deployed to `biblioteca` with the task's Apex tests passing.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

## Out of scope for this task

- Editar vínculos (marcar o desmarcar a mano, cambiar de libro, editar otro campo): tarea 02.
- Borrar ediciones, a mano o solas al perder su última copia (`EditionTrigger`,
  `EditionHandler`, `CopyHandler`): tarea 03.
- El script de datos existentes y lanzarlo: tarea 04.
- `docs/behaviour/`: tarea 05.
- `BookService`, `BookOwnership`, la regla «un libro solo una vez en cada edición».
- Layouts, listas relacionadas, FlexiPages, list views, `LibraryReader`, papelera.
