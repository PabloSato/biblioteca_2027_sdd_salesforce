# Task 02 — book-edition-ownership

Branch: feat/book-owned-flag
Depends on: 01
Next: 03
<!-- `Next` lets the executor advance status.md to the following task WITHOUT reading
     plan.md. On completion, point status.md `Current task` at this NN's Next. -->

## Objective

«Lo tengo» (`Book__c.Is_Owned__c`) se recalcula también al crear o borrar un Libro-Edición
(`Book_Edition__c`) o al cambiarle el libro, con la clase `BookOwnership` de la tarea 01.

## Context (spec slice)

Copiado del spec (`014-spec.md`). El ejecutor no necesita abrir el spec.

### Modelo que interviene

- `Book_Edition__c` (Libro-Edición): vínculo N:M entre libro y edición. `Edition__c` es
  master-detail sin reparenting (no se puede cambiar; borrar la edición borra sus vínculos
  en cascada, sin triggers de Libro-Edición); `Book__c` es un lookup obligatorio que sí se
  puede cambiar y que no permite borrar un libro con ediciones.
- `Copy__c` (Copia): el ejemplar físico, con lookup obligatorio `Edition__c`.

### Campo «Lo tengo» (ya existe, tarea 01)

- `Book__c.Is_Owned__c` vale true si existe al menos una copia (`Copy__c`) de alguna
  edición vinculada al libro por un Libro-Edición; false en caso contrario. Solo lo escribe
  el sistema.

### Cuándo se recalcula (la parte de Libro-Edición)

Se recalcula en los libros afectados, en la misma transacción, al:

- crear o borrar un Libro-Edición: su libro;
- cambiar el libro (`Book__c`) de un Libro-Edición: el libro antiguo y el nuevo.

Reglas que valen en todos los casos:

- Perder un vínculo no implica pasar a false: un libro que conserva copias por otra edición
  sigue en true.
- Solo se actualizan los libros cuyo valor cambia.
- Si el recálculo falla, falla la operación entera (crear, cambiar o borrar el
  Libro-Edición; el alta con `BookService`) con el mensaje de la plataforma, sin texto
  propio: el campo nunca queda desfasado.
- Funciona con lotes de 200 registros sin superar los límites de Apex.

### Lo que ya existe y no cambia

- `BookEditionTrigger` (before insert, before update) →
  `BookEditionHandler.enforceOneLinkPerBookAndEdition`: «Un libro solo una vez en cada
  edición». El recálculo se añade sin cambiar esa regla ni su mensaje.
- `BookOwnership` (tarea 01):
  - `public static Integer recalculate(Set<Id> bookIds)`: recalcula `Is_Owned__c` de esos
    libros y guarda, en modo sistema, solo los que cambian; devuelve cuántos guardó.
  - `public static Set<Id> booksOfEditions(Set<Id> editionIds)`.
- `CopyTrigger` ya recalcula al crear, mover o borrar copias, también cuando la edición se
  borra sola con sus Libro-Edición (tarea 01).
- `BookService` inserta los Libro-Edición antes que la copia: al insertarlos, la edición
  aún no tiene copias, así que este recálculo no cambia nada; lo cambia el de la copia.

## Work order

Orden obligatorio: tests (`test-writer`) → red → implementación. Sin metadata nueva. Sin
stub: los tests prueban solo por DML.

### 1. Tests — `test-writer`

Delegar en `test-writer`, una prueba por criterio de la «Definition of done», todas en
**`BookEditionTriggerTest`** (existente): L1, L2, L3 y L4 (L4 amplía un test que ya existe).

Indicaciones para `test-writer`:

- Las copias necesitan una balda: casa → habitación → estantería → balda, como
  `insertLocations()` de `CopyTriggerTest`. Las ediciones, con `Skip_Copy_Guard__c = true`,
  `Pages__c` y `Edition_Type__c` (por ejemplo `'Pocket'`), como ya hace `newEdition` en esta
  clase.
- Para poner un libro en un valor de partida, el test lo escribe con un
  `update new Book__c(Id = ..., Is_Owned__c = ...)` directo después de montar los datos.
- El valor se comprueba releyendo `Is_Owned__c`.

### Existing tests to adjust

- `BookEditionTriggerTest.bulkRejectsLaterDuplicateOnly`: se amplía para que sea el test de
  200 de esta tarea (una sola prueba de 200 por trigger). Antes de `Test.startTest()` se
  crea una copia de la edición. Después de la inserción se comprueba además que los 199
  libros vinculados tienen `Is_Owned__c` = true. Las aserciones que ya tiene se quedan tal
  cual.

No se cambia nada más en métodos existentes. El agente principal leyó
`BookEditionTriggerTest`: ningún test consulta `Is_Owned__c` ni cuenta DML. Es un análisis
parcial: el resto de la suite se comprueba en el pre-push.

### 2. Red esperado (`scripts/gates/run-red.sh`)

| Test (criterio) | Esperado en red     | Por qué                                                                      |
| --------------- | ------------------- | ---------------------------------------------------------------------------- |
| L1              | Rojo en la aserción | El Libro-Edición no tiene trigger after: el libro sigue en false.            |
| L2              | Rojo en la aserción | Nadie recalcula al borrar el vínculo: el libro sigue en true (forzado).      |
| L3              | Rojo en la aserción | Nadie recalcula al cambiar el libro: A sigue en true (forzado) y B en false. |
| L4              | Rojo en la aserción | Los 199 libros siguen en false (las aserciones de antes pasan, como hoy).    |

No probado:

- Borrar un vínculo de un libro que tiene copias por otra edición (sigue en true): es la
  regla de cálculo de `BookOwnership`, probada en la tarea 01 (libro B de C3).
- Libro-Edición de una edición sin copias: el valor no cambia, sin nada que decidir.
- Borrar una edición con sus Libro-Edición en cascada: una edición con copias no se puede
  borrar, y una sin copias no cambia ningún valor; el borrado automático está en la tarea 01.
- La regla «un libro solo una vez en cada edición»: ya tiene sus tests, que no cambian.
- Todo o nada si el recálculo falla: plataforma, como en la tarea 01.
- Restaurar desde la papelera: fuera del alcance.

### 3. Implementación

- **`BookEditionHandler`**: método público nuevo
  `recalculateBookOwnership(List<Book_Edition__c> newRecords, List<Book_Edition__c> oldRecords)`
  (insert: `newRecords`, `oldRecords` nulo; update: ambos; delete: `newRecords` nulo,
  `oldRecords`). Reúne los libros afectados: en insert, el `Book__c` de cada vínculo nuevo;
  en delete, el de cada vínculo borrado; en update, el antiguo y el nuevo de cada vínculo
  cuyo `Book__c` cambia. Llama a `BookOwnership.recalculate(bookIds)`; sin libros, no hace
  nada.
- **`BookEditionTrigger`**: pasa a `before insert, before update, after insert,
after update, after delete`. Rama `if (Trigger.isAfter)` →
  `BookEditionHandler.recalculateBookOwnership(Trigger.new, Trigger.old)`; si no, la
  llamada actual a `enforceOneLinkPerBookAndEdition`, igual que hoy.
- Sin `try/catch`. Sin SOQL ni DML en bucles (lo vigila L4).
- `BookOwnership`, `CopyHandler`, `CopyTrigger` y `BookService` no cambian.

## Definition of done

**Automatic checks (agent verifies, in order):**

Libro-Edición (`BookEditionTriggerTest`):

- [ ] L1 — Vincular: la edición E tiene una copia; el libro A no tiene Libro-Edición y
      tiene false. Se crea el Libro-Edición A–E → A tiene true.
- [ ] L2 — Desvincular: el libro A solo está vinculado a la edición E, que tiene una copia,
      y tiene true. Se borra ese Libro-Edición → A tiene false.
- [ ] L3 — Cambiar el libro: la edición E tiene una copia y un Libro-Edición con el libro A,
      que tiene true; el libro B no tiene Libro-Edición y tiene false. Ese Libro-Edición
      pasa a B → A tiene false y B true.
- [ ] L4 — Lote de 200 (test ampliado `bulkRejectsLaterDuplicateOnly`): la edición tiene
      una copia; se insertan los 200 vínculos → además de lo que ya comprueba, los 199
      libros vinculados tienen true; sin pasar los límites.

Gates:

- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-deploy.sh` green: deployed to `biblioteca` with the task's Apex tests passing.
- [ ] Gates pass with this task applied alone (no dependency on a later task).

## Out of scope for this task

- Copias, `CopyHandler`, `BookOwnership`: tarea 01.
- El script de cálculo inicial: tarea 03.
- `docs/behaviour/`: tarea 04.
- La regla «un libro solo una vez en cada edición» y su mensaje.
- Lógica al restaurar desde la papelera.
